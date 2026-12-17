# PHP 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 64 位 PHP CLI、sockets、phptars 和 tars-client。部署服务端还需 tars-server。

## 在已有项目中生成代码

```sh
tarsc --php_out=gen/php Hello.tars
php -l gen/php/TestApp/Hello.php
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/php/TestApp/Hello.php
```

默认输出是单文件 `gen/php/TestApp/Hello.php`，包含 `TestApp\User`、`HelloServant` 和 `HelloProxy`。先检查 `php -r 'var_dump(class_exists("TARS_Struct"));'` 应输出 true。语法检查通过并不能验证扩展已加载。

**保留字符串首尾的引号。** IDL 中 `0 optional string title = "\"hello\"";` 对应 PHP 字符串 `'"hello"'`。当前生成器会保留首尾双引号，缺失该字段时扩展按生成的默认值恢复。若值变为 `hello`，请核对生成文件中的属性和 `$_fields` 默认值，升级编译器并重新生成。在带扩展的 CLI 里验证一次字段缺失和一次显式传入空字符串，两者应分别得到 `'"hello"'` 和 `''`。参见[默认值示例](defaults.md)。

检查 CLI 环境。第一条应显示 CLI 的配置文件，第二条应输出 8 和三个 true。Web 服务和 CLI 可能使用不同的 php.ini。

```sh
php --ini
php -r 'var_dump(PHP_INT_SIZE, extension_loaded("sockets"), class_exists("TARS_Struct"), class_exists("TUPAPI"));'
```

已有 Composer 项目用 `composer show phptars/tars-client` 核对依赖，再执行 `composer install` 安装锁定的版本。新项目可用 `composer require phptars/tars-client`，确认依赖版本与 PHP 扩展兼容。示例使用 `setSocketMode(1)`，会调用 socket_create。工作区版[完整客户端](demo/client.php)直接加载本地 tars-client，部署时应使用项目 autoloader。

## 调用服务

下面的脚本放在项目根目录，假设 Composer 依赖在 vendor 中。按服务实际监听地址修改路由，启动服务后执行 `php client.php`。

```php
<?php
require __DIR__ . '/vendor/autoload.php';
require_once __DIR__ . '/gen/php/TestApp/Hello.php';

$user = new TestApp\User();
$user->no = 1;
$user->name = 'Tars';

$cfg = new Tars\client\CommunicatorConfig();
$cfg->setServantName('TestApp.HelloServer.HelloObj');
$cfg->setSocketMode(1);
$cfg->setIVersion(1);
$cfg->setAsyncInvokeTimeout(5000);
$cfg->setRouteInfo([['sIp' => (getenv('TARS_DEMO_HOST') ?: '127.0.0.1'), 'iPort' => 10000]]);
$proxy = new TestApp\HelloProxy($cfg);
echo $proxy->hello($user->no, $user->name), PHP_EOL;
```

## 实现服务

在服务端加载相同定义并注册实现类，部署过程见 [PHP Hello World](../../hello-world/tarsphp.md)。

```php
class HelloImpl implements \TestApp\HelloServant
{
    public function hello($no, $name)
    {
        return 'Hello, ' . $name;
    }
}
```

`User` 继承扩展的 `TARS_Struct`，字段编号写在生成的元数据中。调整字段后重新生成两端。已有项目若通过 Composer 配置命名空间、应用和对象名，请保留[原配置入口](../tarsphp/Framework/tars2php.md)。直接传入 .tars 文件不会读取该配置。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。各组示例分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.php) | `bash demo/run.sh server` | `bash demo/run.sh php` | Hello, Tars 42 |
| 验证[服务端](demo/hello_server.php) | `bash demo/run.sh php-hello` | `bash demo/run.sh go-hello` | Hello, Tars |
| 验证[双接口服务端](demo/user_server.php) | `bash demo/run.sh php-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。php-hello 处理一次请求后退出。

## 实现 UserService

[完整服务端](demo/user_server.php)在 10000 提供 HelloObj，在 10001 提供 UserObj。双接口示例通过反射读取生成接口的参数注释，用 TARSProtocol 解包和编码响应。保留方法注释和 out 的引用符号。getUsers 将对象逐条 pushBack 到 TARS_Vector。CLI 使用 stream_select 等待两个对象的连接，空闲 120 秒会退出，只用于本地联调。每帧含长度头最多 1 MiB。遇到长度非法、请求不完整或对象和方法不匹配，服务记录错误并关闭当前连接，其他客户端可继续调用。单次读取仍可能阻塞，生产部署要使用具备并发调度、限流和统一错误响应的服务容器。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## 安装并核对 phptars

本例使用 Linux ARM64、64 位 PHP 8.2.32 CLI 和 tars-extension 提交 b3ee7eb。同一个扩展通过 `phpversion("phptars")` 返回 0.2，通过 `php --ri phptars` 显示 phptars version 2.2.6。这两个版本来自不同字段，排查时请同时记录源码提交。

准备与目标 PHP 相同版本的 phpize、php-config、PHP 开发头文件、C 编译器、autoconf 和 make。在独立的 php/tars-extension 源码目录执行以下步骤。

```sh
php -v
php-config --version
phpize
if [ "$(uname -m)" = aarch64 ]; then export CFLAGS="${CFLAGS:-} -fsigned-char"; fi
./configure --enable-phptars --with-php-config="$(command -v php-config)"
make
php -n -d extension="$PWD/modules/phptars.so" --ri phptars
```

确认临时加载成功后，按部署方式将模块安装到目标 PHP 的 extension_dir，并在该运行环境的配置中加载 `extension=phptars.so`。已加载时不要重复配置。用 `php --ini`、`php --ri phptars` 查看 CLI，FPM 需另外核对其配置、扩展目录和进程重载情况。Linux ARM64 的有符号 char 设置关系到负字节的往返结果。

新版扩展会读取可选标量字段的 default 元数据。升级扩展后重新生成绑定。用一个非零缺省值分别试读缺失字段和显式零值，前者应回到缺省值，后者应保留 0。若两者混淆，检查部署进程实际加载的扩展和生成文件。Composer 只管理 PHP 依赖，无法代替原生扩展。

通信异常要单独记录对象名、方法和错误信息。捕获 Throwable 后应向调用方报告失败，停止读取引用参数。网络超时后远端可能已经写入数据，重试前先核实业务结果。

## 接入共享 IDL

服务接口和客户端代理分别写入独立目录。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
