# 迁移与常见问题

| 遇到的情况 | 先做什么 |
| --- | --- |
| 构建脚本仍在调用 tars2xxx | 按[旧命令对照表](migration.md)在空目录试跑 |
| 本机和 CI 生成结果不同 | 核对[编译器路径、SDK 锁和版本](versions.md) |
| 找不到示例文件或缺少子模块 | 按[独立工程说明](getting-started.md)准备最小文件集 |
| 生成了文件却缺少代理 | 核对[目标语言能力](capabilities.md)和[生成模式](options.md) |
| 客户端连不上服务 | 先在本机[验证两个终端能否互调](demo/README.md) |
| 调用成功但字段值不同 | 用[跨语言编解码示例](debug.md)对比同一条消息的字节 |

## 安装与旧工具

### 还要安装 tars2cpp、tars2go 等旧工具吗？

直接运行 tarsc 生成代码无需旧工具。脚本若仍调用旧命令，需要相应启动器或改用[兼容命令](migration.md)。编译和运行生成代码仍需语言 SDK。

### 运行的是 Google protoc 还是 tarsc？

本手册使用 TarsCloud/protoc 仓库中的 `tarsc` 命令，输入为 .tars 文件。Google 的 protoc 处理 .proto。两者的描述文件和插件协议不同。使用 `tarsc --list-langs` 核对程序，遇到旧式指针或数组先查[语法兼容表](idl.md)。

### 是否要修改原来的 .tars 文件？

先用原文件在空目录生成。出现错误时加 `-v`，查看文件名、行号和引用目录。迁移期间保持线上字段编号、类型和接口签名不变。

### 找不到 tarsc，或者版本与预期不符？

Linux 和 macOS 运行 `command -v tarsc`，PowerShell 运行 `Get-Command tarsc`，再检查 `tarsc --version`。SDK 还可能读取 TARSC_EXECUTABLE 或 TARSC_BIN。两个变量同时设置时必须指向同一程序。版本以项目锁文件为准，摘要不符时换回匹配的平台包，参见[安装](install.md)。

## 生成与构建

### 找不到 include 文件，或编译时缺少 Common.h？

先检查大小写和 `-I` 指向的目录。若能解析 IDL 却缺少头文件，把 Common.tars 也列为输入。Go 兼容模式使用 `-include`。参见[完整示例](examples.md)。

### 能同时生成多种语言吗？为什么文件结构不一样？

可以重复 `-o`。Java 按包名建目录，Python 保留模块大小写，Rust 按输入文件名输出。用 `--manifest_out=gen/files.json` 查看路径。修改生成模式后旧文件仍会保留，请换空目录重试。

### 生成完成但没有代理？

检查 IDL 是否声明 interface，以及生成选项是否只输出模型。Android 默认仅输出类型和编解码，使用 `--android_out=client:gen/android` 才会生成代理。C 目标无 RPC。参见[语言能力表](../tarsc.md)。

### 代码生成成功，但业务项目编译或导入失败？

- Java 报 class 版本 65.0、当前仅支持 61.0，说明正在用 JDK 17 读取 JDK 21 的类。使用 JDK 21 或更高版本，核对 Gradle 工具链和 JAVA_HOME。
- Node.js 找不到 @aspect 包而项目使用 @tars，按[Node.js 指南](nodejs.md)加 runtime=tars 重新生成。
- Python 找不到 TestApp，检查 PYTHONPATH。找不到 tars 时，检查当前解释器是否安装 TarsPython。
- Go 导入路径错误，检查模块名、生成目录大小写以及是否混用了两种生成模式。

### 分批生成时报告 conflicting outputs

确认多个输入是否产生同名文件。不同团队的 Types.tars 即使位于不同目录，也可能得到同一个目标路径。修改输入文件名、更新 include，或使用不同输出目录。生成根目录迁移后从空目录重建。见[增量生成与多人协作](multi-file.md)。

### 多文件生成成功，但引用的类型不对

