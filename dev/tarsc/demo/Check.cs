using System;
using TestApp;

sealed class Service : HelloServant {
    public override string hello(int no, string name) => "Hello, " + name;
}

class Check {
    static void Main() {
        var src = new User { No = 1, Name = "Tars" };
        var stream = new TarsOutputStream();
        src.WriteTo(stream);
        var dst = new User();
        dst.ReadFrom(new TarsInputStream(stream.ToByteArray()));
        var proxy = new HelloPrx();
        var service = new Service();
        proxy.SetInvokeFunc(service.Dispatch);
        proxy.SetInvokeAsyncFunc((method, data) =>
            System.Threading.Tasks.Task.FromResult(service.Dispatch(method, data)));
        if (dst.No != 1 || dst.Name != "Tars" || proxy.hello(dst.No, dst.Name) != "Hello, Tars")
            throw new Exception("round trip failed");
        var reply = proxy.helloAsync(dst.No, dst.Name).GetAwaiter().GetResult();
        if (reply != "Hello, Tars") throw new Exception("async call failed");
        Console.WriteLine($"{dst.No} {dst.Name}");
    }
}
