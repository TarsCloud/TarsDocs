# 各语言使用指南

把 [Hello.tars](Hello.tars) 保存到空目录，[安装编译器](install.md) 后，任选一行执行。点击语言名称查看运行库、生成文件和调用示例。手写代码请放在输出目录之外。

这里用长参数名方便添加语言选项。`--cpp_out=gen/cpp` 与快速入门中的 `-o cpp:gen/cpp` 等价。

| 语言 | 生成命令 | 生成内容与使用条件 |
| --- | --- | --- |
| [C++](cpp.md) | `tarsc --cpp_out=gen/cpp Hello.tars` | 头文件包含类型、代理和服务基类，链接 TarsCpp |
| [Go](go.md) | `tarsc --go_out=gen/go Hello.tars` | 结构体、代理、服务接口和分发代码，使用 TarsGo |
| [Java](java.md) | `tarsc --java_out=gen/java Hello.tars` | 类型、代理和服务端，可分端生成 |
| [Kotlin](kotlin.md) | `tarsc --kotlin_out=gen/kotlin Hello.tars` | 数据类、代理、协程扩展和服务端，使用 TarsJava |
| [Node.js 客户端](nodejs.md) | `tarsc --node_out=runtime=tars,client=true:gen/client Hello.tars` | 生成 `@tars` 客户端，服务端命令见语言页 |
| [TypeScript 客户端](typescript.md) | `tarsc --typescript_out=runtime=tars,client=true:gen/ts-client Hello.tars` | 生成 `@tars` 客户端，包含参数、响应和回调类型 |
| [Python](python.md) | `tarsc --python_out=gen/python Hello.tars` | Python 包、代理和服务基类，使用 TarsPython |
| [PHP](php.md) | `tarsc --php_out=gen/php Hello.tars` | 结构体、代理和服务接口，依赖扩展与 PHP SDK |
| [Rust](rust.md) | `tarsc --rust_out=src/generated Hello.tars` | 结构体、异步代理、服务 trait 和分发实现 |
| [Android](android.md) | `tarsc --android_out=client:gen/android Hello.tars` | 生成 Java 类型、编解码和直连代理，去掉 `client:` 只生成类型与编解码 |
| [C](c.md) | `tarsc --c_out=gen/c Hello.tars` | 类型和 TUP 编解码，无 RPC |
| [C#](csharp.md) | `tarsc --csharp_out=gen/cs Hello.tars` | 编解码和进程内调用，网络调用需自行接入 |
| [Swift 模型](swift.md) | `tarsc --swift_out=models_only:gen/swift Hello.tars` | 生成 Codable 模型。二进制模式另需 TarsKit，未验证网络 RPC |
| [Objective-C 模型](objc.md) | `tarsc --objc_out=models_only:gen/objc Hello.tars` | 建议使用模型模式，默认代理为占位实现 |

## 生成之后

- 需要网络调用时，先查[语言能力与验证范围](capabilities.md)，再用[本机示例](demo/README.md)验证两端。
- 要改变生成范围、包名或运行库，查[语言专属参数](options.md)。多个文件共用类型时，按[多文件与模块引用](multi-file.md)组织输入。
- 想把命令加入构建，按[工程实践](practice.md)选择现有项目或独立示例。

## 移动端与 C# 开发

下表区分代码生成和网络调用能力。运行库要求见[配套版本](versions.md)。

| 开发指南 | IDL 生成与编解码 | 网络 RPC 客户端 | RPC 服务端 |
| --- | --- | --- | --- |
| [Android](../tarsandroid/README.md) | Java 模型与字段编解码，可供 Kotlin 调用 | Tars v1 TCP 直连 | 无 |
| [iOS · Swift](../tarsios/README.md) | Codable 模型，TarsKit 支持标量和字节向量 | 无配套实现 | 无 |
| [iOS · Objective-C](../tarsios/objc.md) | Foundation 模型，旧 TUP 需兼容运行库 | 默认代理是占位实现 | 无 |
| [C#](../tarscsharp/README.md) | .NET 模型与字段编解码，旧 TUP 另行接入 | 无，示例为进程内调用 | 无 |
