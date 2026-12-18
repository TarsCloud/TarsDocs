# 读写带列表和字典的用户记录

沿用[控制台工程](quickstart.md)，在 App 的上级目录放入 [UserService.tars](../tarsc/UserService.tars)，执行 `tarsc --csharp_out=App/Generated UserService.tars`。将 App/Program.cs 替换为以下代码。

```csharp
using Demo;

var user = new UserInfo {
    Id = 42, Name = "小林", Status = UserStatus.DISABLED,
    Tags = new List<string> { "reader", "editor" },
    Attrs = new Dictionary<string, string> { ["lang"] = "zh" }
};
foreach (var src in new[] { user, new UserInfo { Id = 43, Name = "Tars" } }) {
    var stream = new TarsOutputStream();
    src.WriteTo(stream);
    var copy = new UserInfo();
    copy.ReadFrom(new TarsInputStream(stream.ToByteArray()));
    if (copy.Id != src.Id || copy.Name != src.Name || copy.Status != src.Status ||
        !copy.Tags.SequenceEqual(src.Tags) || copy.Attrs.Count != src.Attrs.Count ||
        src.Attrs.Any(pair => !copy.Attrs.TryGetValue(pair.Key, out var v) || v != pair.Value))
        throw new Exception("UserInfo mismatch");
    Console.WriteLine($"{copy.Id} {copy.Name} {copy.Status} {copy.Tags.Count} {copy.Attrs.Count}");
}
```

执行 `dotnet run --project App`，预期得到以下两行。

```text
42 小林 DISABLED 2 1
43 Tars NORMAL 0 0
```

第二条记录验证空集合和默认枚举。每条记录都重新创建流和接收对象，防止上一条记录的字段残留。需要进程内批量查询时继续阅读[共享类库示例](projects.md)。
