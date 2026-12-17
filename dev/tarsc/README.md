# 各语言生成命令速查

[按语言选择生成命令](../tarsc.md) · [安装](install.md) · [快速入门](quickstart.md) · [命令行](command.md) · [常用场景](examples.md) · [迁移](migration.md) · [排错](faq.md)

[能力对照表](capabilities.md) · [接口演进](evolution.md) · [直接运行服务与客户端](demo/README.md) · [业务接口示例](types.md) · [语言选项](options.md) · [跨模块引用](multi-file.md) · [统一交付](commerce.md) · [独立发版](multi-team.md) · [跨语言命名](naming.md)

[多语言接口设计](design.md) · [跨语言排查](debug.md) · [编写 IDL](idl.md) · [常量与默认值](defaults.md) · [订单实战](orders.md) · [工程构建](build.md) · [高级功能](advanced.md) · [辅助工具](tools.md)

本目录的 [Hello.tars](Hello.tars) 可直接复制到空目录运行示例。请将业务实现放在生成目录之外。

从下面选择一条命令，在 Hello.tars 所在目录执行。点击语言名称查看运行时依赖、导入方式和使用示例。

| 语言 | 生成命令 |
| --- | --- |
| [C++](cpp.md) | `tarsc --cpp_out=gen/cpp Hello.tars` |
| [Go](go.md) | `tarsc --go_out=gen/go Hello.tars` |
| [Java](java.md) | `tarsc --java_out=gen/java Hello.tars` |
| [Kotlin](kotlin.md) | `tarsc --kotlin_out=gen/kotlin Hello.tars` |
| [Node.js 客户端](nodejs.md) | `tarsc --node_out=runtime=tars,client=true:gen/client Hello.tars` |
| [TypeScript 客户端](typescript.md) | `tarsc --typescript_out=runtime=tars,client=true:gen/ts-client Hello.tars` |
| [Python](python.md) | `tarsc --python_out=gen/python Hello.tars` |
| [PHP](php.md) | `tarsc --php_out=gen/php Hello.tars` |
| [Rust](rust.md) | `tarsc --rust_out=src/generated Hello.tars` |
| [Android](others.md) | `tarsc --android_out=gen/android Hello.tars` |
| [C](others.md) | `tarsc --c_out=gen/c Hello.tars` |
| [C#](others.md) | `tarsc --csharp_out=gen/cs Hello.tars` |
| [Swift 模型](others.md) | `tarsc --swift_out=models_only:gen/swift Hello.tars` |
| [Objective-C 模型](others.md) | `tarsc --objc_out=models_only:gen/objc Hello.tars` |
