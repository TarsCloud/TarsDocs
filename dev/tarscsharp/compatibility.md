# 跨语言核对同一个 User

使用 [Hello.tars](../tarsc/Hello.tars) 中的 `User(1, "Tars")`。先运行 [Android](../tarsandroid/codec.md) 或 [Swift](../tarsios/codec.md) 示例，拿到原始字段字节。再将[控制台工程](quickstart.md)的 App/Program.cs 替换为下面的代码。

```csharp
using TestApp;

var expected = Convert.FromHexString("0001160454617273");
var row = new User();
row.ReadFrom(new TarsInputStream(expected));
if (row.No != 1 || row.Name != "Tars") throw new Exception("decode");
var output = new TarsOutputStream();
row.WriteTo(output);
if (!output.ToByteArray().SequenceEqual(expected)) throw new Exception("encode");
Console.WriteLine(Convert.ToHexString(output.ToByteArray()));
```

执行 `dotnet run --project App`，预期输出 `0001160454617273`。这个样本由两个必填字段构成，编码顺序固定。推广到其他样本时按下表选择比较方法。

| 样本 | 比较方式 |
| --- | --- |
| 中文或空字符串 | 解码后逐字符比较，并检查 UTF-8 字节长度 |
| 缺少可选字段 | 检查接收方默认值，允许发送方省略默认值 |
| 列表和字典 | 列表按顺序比较，字典按键值比较 |
| 历史 TUP 包 | 先用[对应运行库](tup.md)拆包，避免混用字段流和完整帧 |

这项检查验证了固定样本的读写。它无法覆盖网络连接、请求路由或完整版本兼容性。
