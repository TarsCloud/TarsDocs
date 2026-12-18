# 用 Codable 检查 JSON 兼容性

将[快速入门](quickstart.md)的 main.swift 换为下面的内容，仍用同一条 swiftc 命令构建。若输出 `1 Tars` 和 `missing name`，表明正常样本和缺字段样本均符合预期。

```swift
import Foundation

let decoder = JSONDecoder()
let data = Data(#"{"no":1,"name":"Tars","extra":true}"#.utf8)
let value = try decoder.decode(User.self, from: data)
let saved = try JSONEncoder().encode(value)
let copy = try decoder.decode(User.self, from: saved)
precondition(copy.no == 1 && copy.name == "Tars")
print(copy.no, copy.name)

do {
    _ = try decoder.decode(User.self, from: Data(#"{"no":1}"#.utf8))
    fatalError("missing name accepted")
} catch DecodingError.keyNotFound(let key, _) {
    print("missing", key.stringValue)
}
```

额外的 extra 键不会保留在重新编码的 User 中。初始化器提供默认值，并不意味着解码器会为缺失的非可选键自动补值。比较 JSON 时检查字段和值，不依赖键顺序。

需要保留未知字段的转发程序应保留原始数据。收到二进制时先确认是否为[字段流](codec.md)或 [TUP 包](tup.md)，不要将任意字节交给 JSONDecoder。
