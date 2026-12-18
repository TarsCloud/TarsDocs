# 从 tars2cs 迁移

先判断线上使用的是 `Tup.Tars.TarsStruct` 还是原生生成的模型。将同一份 [Hello.tars](../tarsc/Hello.tars) 输出到两个互相隔离的目录。

```sh
tarsc --compat=tars2cs --dir=legacy Hello.tars
tarsc --csharp_out=native Hello.tars
```

| 检查点 | legacy | native |
| --- | --- | --- |
| 类型文件 | Com/QQ/TestApp/User.cs | TestApp/Hello.cs |
| 类型名 | TestApp.User | TestApp.User |
| 属性 | no、name | No、Name |
| 输入输出流 | Tup.Tars | TestApp |
| 命名参数包 | 沿用旧 UniPacket | 需另行处理封包 |

两者目录不同却有相同完整类型名。不要把两组输出放在同一个 SDK 项目的默认编译范围内。需要同时对照时用独立控制台程序读写同一组脱敏样本。

1. 保存当前生成命令、运行库版本、IDL 和可复现的历史请求及响应。
2. 若只替换生成工具，先用兼容模式，保留旧运行库和[包格式](tup.md)。兼容选项 `--with-servant` 不会提供网络 RPC。
3. 若改为原生模型，逐字段迁移属性访问，在旧包中定位结构体的边界，再做[交叉读写](compatibility.md)。
4. 比较空集合、非 ASCII 字符、可选字段和业务返回值。差异未解决时保留成套旧代码及依赖，不要仅替换流类型。
