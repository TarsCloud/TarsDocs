# 统一 IDL 编译器

> [TarsCpp 使用统一编译器（预览）](tarscpp/tarsc.md)
[下载 tarsc v1.0.0](https://github.com/TarsCloud/protoc/releases/tag/v1.0.0) · [安装指南](https://github.com/TarsCloud/protoc/blob/v1.0.0/docs/release.zh.md)

在 [编译器仓库](https://github.com/TarsCloud/protoc) 根目录使用 Go 1.21+ 构建 tarsc。下面的示例用同一份 hello.tars 生成三种语言的代码。

```bash
go build -o tarsc ./cmd/tarsc
./tarsc -o cpp:gen/cpp -o java:gen/java -o rust:gen/rust --manifest_out=gen/files.json hello.tars
```

在 gen/files.json 中检查输出路径。预编译包和兼容范围见同一编译器版本的 docs/distribution.zh.md。生产项目在完成运行时验证之前继续使用原有工具。

[Java、Kotlin 和 Rust 共用 tarsc（预览）](tarsc-jvm-rust.md)

- [Go 统一编译器（预览）](tarsgo/tarsc.md)
- [Python 代码生成（预览）](tarspython/tarsc.md) · [Python Hello](../hello-world/tarspython.md)
- [Rust 代码生成与 Cargo 集成（预览）](tarsrust/tarsc.md)

- [C#、Swift、Objective-C 和独立工具（预览）](tarsc-other-tools.md)

- [迁移与回退（预览）](tarsc-migration.md)
