# 各语言生成能力与验证范围

先按[项目锁或源码版本](versions.md)选择编译器。需要网络调用时，先按[运行说明](demo/README.md)对接一个已知可用的对端。C、C#、Swift、Objective-C 的本地示例不能用来推断已完成跨进程 RPC 互通。Android 在 JVM 验证两个服务对象，在 API 34 模拟器上验证 [APK 调用 Hello](../tarsandroid/quickstart.md)。多语言共享 IDL 时再检查[命名规则](naming.md)和[兼容性](evolution.md)。

所有目标都能从 [Hello.tars](Hello.tars) 生成 User 数据类型。下表按各语言页面中的命令列出编解码、代理和服务端能力。“客户端调用方式”展示生成接口，“示例范围”说明实际执行的路径。C++ 使用 [tarsc](../tarscpp/tarsc.md)。其他语言的旧入口见[兼容命令](migration.md)。

| 语言 | 编解码 | 客户端调用方式 | 服务端产物 | 工具入口 | 示例范围 |
| --- | --- | --- | --- | --- | --- |
| [C++](cpp.md) | Tars | 同步、回调、Future、协程回调 | 服务基类 | `tarsc --cpp_out=gen` | 双向 RPC、Promise |
| [Go](go.md) | Tars | 同步、Context | 接口与分发 | tars2go | 双向 RPC、独立工程 |
| [Java](java.md) | Tars | 同步、回调、CompletableFuture | 接口与分发 | tars2java | 双向 RPC、Promise |
| [Kotlin](kotlin.md) | Tars | 同步、回调、CompletableFuture、协程 | 接口与分发 | — | 双向 RPC、协程 |
| [Node.js](nodejs.md) | @tars/stream | Promise | 分发与实现模板 | tars2node | 双向 RPC |
| [TypeScript](typescript.md) | @tars/stream | Promise | 分发与实现模板 | tars2node --ts | 双向 RPC、严格类型检查 |
| [Python](python.md) | Tars | 同步、回调 | 服务基类 | tars2py、tars2python | 双向 RPC |
| [PHP](php.md) | phptars | 同步 | 服务接口 | tars2php | 双向 RPC，CLI 提供单请求与双接口示例 |
| [Rust](rust.md) | Tars | async/await | trait 与分发 | — | 双向 RPC、特殊路径 |
| [Android](android.md) | Tars | client 模式下同步、Future | 无 | tars2android | JVM 直连、[两种 APK](../tarsandroid/app.md) 在 API 34 模拟器显示成功与连接失败，未测真机 |
| [C](c.md) | TUP | 无 | 无 | tars2c | 本地二进制往返及两种 char 配置下的有符号边界 |
| [C#](csharp.md) | Tars | 本地委托支持同步和 Task，异步方法不返回 out，无网络运行库 | 本地分发 | tars2cs | 二进制往返、[共享类库](../tarscsharp/projects.md)、进程内同步和异步调用 |
| [Swift](swift.md) | Codable，另有 codec_only | 模型模式无代理 | 模型模式无 | — | JSON 与 TarsKit 字段往返、[同名类型隔离](../tarsios/modules.md)，未测 RPC |
| [Objective-C](objc.md) | 模型模式无 | 默认代理为占位实现 | 模型模式无 | tars2oc | Foundation 模型读写，[旧协议](../tarsios/migration.md)的 ARC 与手动内存管理语法检查 |

双向 RPC 表示该语言分别充当客户端和服务端，与 Go 对端通信。Go 自身也会做本地互调。九种服务端都实现 Hello 和 UserService，使用同一个 [Go 客户端](demo/client.go)读取单个对象、列表并检查更新业务码。PHP 另有一个只处理 Hello 的单请求入口。生成的其他异步接口、旧版运行库兼容性和生产部署不在这组测试范围内。

[运行示例](demo/README.md) · [查看命令与产物](README.md) · [检查运行时依赖](demo/README.md)
