# 逐字节检查 TarsKit 字段流

先运行 [Swift Package 示例](swift.md)，把输出 `0001160454617273` 拆成两个字段。这里直接调用 User.writeTo，外层没有包头。

| 字节 | 解释 |
| --- | --- |
| `00 01` | tag 0，整数 1 用一个字节保存 |
| `16 04` | tag 1，短字符串，UTF-8 长度为 4 |
| `54 61 72 73` | 字符串 Tars |

在示例的 main.swift 末尾追加以下片段，再运行 `swift run Probe`。固定输入来自同一份 [Android 样本](../tarsandroid/codec.md)，可独立检验读取方向。

```swift
let fixture = Data([0x00, 0x01, 0x16, 0x04, 0x54, 0x61, 0x72, 0x73])
precondition(stream.data == fixture)
var received = User()
try received.readFrom(TarsInputStream(fixture))
precondition(received.no == 1 && received.name == "Tars")
```

当前支持整数、布尔、浮点、UTF-8 字符串和 SIMPLE_LIST 字节向量。按 tag 升序读取，等于缺省值的可选标量可以省略。每条消息使用新流，捕获解码错误后丢弃本次未完成的对象。

普通容器、嵌套结构和枚举超出当前实现范围。测试兼容性时加入空串、中文、可选字段缺失和截断输入。未知字段也需要运行库能跳过其线类型，不能假定任意未来字段都能跳过。
