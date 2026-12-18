# 平台示例附录

首次接入请先选择语言。下文列出各生成模式的文件清单和运行验证。

[Android](android.md) · [C#](csharp.md) · [Swift](swift.md) · [Objective-C](objc.md) · [C](c.md) · [Windows C++](../tarscpp/windows.md)

以下命令都使用 [Hello.tars](Hello.tars)。每种模式写到不同目录，以免旧代理混入仅包含模型的构建。

## 直接运行

在 `docs/dev/tarsc` 执行。Android 用例先在另一终端启动 `bash demo/run.sh server`，其余四项无需服务端。具体依赖见[环境准备](demo/README.md)。

| 目标 | 命令 | 实际检查 |
| --- | --- | --- |
| Android | `bash demo/run.sh android` | [JVM 上直连与 Future](demo/AndroidClient.java)，输出 Hello, Tars 42 |
| C | `bash demo/run.sh c` | [TUP 二进制编解码](demo/check.c)，输出 1 Tars |
| C# | `bash demo/run.sh csharp` | [二进制读写和进程内调用](demo/Check.cs)，输出 1 Tars |
| Swift | `bash demo/run.sh swift` | [Codable 往返](demo/main.swift)，输出 1 Tars |
| Objective-C | `bash demo/run.sh objc` | [Foundation 对象属性](demo/main.m)，输出 1 Tars |

## Android

多人分别生成时，先核对包前缀、模块名和类名。两个文件只要都定义 Shop::Row，默认都会写到 prx/Shop/Row.java。当前源码版对模型、枚举、cnst 下的常量和客户端代理都写入来源标记。第二个来源试图覆盖时会报 conflicting outputs，原文件保留。同一来源修改字段后可以重新生成。由不同 JSON 发布的同名模型也应先确认归属，换版本时用新目录生成并整体替换。旧的无标记文件不能靠这项检查保护。

```sh
tarsc --android_out=gen/android Hello.tars
tarsc --android_out=client:gen/android-client Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/android-client/prx/TestApp/HelloPrx.java
gen/android-client/prx/TestApp/User.java
gen/android/prx/TestApp/User.java
```

第一条生成 `prx/TestApp/User.java`。第二条还会生成 `HelloPrx.java`。将第二个目录作为源码根目录，引入配套的 tars-android 和 tars-codec JAR。在后台线程执行：

```java
try (com.qq.tars.android.TarsClient client = new com.qq.tars.android.TarsClient(
        "127.0.0.1", 10000, "TestApp.HelloServer.HelloObj", 5000)) {
    prx.TestApp.HelloPrx proxy = new prx.TestApp.HelloPrx(client);
    System.out.println(proxy.hello(1, "Tars"));
}
```

在设备上请换成可访问的服务地址。异步调用 `proxy.async_hello(1, "Tars")` 返回 Future。[JVM 示例](demo/AndroidClient.java)将 get 等待时间限制为 5 秒，Android 应在后台线程等待，更新界面时再切回主线程。旧 Agent 和回调需要另行迁移。

## C

```sh
tarsc --c_out=gen/c Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/c/Hello.c
gen/c/Hello.h
```

将 `Hello.c` 加入编译，包含 `Hello.h`，配置提供 `Tars_c.h` 的 TUP C 运行时。用 `TestApp_User_new()` 创建对象，使用 `TestApp_User_writeTo` 和 `TestApp_User_readFrom` 编解码，用 `TestApp_User_del(&user)` 释放。该目标不生成 RPC 代理。

## C#

```sh
tarsc --csharp_out=gen/cs Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/cs/TestApp/Hello.cs
gen/cs/TestApp/HelloPrx.cs
gen/cs/TestApp/HelloServant.cs
gen/cs/TestApp/TarsCodec.cs
```

将 `TestApp` 下的 Hello.cs、TarsCodec.cs、HelloPrx.cs、HelloServant.cs 一起加入工程。用 `new TestApp.User { No = 1, Name = "Tars" }` 创建对象。同步 hello 用 `SetInvokeFunc` 注册调用函数。异步 helloAsync 还要单独注册 `SetInvokeAsyncFunc`，否则会抛出 InvalidOperationException。[完整示例](demo/Check.cs) 用 Task.FromResult 包装本地 Dispatch 的返回值，只演示进程内调用。

**需要 out 结果时使用同步方法。** 以 [UserService.tars](UserService.tars) 为例，生成的 `getUser(long id, out UserInfo user)` 返回 int 业务码，`getUserAsync(long id)` 只返回 `Task<int>`，异步签名中没有 user。先生成代码并将 Demo 目录下的文件加入工程。

```sh
tarsc --csharp_out=gen/cs UserService.tars
```

假设 proxy 是已绑定同步调用函数的 `Demo.UserServicePrx`，可以这样读取结果。

```csharp
Demo.UserInfo user;
int code = proxy.getUser(42L, out user);
if (code != 0) throw new System.Exception("getUser failed: " + code);
System.Console.WriteLine(user.Name);
```

旧版 Tup.Tars 工程见[兼容工具](../tarsc-other-tools.md)。

## C# 枚举参数、返回值与 out

假设 Business 模块声明 `enum State { PENDING = 11, READY = 21 };` 和 `interface Order { State change(State next, out State previous); };`。将生成的模型、编解码、代理和 Servant 加入工程。服务端继承 OrderServant，在 change 中给 previous 赋 PENDING，并返回 next。给 OrderPrx 实例 proxy 注册同步和异步调用函数后可这样验证。

```csharp
if (proxy.change(State.READY, out var before) != State.READY || before != State.PENDING)
    throw new Exception("同步调用的状态不正确");
if (proxy.changeAsync(State.READY).GetAwaiter().GetResult() != State.READY)
    throw new Exception("异步调用的状态不正确");
```

同步方法返回新状态并带回 previous。异步方法只返回新状态。这里的阻塞等待用于命令行验证，在异步应用中使用 await。枚举在二进制中按 int32 读写。若旧代码报 CS0452 并指向 WriteStruct 或 Read<State>，请用当前编译器重新生成代理和服务端。不同命名空间的同名枚举不能直接互换，使用 `Common.State.OPEN` 等完整名称。公共模型和嵌套容器见[多文件工程](multi-file.md)。

## Swift

```sh
tarsc --swift_out=models_only:gen/swift Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/swift/TestApp/TestAppTypes.swift
```

将 `TestApp/TestAppTypes.swift` 加入应用目标。User 遵循 Codable，可用 Foundation 的 JSONEncoder 和 JSONDecoder 往返验证。需要标量和字节向量的 Tars 二进制编解码时使用 `--swift_out=codec_only:gen/swift-codec`，链接 TarsKit。

对 [UserService.tars](UserService.tars) 的可选枚举，JSON 缺少 status 时得到 nil。若业务约定缺省为 NORMAL，可以在读取时指定 0。生成模型后，将以下 Swift 代码保存为 main.swift，与 `gen/swift/Demo/DemoTypes.swift` 一起编译。

```sh
tarsc --swift_out=models_only:gen/swift UserService.tars
```

```swift
import Foundation
let samples = [
    #"{"id":42,"name":"Tars"}"#,
    #"{"id":42,"name":"Tars","status":null}"#,
    #"{"id":42,"name":"Tars","status":0}"#,
    #"{"id":42,"name":"Tars","status":77}"#
]
for sample in samples {
    do {
        let user = try JSONDecoder().decode(UserInfo.self, from: Data(sample.utf8))
        print(user.status == nil, user.status?.rawValue ?? 0)
    } catch DecodingError.dataCorrupted(let context) {
        print("dataCorrupted", context.codingPath.last?.stringValue ?? "?")
    }
}
```

```sh
swiftc gen/swift/Demo/DemoTypes.swift main.swift -o read-user
./read-user
```

预期依次输出以下四行。

```text
true 0
true 0
false 0
dataCorrupted status
```

缺失和 null 都会得到 nil，显式 0 会解码成 NORMAL。77 超出枚举范围，整个 UserInfo 解码失败，`?? 0` 不会执行。上例捕获错误并显示字段路径。需要原样转发新值的网关可以保留原始 JSON，或先用 Int32? 接收字段并保存原始数字，再用 `UserStatus(rawValue:)` 判断是否已知。多模块同名模型见[多文件工程](multi-file.md)。

### Swift 中有相同数值的枚举成员

`enum Phase { OLD = 1, NEW = OLD, ALSO = 1, DONE };` 生成两个唯一的 case，后两个别名以静态常量引用第一个 case。`Phase.nEW == Phase.oLD` 为 true，`Phase.allCases.count` 为 2。用原始值 1 解码后 description 为 OLD。switch 按唯一 case 分支处理，不能通过别名识别来源。

## Objective-C

```sh
tarsc --objc_out=models_only:gen/objc Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/objc/TestAppHello.h
gen/objc/TestAppHello.m
```

将 `TestAppHello.h` 和 `TestAppHello.m` 加入启用 ARC 的 Foundation 工程，创建 `TestAppUser *user = [TestAppUser new];` 并设置 no 和 name。默认代理仍为占位实现。使用 TarsObjectV2 的旧项目请查阅[ARC 与非 ARC 迁移步骤](../tarsios/migration.md)。

## 遇到异步错误怎么办

C# 应在 await 调用点处理传输函数抛出的异常。命令行[本地分发示例](demo/Check.cs)通过 GetAwaiter().GetResult() 观察任务结果，UI 程序应使用 await。Android 等待 Future 时，超时后停止读取 Holder，捕获 InterruptedException 时恢复线程中断标志，ExecutionException 的 cause 才是实际调用错误。

## C# 批量调用和嵌套容器

沿用本页同步 getUser 的绑定方式，服务端要实现 getUsers 并初始化 out 列表。客户端可用 `proxy.getUsers(new List<long>{43,42,43}, out batch)`，其中 batch 的类型为 `List<Demo.UserInfo>`。先判断业务码，再检查条数和顺序。空请求应返回空列表。异步方法只返回业务码。

旧生成器处理枚举列表或多层容器时，可能只写出元素数量，接收端报 Required field not found。升级后把生成的模型和 TarsCodec.cs 一起替换，重新编译。先用一个非零枚举、两个子列表、本地 WriteTo 和 ReadFrom 验证，再接入其他语言。支持范围见[复杂类型表](types.md)。

## 接入共享 IDL

先选择编解码、本地分发或 Android 客户端对应的生成模式。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。
