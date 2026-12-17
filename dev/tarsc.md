# Tars 统一 IDL 编译器（tarsc）使用指南

用 `tarsc` 把一份 `.tars` 接口定义生成各语言的类型、编解码代码和 RPC 接口。编译器来自 [TarsCloud/protoc](https://github.com/TarsCloud/protoc)，命令名是 `tarsc`，输入为 [.tars 接口文件](tarsc/idl.md)。已有 .proto 文件请继续使用对应的 Protobuf 工具链。本指南覆盖 14 种语言，SDK 示例以 `1.1.0-dev.2`（protoc 提交 f289ab1）为基准。当前源码增加了字段编号、RPC 参数上限和 JVM 参数槽位检查，旧版生成器可能在目标语言编译阶段才暴露问题。稳定版 `1.0.0` 可运行基础 Hello，部分高级用法有[版本差异](tarsc/versions.md)。使用其他版本时先运行 `tarsc --version` 和 `tarsc --list-langs`。

## 从你的任务开始

| 我想做什么 | 建议步骤 |
| --- | --- |
| 第一次生成代码 | [安装](tarsc/install.md) → [快速入门](tarsc/quickstart.md) → [选择语言与运行时](tarsc/capabilities.md) |
| 设计多语言接口 | [字段、状态码与重试约定](tarsc/design.md) |
| 排查两端数据不一致 | [Python 写入、Node.js 读取](tarsc/debug.md) |
| 定义和复用字段默认值 | [常量、默认值与初始化](tarsc/defaults.md) |
| 编写自己的接口 | [IDL 语法](tarsc/idl.md) → [字段类型表](tarsc/types.md) → [key 与 routekey](tarsc/routing.md) |
| 多团队维护同一套协议 | [跨语言命名](tarsc/naming.md) → [统一交付](tarsc/commerce.md) → [独立发版与回滚](tarsc/multi-team.md) |
| 跑一个业务项目 | [订单创建、分页与跨语言查询](tarsc/orders.md) |
| 新建独立项目 | [获取示例并从空目录构建](tarsc/getting-started.md) → [本地运行两端](tarsc/demo/README.md) |
| 接入已有业务工程 | [确认 SDK 锁定版本](tarsc/versions.md) → [按语言生成](tarsc/README.md) → [集成构建](tarsc/build.md) |
| 替换旧 tars2xxx | [对照旧命令并准备回退](tarsc/migration.md) → [验证新旧调用](tarsc-migration.md) |
| 处理复杂接口 | [类型与 out 参数](tarsc/types.md) · [跨文件引用](tarsc/multi-file.md) · [语言选项](tarsc/options.md) |
| 传递大整数编号 | [JS 和 TS 的适用范围](tarsc/types.md) → [用 Go 客户端验证 64 位编号](tarsc/demo/README.md) |
| 在多个项目间切换编译器 | [版本选择、回退和离线分发](tarsc/versions.md) |
| 修改已上线接口 | [追加可选字段并验证两版数据互读](tarsc/evolution.md) |
| 批量生成与交付 | [响应文件、描述文件与插件](tarsc/advanced.md) · [调用样例与合并 IDL](tarsc/tools.md) |
| 查参数或排错 | [命令行参考](tarsc/command.md) · [常见问题](tarsc/faq.md) |

## 选择语言

下表列出本指南示例生成的内容。点击语言查看命令、文件位置和调用方法。生成代理后，应用仍需相应语言的运行时和可访问的服务。

| 语言 | 目标名 | 生成内容与使用条件 |
| --- | --- | --- |
| [C++](tarsc/cpp.md) | cpp | 头文件包含类型、代理和服务基类，链接 TarsCpp |
| [Go](tarsc/go.md) | go | 结构体、代理、服务接口和分发代码，使用 TarsGo |
| [Java](tarsc/java.md) | java | 类型、代理和服务端，可分端生成 |
| [Kotlin](tarsc/kotlin.md) | kotlin | 数据类、代理、协程扩展和服务端，使用 TarsJava |
| [Node.js](tarsc/nodejs.md) | node | 用 runtime=tars 生成 @tars 客户端或服务端 |
| [TypeScript](tarsc/typescript.md) | typescript | 同上，包含参数、响应和回调类型 |
| [Python](tarsc/python.md) | python | Python 包、代理和服务基类，使用 TarsPython |
| [PHP](tarsc/php.md) | php | 结构体、代理和服务接口，依赖扩展与 PHP SDK |
| [Rust](tarsc/rust.md) | rust | 结构体、异步代理、服务 trait 和分发实现 |
| [Android](tarsc/others.md) | android | 默认生成 Java 类型与编解码，加 client 可生成直连代理 |
| [C](tarsc/others.md) | c | 类型和 TUP 编解码，无 RPC |
| [C#](tarsc/others.md) | csharp | 编解码和进程内调用，网络调用需自行接入 |
| [Swift](tarsc/others.md) | swift | 可单独生成模型或编解码，默认 RPC 依赖待验证 |
| [Objective-C](tarsc/others.md) | objc | 建议使用模型模式，默认代理为占位实现 |

试用时将输出写入新目录。切换生产构建前，用项目实际的 SDK 和数据验证新旧客户端、服务端互调。
