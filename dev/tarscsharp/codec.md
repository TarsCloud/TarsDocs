# C# 结构体编解码

沿用[控制台工程](quickstart.md)。修改实际参与编译的 App/Program.cs，在 Main 中、src.WriteTo(stream) 之后加入以下检查。

```csharp
var bytes = stream.ToByteArray();
if (BitConverter.ToString(bytes) != "00-01-16-04-54-61-72-73")
    throw new Exception("Unexpected User encoding");
```

保存后在 App 的父目录运行 `dotnet run --project App`，应输出 `1 Tars`。修改根目录中的 Check.cs 不会更新已复制的入口。

这里的 no 为 1，name 是四字节 UTF-8 字符串 Tars。字节只包含两个字段。用新的 TarsInputStream 交给目标对象 ReadFrom，再比较字段值。按[跨语言校验](compatibility.md)与 [Swift](../tarsios/swift.md) 联调时请区分十六进制展示和实际传输的 byte[]。

多文件工程统一生成，公共模型只编译一次。更换生成器时一起更新 TarsCodec.cs，按[嵌套容器示例](../tarsc/others.md)检查非空列表、枚举和空列表。业务长整数跨 JS 边界时另查[精度要求](../tarsc/types.md)。
