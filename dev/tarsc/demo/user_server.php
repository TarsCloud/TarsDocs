<?php
// 仅供本机直连。监听两个对象，并在同一连接上接收多次调用。
$root = getenv('TARSPHP_DIR');
spl_autoload_register(function ($class) use ($root) {
    if (strpos($class, 'Tars\\') === 0) {
        $file = str_replace('\\', '/', substr($class, 5));
        require_once "$root/tars-server/src/$file.php";
    }
});
require 'gen/php/TestApp/Hello.php';
require 'gen/php/Demo/UserService.php';

class HelloImpl implements TestApp\HelloServant
{
    public function hello($no, $name) { return 'Hello, ' . $name; }
}

class Users implements Demo\UserServiceServant
{
    public function getUser($id, Demo\UserInfo &$user)
    {
        $user->id = $id;
        $user->name = 'Tars';
        $user->tags->pushBack('developer');
        $user->attrs->pushBack(['lang' => 'php']);
        return 0;
    }

    public function getUsers($ids, &$users)
    {
        foreach ($ids as $id) {
            $user = new Demo\UserInfo();
            $this->getUser($id, $user);
            $users->pushBack($user);
        }
        return 0;
    }

    public function updateUser(Demo\UserInfo $user)
    {
        return $user->name === '' ? -1 : 0;
    }
}

$protocol = new Tars\protocol\TARSProtocol();
$ports = [
    10000 => ['TestApp.HelloServer.HelloObj', TestApp\HelloServant::class, new HelloImpl()],
    10001 => ['TestApp.HelloServer.UserObj', Demo\UserServiceServant::class, new Users()],
];
$listeners = $peers = $routes = [];
foreach ($ports as $port => $route) {
    $socket = stream_socket_server("tcp://127.0.0.1:$port");
    if (!$socket) throw new RuntimeException("Cannot bind $port");
    $listeners[(int)$socket] = $socket;
    $routes[(int)$socket] = $route;
}
echo "HelloObj and UserObj ready\n";
while (true) {
    $read = $listeners + $peers;
    $write = $except = null;
    if (!stream_select($read, $write, $except, 120)) break;
    foreach ($read as $socket) {
        $key = (int)$socket;
        if (isset($listeners[$key])) {
            $peer = stream_socket_accept($socket, 1);
            if (!$peer) continue;
            stream_set_timeout($peer, 5);
            $peers[(int)$peer] = $peer;
            $routes[(int)$peer] = $routes[$key];
            continue;
        }
        try {
            $header = stream_get_contents($socket, 4);
            if (strlen($header) !== 4) {
                fclose($socket);
                unset($peers[$key], $routes[$key]);
                continue;
            }
            $size = unpack('N', $header)[1];
            if ($size <= 4 || $size > 1048576) throw new RuntimeException('Invalid frame size');
            $body = stream_get_contents($socket, $size - 4);
            if (strlen($body) !== $size - 4) throw new RuntimeException('Truncated request');
            $request = $protocol->unpackReq($header . $body);
            [$object, $interface, $impl] = $routes[$key];
            $name = $request['sFuncName'];
            if ($request['sServantName'] !== $object || !method_exists($interface, $name)) {
                throw new RuntimeException('Unknown object or method');
            }
            $method = new ReflectionMethod($interface, $name);
            $info = $protocol->parseAnnotation($method->getDocComment());
            $args = $protocol->convertToArgs($info, $request);
            $code = $impl->$name(...$args);
            $reply = $protocol->packRsp($info, $request, $args, $code);
            if (fwrite($socket, $reply) !== strlen($reply)) throw new RuntimeException('Incomplete reply');
        } catch (Throwable $e) {
            fwrite(STDERR, "Closing peer: " . $e->getMessage() . PHP_EOL);
            fclose($socket);
            unset($peers[$key], $routes[$key]);
        }
    }
}
