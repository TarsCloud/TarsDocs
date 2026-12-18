# 运行服务端与客户端

客户端先调用 `hello(1, "Tars")`，再调用 `getUser(42, out user)`，检查业务返回码、编号和姓名。预期输出 `Hello, Tars 42`。不需要 TarsWeb、数据库或注册中心。各组示例共用本机端口 10000、10001 和 10002。同一时间只启动一组服务，切换前停止上一组。若连接被关闭，先确认端口上的服务对象与本例匹配。

没有完整工作区时先看[获取子模块和独立项目接入](../getting-started.md)。建议先用两个终端跑通 Go 服务和客户端，再切换到项目使用的语言。

## 先用 Go 跑通两端

需要 Bash、Go 1.21+、[tarsc](../install.md) 和 Tars 总仓库中的 go 子模块。以下命令在总仓库根目录运行。首次编译需要取得 go.mod 中的依赖。没有安装编译器时，先在两个终端分别执行 `export TARSC_DEMO="$PWD/protoc/tarsc"`，确保该文件已从源码构建。

终端一启动[服务端](server.go)，保持前台运行。

```sh
bash docs/dev/tarsc/demo/run.sh server
```

终端二运行[客户端](client.go)。

```sh
bash docs/dev/tarsc/demo/run.sh go
```

看到 `Hello, Tars 42` 后可继续切换下表的客户端。结束时在终端一按 Ctrl+C。[配置文件](server.conf) 只监听本机，10000 对应 HelloObj，10001 对应 UserObj，10002 是 Go 服务管理端口。端口冲突时先停止旧示例，或同步修改服务和客户端。

[运行脚本](run.sh) 根据自身位置查找总仓库，在临时目录生成代码、编译、运行并清理。单独检出 docs 时，设置 `TARS_ROOT` 为包含所需语言子模块的绝对路径。无需把示例文件复制到源码树。服务端和客户端是独立程序，Go 示例请分别编译，避免两个 main 同时进入一个包。

## 切换客户端

下面的命令在 `docs/dev/tarsc` 目录执行。先启动上述服务，每次只需准备目标语言的依赖。运行时使用与编译器配套的 SDK。

| 命令 | 入口 | 示例中可以看到 |
| --- | --- | --- |
| `bash demo/run.sh go` | [client.go](client.go) | 查询单个和多个用户、成功更新、业务错误 -1 |
| `bash demo/run.sh cpp` | [client.cpp](client.cpp) | 两个代理、Promise、引用输出 |
| `bash demo/run.sh java` | [Client.java](Client.java) | Promise、Holder、关闭通信器 |
| `bash demo/run.sh kotlin` | [Client.kt](Client.kt) | suspend 入口、helloAsync、Holder |
| `bash demo/run.sh android` | [AndroidClient.java](AndroidClient.java) | JVM 上的 Android 客户端、Future、资源释放 |
| `bash demo/run.sh node` | [client.cjs](client.cjs) | response.return 和 response.arguments |
| `bash demo/run.sh typescript` | [client.ts](client.ts) | [严格模式编译](tsconfig.json)和类型检查 |
| `bash demo/run.sh python` | [client.py](client.py) | 二进制往返、元组解包 |
| `bash demo/run.sh php` | [client.php](client.php) | 路由、TCP 直连、引用输出 |
| `bash demo/run.sh rust` | [client.rs](client.rs) | Tokio、异步代理和元组结果 |

要验证不同服务端，先停止 Go 服务，再执行 `bash demo/run.sh rust-server` 启动 [Rust 实现](server.rs)，用同样的客户端命令测试。两个实现都只校验更新请求，不持久化数据。

## 准备运行时

