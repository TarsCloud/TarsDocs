# Tars 统一 IDL 编译器（tarsc）

`tarsc` 把一份 `.tars` 接口定义转换为多种语言的代码。客户端和服务端可以用不同语言，共用同一份数据结构和方法签名。

## 第一次生成代码

[安装 tarsc](tarsc/install.md) 后，将 [Hello.tars](tarsc/Hello.tars) 保存到空目录。它定义了用户结构 `User` 和方法 `Hello.hello`。在该目录执行下面的命令。

```sh
tarsc -o cpp:gen/cpp Hello.tars
```

打开 `gen/cpp/Hello.h`，找到 `User` 和 `HelloPrx` 就说明生成成功。生成文件只需要编译器。要运行程序，还需相应语言的运行库。

也可以一次生成 Go 和 Java 代码。

```sh
tarsc -o go:gen/go -o java:gen/java Hello.tars
```

## 从你的任务开始

| 我想做什么 | 从这里开始 |
| --- | --- |
| 跟着示例走一遍 | [五分钟上手](tarsc/quickstart.md) |
| 编写或修改接口 | [编写 IDL](tarsc/idl.md) |
| 找某种语言的生成命令和调用代码 | [各语言使用指南](tarsc/README.md) |
| 运行服务、接入构建或发布 SDK | [工程实践](tarsc/practice.md) |
| 查询生成选项 | [命令行参考](tarsc/command.md) |
| 替换旧工具或定位错误 | [迁移与常见问题](tarsc/faq.md) |

## 选择语言

[C++](tarsc/cpp.md) · [Go](tarsc/go.md) · [Java](tarsc/java.md) · [Kotlin](tarsc/kotlin.md) · [Node.js](tarsc/nodejs.md) · [TypeScript](tarsc/typescript.md) · [Python](tarsc/python.md) · [PHP](tarsc/php.md) · [Rust](tarsc/rust.md) · [Android](tarsc/android.md) · [C](tarsc/c.md) · [C#](tarsc/csharp.md) · [Swift](tarsc/swift.md) · [Objective-C](tarsc/objc.md)

各语言的编解码、客户端与服务端支持程度不同，接入前请查[能力对照表](tarsc/capabilities.md)。本手册的[编译器源码](https://github.com/TarsCloud/protoc/tree/ef70e0959007e8a25d085f779890f00a8b4ceeba)与 [SDK 版本说明](tarsc/versions.md)可用于复现实例。已有 `.proto` 文件请使用 Protobuf 工具链。
