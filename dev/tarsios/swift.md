# Swift 与 TarsKit 二进制互通

在 Xcode 中通过 Add Local Package 选择 TarsTup 的 tup-swift 目录，把 TarsKit 产品链接到应用目标。检查其中有 Package.swift 和 Sources/TarsKit。旧检出如果只有模型示例，请先按[版本表](../tarsc/versions.md)准备配套源码。需要 Swift 5.7 或以上。仅做 JSON 读写时可以只用 [Codable 模型](../tarsc/others.md)。

## 从命令行验证

在空目录放入 [Hello.tars](../tarsc/Hello.tars)，设置 TARS_ROOT 指向包含 tup 的目录。保存下面两个文件。示例读取对象字段，不包含 TUP 包头或网络帧。

Package.swift

```swift
// swift-tools-version: 5.7
import PackageDescription
import Foundation
let root = ProcessInfo.processInfo.environment["TARS_ROOT"]!
let package = Package(name: "Probe",
    dependencies: [.package(path: root + "/tup/tup-swift")],
    targets: [.executableTarget(name: "Probe", dependencies: [
        .product(name: "TarsKit", package: "tup-swift")
    ])])
```

main.swift

```swift
import Foundation
import TarsKit
let stream = TarsOutputStream()
try User(no: 1, name: "Tars").writeTo(stream)
var copy = User()
try copy.readFrom(TarsInputStream(stream.data))
precondition(copy.no == 1 && copy.name == "Tars")
print(stream.data.map { String(format: "%02x", $0) }.joined())
```

```sh
mkdir -p Sources/Probe
cp main.swift Sources/Probe/
tarsc --swift_out=codec_only:Sources/Probe Hello.tars
swift run Probe
```

预期输出 `0001160454617273`。将 Sources/Probe/TestApp/HelloTypes.swift 加入 Xcode 的应用目标时，不要复制命令行入口 main.swift。可用[固定字节样本](codec.md)再验证读取方向。每条报文新建流，解码异常由调用方捕获。多团队联调可与 [C](../tarsc-runtime/c.md) 和 [C#](../tarscsharp/codec.md) 比较相同的字段字节。

codec_only 支持标量和 vector<byte>。嵌套结构、普通列表和枚举字段请先评估协议设计，不能用 JSON 代替 Tars 二进制。默认生成的 RPC 文件需要额外运行时，当前示例只验证模型和编解码。详见[生成模式](../tarsc/swift.md)。

进阶示例见[Swift 同名模型与二进制互通](modules.md)。