- **Python**　两个 User 短名相同时，打印 `pair.external.__tars_class__`。按[同名类型示例](multi-file.md)应得到 `Common.User`。若得到 `Orders.User` 或出现 State.READY 不存在的错误，使用当前源码重新生成全部依赖，检查导入是否来自定义文件。
- **Swift**　遇到 invalid redeclaration 或 ambiguous type lookup，检查目标中是否同时加入了旧文件和新文件。不同模块的同名模型要一起编译时，用 `models_only,namespaced` 统一生成，并按模块前缀修改引用。codec_only 不接受 namespaced，需[按 Target 隔离](../tarsios/modules.md)。
- **合并产物**　文件存在却找不到同名模块首次声明的类型时，打开合并后的 IDL，检查同名模块是否出现多次。用当前源码重新生成，确认两个块的声明都在产物中。

- **枚举常量**　字段默认值正确但独立常量报 READY 未定义时，对照[公共常量示例](defaults.md)，同时重新生成公共模块和引用方。
- **C 与 Objective-C**　遇到 READY 重定义时统一使用 C 的 enum_prefix。若 Objective-C 报 unknown type name CommonUser，检查依赖头文件和两份 .m 是否同时加入目标，并使用当前源码生成。

## 特定语言报错

### Go 提示 package shared is not in std

检查生成的 import。如果是裸包名 shared，在原生模式中设置 `--go_opt=module=模块路径/输出目录`。同时重新生成引用方和被引用方，运行 `go test ./gen/go/...`。参见[可复现的三文件示例](multi-file.md)。

### Go 服务提示 servant obj name not found

先调用 `tars.GetServerConfig()`，启动时传 `--config=server.conf`。检查[适配器配置](demo/server.conf)和注册代码使用的对象名完全一致，尤其注意大小写。

### Rust 提示 E0601 或找不到模块

E0601 表示当前二进制缺少 main。将库片段放入 lib.rs，或使用[完整客户端](demo/client.rs)。path 属性按声明模块的源文件所在目录解析。入口从 src/main.rs 移至 src/bin/client.rs 时，相对路径也要调整。若 E0425 指向同一模块中另一文件定义的 Job 或 State，请重生成全部依赖，按[分文件示例](multi-file.md)声明同级模块。

### PHP 报 Call to undefined function socket_create

客户端选用 socket 模式 1 时需要 sockets。用 `php --ini` 和 `php --ri sockets` 检查实际运行脚本的解释器。若报 Class TARS_Struct not found，再检查 phptars 扩展。

### 修改接口后 Node.js 仍调用旧方法

已有的 HelloImp.js 可能被保留。先生成到全新的目录，比较代理、服务端接口和实现模板，再把新增方法合入业务文件。清单只列本轮写入的文件，不能用来判断已有实现是否包含全部方法。

## 运行与联调

### 现有框架能直接用吗？为什么 RPC 超时？

先用与项目匹配的运行时完成本地编解码，再按[迁移检查表](migration.md)做双向调用。确认服务已启动、对象名和适配器一致、客户端能访问端口。文档中的 127.0.0.1 指调用进程所在机器或容器，跨机器部署时应替换。调用成功但数据不一致时，再核对两端 IDL、协议版本和整数精度。

### 编译器相同但输出无法互通

确认双方使用同一版本的公共 IDL，核对 required 字段、默认值、同名枚举的数值和 long 精度。先跑[本地直连](demo/README.md)，让一端保持已验证版本，再替换另一端。这样能区分请求编码、服务逻辑与响应解码问题。

### 怎样从报错定位到具体步骤？

下面这些片段来自编译器和测试程序。编译器输出中的 `Bad.tars:1:42` 表示文件名、行号和列号，先处理第一条错误，再重新生成。

