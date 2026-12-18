# 字段和类型映射

[Hello.tars](../tarsc/Hello.tars) 定义了两个必填字段。模型模式下读取同一条记录时可以按下表对照。

| IDL | Swift User | Objective-C TestAppUser | JSON 示例值 |
| --- | --- | --- | --- |
| `0 require int no` | `Int32` | `int32_t` | `1` |
| `1 require string name` | `String` | `NSString *` | `"Tars"` |

Swift 的 [UserService.tars](../tarsc/UserService.tars) 可用 `tarsc --swift_out=models_only:gen UserService.tars` 生成。查看 `gen/Demo/DemoTypes.swift` 中的 UserInfo。

| IDL 字段 | Swift Codable 属性 | 解码注意事项 |
| --- | --- | --- |
| long id | Int64 | 避免通过浮点数中转 |
| string name | String | 缺少必填键会失败 |
| optional UserStatus status | UserStatus? | 缺失时为 nil，未知枚举值会失败 |
| optional vector<string> tags | [String]? | 缺失和空数组含义不同 |
| optional map<string, string> attrs | [String: String]? | 按键取值，不依赖遍历顺序 |

以上容器和枚举是 Codable 模型的能力。不能据此推断 [TarsKit 字段流](codec.md)也可处理整个 UserInfo。更改 Swift 属性或 JSON 键时也要单独核对原始 IDL 的 tag 和字段类型。
