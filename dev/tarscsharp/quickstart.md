# 用 .NET 8 运行 Hello

本例只验证字段读写和进程内调用。旧版命名参数包另见 [TUP 示例](tup.md)。

在空目录放入 [Hello.tars](../tarsc/Hello.tars) 和 [Check.cs](../tarsc/demo/Check.cs)，安装 .NET 8 SDK，确保 PATH 中有 tarsc。下面使用 Bash。PowerShell 中将 cp 那行替换为 `Copy-Item Check.cs App/Program.cs`。

```sh
dotnet new console --framework net8.0 --no-restore -o App
cp Check.cs App/Program.cs
tarsc --csharp_out=App/Generated Hello.tars
dotnet run --project App
```

预期输出 `1 Tars`。SDK 风格的项目自动包含子目录下的 .cs，保留一个入口即可。已有工程不要覆盖 Program.cs，可只生成到项目内的 Generated 并把调用写入现有入口。若项目启用了可空警告即错误，先核对生成代码的可空注解策略。

示例依次检查结构体写入和读取、同步 hello、异步 helloAsync。Service 在同一进程内分发，无需监听端口。使用 Mono 与 Roslyn 的工程可在 docs/dev/tarsc 下运行 `bash demo/run.sh csharp`，见[运行环境](../tarsc/demo/README.md)。接入网络前阅读[传输约定](transport.md)。