> 使用下文的锁定工具前，先按[版本选择](../versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。

以下示例假定当前目录为 `docs/dev/tarsc`，路径含空格时保留引号。只需执行对应语言的小节。

### C++

安装 C++17 工具链。按 [CMake 构建步骤](../../tarscpp/tarsc.md)生成 libtarsservant 和 libtarsutil。使用源码头文件时，优先在 `cpp/build-tarsc/lib` 查找 libtarsservant.a，找不到时回退到 `cpp/build/lib`。自定义构建目录可设置 `export TARSCPP_BUILD_DIR="$TARS_ROOT/cpp/my-build"`，请先设置 TARS_ROOT，路径末尾不用加 lib。已有安装好的基础 SDK 时，将 `TARSCPP_INSTALL` 指向包含 include 和 lib 的目录。TARSCPP_INSTALL 优先于 TARSCPP_BUILD_DIR。tarsc 必须能在构建机执行，头文件、静态库与 C++ 编译器的目标架构应一致。启用 SSL 等额外特性时，将对应链接库加入脚本的 libs 数组。

### Java、Kotlin 和 Android

以下命令要求 java 检出中同时有 gradlew、tarsc.lock、tars-android 和 tars-codec。若缺少模块，请选择包含这些模块的检出，只有 JAR 时可直接配置下文的类路径。配置 JDK 21 的 JAVA_HOME，在总仓库 java 子模块构建运行库。Kotlin 还需要 kotlinc，测试使用 2.2.20。若编译器不在 PATH，设置 KOTLINC 的绝对路径。

```sh
(
  cd "${TARS_ROOT:-../../..}/java" || exit 1
  set -e
  unset TARSC_EXECUTABLE TARSC_BIN
  sh scripts/install-tarsc.sh
  sh scripts/install-tarsc.sh --resolve
  ./gradlew :examples:tars-native-server:installDist :tars-android:jar :tars-codec:jar
)
```

Java 和 Kotlin 默认加载 installDist 的 lib 目录，使用其他构建时可提供以冒号分隔的完整 TARSJAVA_CP。Android 示例使用 tars-android 和 tars-codec 的 2.0.0 JAR。其他版本用 TARS_ANDROID_CP 指定两个 JAR 的完整类路径。遇到摘要不匹配请查看[SDK 锁定版本](../versions.md)。本脚本运行 JVM 客户端。安装 APK 前还需配置网络权限和服务地址，参见[Android 接入](../../tarsandroid/quickstart.md)。

### Node.js 和 TypeScript

```sh
export NODE_TEST_ROOT="$(mktemp -d)"
(
  set -e
  cd "$NODE_TEST_ROOT"
  npm init -y
  npm install --ignore-scripts --no-audit --no-fund @tars/rpc@2.0.17 @tars/stream@2.1.2
  npm install --ignore-scripts --no-audit --no-fund -D typescript@5.9.3 @types/node@20
)
bash demo/run.sh node
bash demo/run.sh typescript
```

已有依赖时，NODE_TEST_ROOT 指向包含 node_modules 的绝对路径。脚本使用 `runtime=tars`。JS 与 TS 都把结构体的直接 long 字段作为十进制字符串读取。独立 long 参数和列表元素仍是 number，超过安全整数范围时使用本页末尾的结构体示例。

### Python 和 PHP

按 [TarsPython 安装说明](../../tarspython/install.md) 在虚拟环境中安装与当前 Python ABI 匹配的 wheel。[PHP 扩展安装和运行环境核对](../php.md)适用于 64 位 CLI。PHP 示例需要 sockets、phptars 和总仓库的 php/tars-client。运行以下命令检查环境。

```sh
python3 -c 'from tars.kernel import Application'
php -r 'var_dump(PHP_INT_SIZE, extension_loaded("sockets"), class_exists("TUPAPI"));'
```

Python 应正常退出，PHP 应显示 8 和两个 true。非默认解释器通过 TARSPYTHON_BIN 和 TARSPHP_BIN 指定绝对路径。

### Rust

需要 Cargo、Rust 2021 edition 及 rust 子模块。脚本按 [Cargo 模板](Cargo.toml.in) 填入本机 TarsRust 依赖路径。首次构建会解析依赖，重复运行可设置 `export CARGO_TARGET_DIR="$(mktemp -d)"` 复用构建缓存。

## 无需启动服务的示例

需要把代码加入业务工程时，参见 [CMake](../../tarsc-runtime/c.md)、[.NET 8](../../tarscsharp/quickstart.md)、[SwiftPM](../../tarsios/swift.md) 和 [Xcode](../../tarsios/objc.md)。

以下四项只使用 [Hello.tars](../Hello.tars)，成功均打印 `1 Tars`。它们的检查范围各不相同。

| 命令 | 环境和验证内容 |
| --- | --- |
| `bash demo/run.sh c` | [C99 与 tup-c](check.c)，对 -1 和 1 分别编码再读回。旧版 TUP C 请看[负数兼容](../../tarsc-runtime/c.md) |
| `bash demo/run.sh csharp` | [Mono 和 Roslyn](Check.cs)，二进制往返及进程内代理分发。可用 CSC_EXE 指定 csc.exe |
| `bash demo/run.sh swift` | [Swift 和 Foundation](main.swift)，Codable JSON 往返 |
| `bash demo/run.sh objc` | [macOS Clang、Foundation 和 ARC](main.m)，创建对象并检查属性 |

出现报错时先看第一个失败命令，按[常见问题](../faq.md)检查编译器版本、运行时、路径和端口。

## 换用其他语言实现服务端

先停止之前的进程，确保 10000 和 10001 可用。终端一在 docs/dev/tarsc 选择下面一条命令，等两个端口就绪后，终端二在同一目录执行 `bash demo/run.sh go`。预期打印 `Hello, Tars 42`。

| 终端一 | 业务实现 | 如何回填 out |
| --- | --- | --- |
| `bash demo/run.sh server` | [Go](server.go) | 结构体和切片指针 |
| `bash demo/run.sh cpp-server` | [C++](HelloServer.cpp) | 结构体和 vector 引用 |
| `bash demo/run.sh java-server` | [Java](HelloServer.java) | Holder.value |
| `bash demo/run.sh kotlin-server` | [Kotlin](HelloServer.kt) | Holder 和 MutableList |
| `bash demo/run.sh node-server` | [Node.js](hello_server.cjs) | current.sendResponse |
| `bash demo/run.sh typescript-server` | [TypeScript](hello_server.ts) | 带类型的 current 和 List |
| `bash demo/run.sh python-server` | [Python](hello_server.py) | 原地填写 user 和 users |
| `bash demo/run.sh php-server` | [PHP CLI](user_server.php) | 引用参数和 TARS_Vector |
| `bash demo/run.sh rust-server` | [Rust](server.rs) | Result 包装业务码和数据元组 |

如需核对 UserService 服务端返回的语言标记，可在示例目录执行 `TARS_EXPECT_LANG=node bash demo/run.sh go`。这里假定对端是 Node.js 服务端，其他示例按服务端改用 go、cpp、java、kotlin、typescript、python、php 或 rust。这个标记便于发现连错示例进程的情况。

[Go 客户端](client.go)会核对单个用户和列表中每一项的编号、姓名、状态、标签及语言属性。批量查询会检查逆序、重复编号和空列表，返回顺序应与输入一致。更新时还会提交普通姓名、带中文和特殊字符的姓名及空姓名。有效输入返回 0，空姓名返回 -1。所有服务用示例数据，updateUser 只校验输入。C++ 和 Python 使用 [dual.conf](dual.conf)。PHP 需要 php/tars-server 和 phptars，CLI 双接口示例在空闲 120 秒后退出，不提供生产环境的并发调度。

仅调用 Hello 时可用 `bash demo/run.sh go-hello`，输出 `Hello, Tars`。PHP 还保留只处理一次请求的 [php-hello](hello_server.php)，请单独启动 `bash demo/run.sh php-hello` 配合 go-hello。C++、Java、Kotlin、Node.js、TypeScript、Python 原先的 -hello 服务端命令现在是相应 -server 的别名，也会占用 10001。切换前用 Ctrl+C 停止前一个服务。

## JavaScript 和 TypeScript 如何无损传递 64 位编号

[用户接口](../UserService.tars)中的 getUser 接收独立的 long，getUsers 接收 long 列表。两者在 JS 和 TS 中都使用 number。编号超出安全整数范围时，两种示例服务返回业务码 -2，调用方应丢弃 out。发送端仍需在把输入转换为 number 之前检查范围。

要传完整的 int64，使用[独立接口](../Exact.tars)中的 Key 包装编号。请求和响应都使用结构体，JS 和 TS 服务生成时指定 `runtime=tars,server=true,long_type=string`。业务代码直接复制字符串，避免 Number、parseInt 和算术运算。Go 调用端始终使用 int64。

按上面的 npm 步骤安装依赖，准备 Go 和 TarsGo。先停止其他示例，以下命令在 docs/dev/tarsc 执行。两种服务二选一，占用本机 10000 端口。

| 终端一 | 终端二 |
| --- | --- |
| [Node.js](exact.cjs) · `bash demo/run.sh node-exact` | [Go](exact.go) · `bash demo/run.sh go-exact` |
| [TypeScript](exact.ts) · `bash demo/run.sh typescript-exact` | [Go](exact.go) · `bash demo/run.sh go-exact` |

此例使用有效的十进制输入。非法值和旧版的行为见[字段校验](../types.md)。

成功时每行打印一个 ID，顺序如下。

```text
0
-1
42
9007199254740991
9007199254740993
-9007199254740993
-9223372036854775808
9223372036854775807
```

已有线上方法应保留原签名，为结构体参数增加新方法。详见[接口演进](../evolution.md)。
