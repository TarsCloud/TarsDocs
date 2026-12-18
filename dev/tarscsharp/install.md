# 准备 .NET 开发环境

安装 .NET 8 SDK 和 [tarsc](../tarsc/install.md)。在准备创建项目的目录检查实际使用的工具，避免父目录的 global.json 选择了其他 SDK。

```sh
dotnet --list-sdks
dotnet --version
tarsc --help
```

需要能创建 net8.0 工程的 SDK。只有 .NET Runtime 的环境无法使用 `dotnet new`。本章命令采用 Bash，C# 示例使用 SDK 模板的隐式 using。

| 项目 | 准备内容 |
| --- | --- |
| [新控制台工程](quickstart.md) | Hello.tars、Check.cs，原生生成器随模块输出 TarsCodec.cs |
| [多个项目共享模型](projects.md) | 一个公共类库，消费项目通过项目引用使用 |
| [已有 TUP 项目](tup.md) | 配套 Tup.Tars 运行库及兼容生成文件，单独编译 |

原生示例不需要安装网络 SDK 或启动 Tars 服务。若项目将可空警告视为错误，先在独立控制台工程记录生成代码的诊断，见[排错](faq.md)。
