<?php
// 直接使用工作区的 tars-client。Composer 项目可以改为加载 vendor/autoload.php。
$root = getenv('TARSPHP_DIR');
spl_autoload_register(function ($class) use ($root) {
    $prefix = 'Tars\\client\\';
    if (strpos($class, $prefix) === 0) {
        $path = str_replace('\\', '/', substr($class, strlen($prefix)));
        require_once "$root/tars-client/src/$path.php";
    }
});
require 'gen/php/TestApp/Hello.php';
require 'gen/php/Demo/UserService.php';

function configFor($obj, $port) {
    $cfg = new Tars\client\CommunicatorConfig();
    $cfg->setServantName("TestApp.HelloServer.$obj");
    $cfg->setSocketMode(1);
    $cfg->setIVersion(1);
    $cfg->setAsyncInvokeTimeout(5000);
    $cfg->setRouteInfo([['sIp' => (getenv('TARS_DEMO_HOST') ?: '127.0.0.1'), 'iPort' => $port]]);
    return $cfg;
}
$hello = new TestApp\HelloProxy(configFor('HelloObj', 10000));
$users = new Demo\UserServiceProxy(configFor('UserObj', 10001));
$msg = $hello->hello(1, 'Tars');
$user = new Demo\UserInfo();
if ($msg !== 'Hello, Tars' || $users->getUser(42, $user) !== 0 ||
    $user->id !== 42 || $user->name !== 'Tars') throw new RuntimeException('Invalid response');
echo $msg, ' ', $user->id, PHP_EOL;
