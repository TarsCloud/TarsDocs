# Swift 二进制模型按 Target 隔离

两个团队各自定义 User 时，IDL 模块和生成目录不会自动变成 Swift 命名空间。在同一 Target 编译两个 User 会出现 invalid redeclaration。JSON 工程可用 [models_only,namespaced](../tarsc/multi-file.md)。1.1.0 会拒绝 codec_only,namespaced。1.1.0-dev.2 会忽略这里的 namespaced，仍生成 User。两者都需要将二进制同名类型放在不同 Swift 模块。

## 准备两个输入

按 [TarsKit 接入](swift.md)设置 TARS_ROOT，在新目录分别保存 Account.tars 和 Billing.tars。每个文件只包含一个模块。

```cpp
module Account { struct User { 0 require int id; }; };
```

```cpp
module Billing { struct User { 0 require int id; }; };
```

在同一目录保存 Package.swift。每个 Target 只编译自己的生成目录，并显式依赖同一份 TarsKit。

```swift
// swift-tools-version: 5.7
import PackageDescription
import Foundation
let root = ProcessInfo.processInfo.environment["TARS_ROOT"]!
let kit = Target.Dependency.product(name: "TarsKit", package: "tup-swift")
let package = Package(name: "Teams",
    dependencies: [.package(path: root + "/tup/tup-swift")],
    targets: [
        .target(name: "AccountAPI", dependencies: [kit]),
        .target(name: "BillingAPI", dependencies: [kit]),
        .executableTarget(name: "Join", dependencies: ["AccountAPI", "BillingAPI", kit])
    ])
```

保存为 main.swift。这里两边的 id 都是 tag 0 的必填 int，含义和编码一致，才可以交换字段流。

```swift
import AccountAPI
import BillingAPI
import TarsKit

let source = AccountAPI.User(id: -1)
let output = TarsOutputStream()
try source.writeTo(output)
var target = BillingAPI.User()
try target.readFrom(TarsInputStream(output.data))
precondition(target.id == source.id)
print(target.id)
```

```sh
mkdir -p Sources/Join
cp main.swift Sources/Join/
tarsc --swift_out=codec_only:Sources/AccountAPI Account.tars
tarsc --swift_out=codec_only:Sources/BillingAPI Billing.tars
swift run Join
```

预期输出 `-1`。独立发版时可把两个库 Target 拆到两个 Package，保留不同的 Target 名，在消费端只链接各自的库产品。不要再次把生成的 .swift 文件加入应用 Target。若模型含嵌套结构、枚举字段或普通列表，请先核对 [codec_only 的类型限制](swift.md)。
