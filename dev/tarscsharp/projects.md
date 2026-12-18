# 用独立类库共享代理和模型

先运行 [.NET 8 入门](quickstart.md)。本例在另一空目录放入 [Hello.tars](../tarsc/Hello.tars) 和 [UserService.tars](../tarsc/UserService.tars)。使用 .NET 8 SDK。将两个模块的生成文件加入同一类库，消费项目通过项目引用使用它们，避免重复编译 TarsCodec.cs。

```sh
dotnet new classlib --framework net8.0 --no-restore -o Contracts
dotnet new console --framework net8.0 --no-restore -o Client
dotnet add Client/Client.csproj reference Contracts/Contracts.csproj
tarsc --csharp_out=Contracts/Generated Hello.tars UserService.tars
```

将以下代码保存为 Client/Program.cs。这里用一个进程内适配器把方法名和请求字节交给 Dispatch。两个模块的模型使用完整命名空间。两个用户类型之间的字段转换由业务代码负责。

```csharp
var proxy = new Demo.UserServicePrx();
var adapter = new LocalAdapter(new DirectoryService());
proxy.SetInvokeFunc(adapter.Send);
var input = new TestApp.User { No = 42, Name = "Tars" };
if (proxy.getUser(input.No, out var user) != 0 ||
    user.Id != input.No || user.Name != input.Name)
    throw new Exception("getUser failed");
if (proxy.getUsers(new List<long> { 43, 42, 43 }, out var batch) != 0 ||
    !batch.Select(u => u.Id).SequenceEqual(new long[] { 43, 42, 43 }))
    throw new Exception("unexpected batch");
try {
    await proxy.getUserAsync(42);
    throw new Exception("missing binding went unnoticed");
} catch (InvalidOperationException) {
    Console.WriteLine("async binding required");
}
proxy.SetInvokeAsyncFunc(adapter.SendAsync);
if (await proxy.getUserAsync(42) != 0) throw new Exception("async failed");
Console.WriteLine($"{user.Id} {user.Name} {batch.Count}");

sealed class LocalAdapter(Demo.UserServiceServant service) {
    public byte[] Send(string method, byte[] data) => service.Dispatch(method, data);
    public Task<byte[]> SendAsync(string method, byte[] data) =>
        Task.FromResult(Send(method, data));
}

sealed class DirectoryService : Demo.UserServiceServant {
    static Demo.UserInfo Find(long id) => new() { Id = id, Name = "Tars" };
    public override int getUser(long id, out Demo.UserInfo user) {
        user = Find(id);
        return 0;
    }
    public override int getUsers(List<long> ids, out List<Demo.UserInfo> users) {
        users = ids.Select(Find).ToList();
        return 0;
    }
    public override int updateUser(Demo.UserInfo user) => throw new NotSupportedException();
}
```

在两个项目的父目录运行。

```sh
dotnet run --project Client
```

预期依次输出 `async binding required` 和 `42 Tars 3`。前者验证同步绑定不会自动注册异步委托。需要 out 对象时使用同步调用。Task.FromResult 只包装已完成的本地分发，接入网络时替换适配器并遵循[传输约定](transport.md)。本例没有实现持久化或 updateUser。