| 报错片段 | 检查方法 |
| --- | --- |
| `expected field name` | 检查类型后是否漏写字段名，例如 `0 require int ;` |
| `outside Tars range 0-255`、Go 的 `as byte value ... overflows` | 搜索超出 255 的字段编号，核对旧版 free 输出和[协议上限](idl.md) |
| Python 的 `TarsTarsDecodeRequireNotExist` | 检查发送方是否写入必选字段、两端 IDL 和 tag 是否一致。旧编译器接受 256 也会导致该异常 |
| `JVM parameter slots` 或 javac 提示参数过多 | 查看[目标语言限制](idl.md)，合并方法参数，核对异步回调和 out 的类型 |
| `maximum is 255 including out parameters` | 输入和 out 共享编号。将复杂参数合为结构体，已上线的接口增加新方法。旧版本遇到 Go 的 byte 溢出时也要核对参数数量 |
| `duplicate field tag 0` | 同一个结构体内有两个字段使用编号 0。保留已上线字段编号，为新字段分配未使用过的编号 |
| `cannot resolve #include "Missing.tars"` | 核对引用中的文件名、大小写、相对路径和搜索目录 |
| `unsupported java mode "wrong"` | 将 Java 生成模式改为 all、client 或 servant |
| `Missing executable or SHA256 mismatch` | 检查覆盖变量和锁文件，再按[版本说明](versions.md)安装匹配的二进制 |
| `127.0.0.1:10000 unavailable` | 先检查是否有示例服务未退出，或另一个 CI 任务使用同一主机 |
| `call remote server timeout` | 确认对端使用匹配的协议，服务实现确实返回响应，且超时设置能覆盖实际处理时间 |

### 异步调用如何处理失败？

- **Java 和 Android**　等待 Future 时为调用方设置等待上限。超时后不要读取 Holder。捕获 InterruptedException 时恢复线程中断状态，遇到 ExecutionException 时查看 cause。调用方停止等待后，服务端可能仍在执行。
- **Kotlin**　用 try/catch 处理挂起调用的异常。如果捕获范围包含 CancellationException，应将其重新抛出，保留协程取消语义。
- **Node.js 和 TypeScript**　用 await 配合 try/catch 或在 Promise 链末尾捕获异常。命令行用例需以非零状态报告失败，见[完整客户端](demo/client.cjs)。
- **Python**　成功回调和错误回调都要通知等待方，并区分两种结果。[回调片段](python.md)会在等待方区分 TimeoutError 与回调返回的错误码。
- **Go、Rust 和 C++**　先处理 err、Result 或异常，再读取业务码和 out 参数。超时后重试写操作前，先确认重复请求是否会造成重复写入。

### 服务端拒绝请求、断线和重试

| 现象 | 怎样定位 | 调用方怎么处理 |
| --- | --- | --- |
| 找不到对象或方法 | 先核对完整对象名、端口和适配器，再核对方法名、大小写与服务端部署版本。直连时不同 SDK 对对象名的检查可能不同 | 修正配置或先升级服务端，避免反复调用不存在的方法 |
| 服务实现抛出异常或返回调用错误 | 对照请求时间、方法名和服务端日志。异步调用检查异常链的原始原因 | 走通信或执行错误分支，忽略 out。避免把内部异常详情直接返回给最终用户 |
| 连接中断、等待超时 | 分别检查连接、请求和调用方等待时限，确认服务恢复并能重新连接 | 对只读查询可在总时限内有限重试，超过上限向上返回错误 |
| RPC 成功，业务码非零 | 查当前接口的业务码定义。例如用户更新 -1 表示空姓名，订单查询 -2 表示未找到 | 根据接口定义处理，不能因连接正常就继续使用 out |

写操作超时可能发生在服务已提交之后。重试前使用同一业务编号查询结果，或让服务端按幂等键去重。参见[重复创建订单](orders.md)。需要观察异步错误时，停止本机服务再运行客户端，核对错误输出和非零退出状态。恢复服务后重新执行只读查询。

## 新增平台常见接入问题

| 现象 | 排查路径 |
| --- | --- |
| Android 找不到 tars-android，Swift 找不到 TarsKit | 先核对[公开和配套源码](versions.md)，再检查 [APK 工程](../tarsandroid/app.md)或 [Swift Package](../tarsios/swift.md) |
| C 端为什么 -1 变成 255 | 检查 Tars_c.c 版本、编译它时 char 的符号和链接的实际库，见 [CMake 示例](../tarsc-runtime/c.md) |
| Objective-C 报 ARC forbids explicit message send | 使用[兼容模式的 ARC 命令](../tarsios/migration.md)，不要在同一 Target 混入两份实现 |
| C# 修改 Check.cs 后结果不变 | 修改 [App/Program.cs](../tarscsharp/codec.md) 后重新构建 |
| Windows 的 PATH 和 SDK 编译器版本不同 | 调用 [PowerShell 解析出的绝对路径](../tarscpp/windows.md)，遇到摘要错误先检查环境变量 |
