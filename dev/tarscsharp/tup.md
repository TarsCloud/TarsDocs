# 用旧版 UniPacket 往返一个 TUP 请求包

适用于已有 `tup/tup-csharp` 源码的项目。这里单独建立测试目录，只复制运行库，不包含原来的 Program.cs、测试类或原生 TarsCodec.cs。在 Tars 工作区根目录设置 `export TARS_ROOT="$PWD"`，再进入一个空目录。

```sh
dotnet new console --framework net8.0 --no-restore -o Old
cp -R "$TARS_ROOT/tup/tup-csharp/"{tup,tars,util} Old/
```

将 Old/Program.cs 替换为以下代码。示例使用版本 2，参数名和大小写必须与读取端一致。

```csharp
using Tup;
var packet = new UniPacket { ServantName = "Demo.UserObj", FuncName = "lookup", RequestId = 7 };
packet.setVersion(2);
packet.Put("name", "Tars");
var data = packet.Encode();
var copy = new UniPacket();
copy.Decode(data);
Console.WriteLine($"{copy.RequestId} {copy.Get<string>("name")}");
```

执行 `dotnet run --project Old`，预期最后输出 `7 Tars`。对象名、方法名和请求编号只是包内数据，这次测试没有访问服务器。旧源码在现代 SDK 中可能产生可空引用和代码分析警告。

`UniPacket.Encode()` 包含长度、请求头及命名参数区。不要把结果直接交给原生 User.ReadFrom，也不要重复添加长度。若参数本身是旧结构体，先按[兼容模式](migration.md)生成匹配 Tup.Tars 的类，再用历史报文确认参数名、类型和版本。
