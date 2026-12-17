<?php
// 本机单请求示例，传输层由 PHP CLI 提供，编解码由 TARSProtocol 完成。
$root = getenv('TARSPHP_DIR');
spl_autoload_register(function ($class) use ($root) {
    if (strpos($class, 'Tars\\') === 0) {
        $file = str_replace('\\', '/', substr($class, 5));
        require_once "$root/tars-server/src/$file.php";
    }
});
require 'gen/php/TestApp/Hello.php';

class HelloImpl implements TestApp\HelloServant
{
    public function hello($no, $name) { return 'Hello, ' . $name; }
}

$service = new HelloImpl();
$protocol = new Tars\protocol\TARSProtocol();
$method = new ReflectionMethod(TestApp\HelloServant::class, 'hello');
$info = $protocol->parseAnnotation($method->getDocComment());
$server = stream_socket_server('tcp://127.0.0.1:10000');
if (!$server) throw new RuntimeException('Cannot bind HelloObj');
echo "HelloObj ready\n";
$peer = stream_socket_accept($server, 120);
if (!$peer) throw new RuntimeException('No client within 120 seconds');
stream_set_timeout($peer, 5);
$header = stream_get_contents($peer, 4);
if (strlen($header) !== 4) throw new RuntimeException('Missing header');
$size = unpack('N', $header)[1];
if ($size <= 4 || $size > 1048576) throw new RuntimeException('Invalid frame size');
$body = stream_get_contents($peer, $size - 4);
if (strlen($body) !== $size - 4) throw new RuntimeException('Truncated frame');
$request = $protocol->unpackReq($header . $body);
if ($request['sServantName'] !== 'TestApp.HelloServer.HelloObj' ||
    $request['sFuncName'] !== 'hello') throw new RuntimeException('Expected HelloObj.hello');
$args = $protocol->convertToArgs($info, $request);
$reply = $protocol->packRsp($info, $request, $args, $service->hello(...$args));
if (fwrite($peer, $reply) !== strlen($reply)) throw new RuntimeException('Incomplete response');
fclose($peer);
fclose($server);
