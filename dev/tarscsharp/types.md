# 类型、属性与默认值

以下类型来自 [UserService.tars](../tarsc/UserService.tars) 生成的 `Demo.UserInfo`。原生生成器会把属性首字母大写，编码仍由字段 tag 决定。

| IDL | C# 属性类型 | 新建对象的初值 |
| --- | --- | --- |
| `0 require long id` | `long Id` | 0 |
| `1 require string name` | `string Name` | 空字符串 |
| `2 optional UserStatus status` | `UserStatus Status` | UserStatus.NORMAL |
| `3 optional vector<string> tags` | `List<string> Tags` | 空列表 |
| `4 optional map<string, string> attrs` | `Dictionary<string, string> Attrs` | 空字典 |

[Hello.tars](../tarsc/Hello.tars) 的 `int no` 生成 `int No`。将 UserInfo.Id 转给 User.No 前先检查 32 位范围，例如 `checked((int)info.Id)`。两者的 tag 相同不能保证业务意义一致。

optional 表示协议上允许缺失，当前示例属性并非 Nullable。缺失的 status 按 NORMAL 读取，无法仅凭结果判断发送端有没有显式写入 NORMAL。当前生成的 WriteTo 也会写入列表和字典，避免将它们设为 null。用[容器示例](examples.md)分别验证空集合与非空集合。
