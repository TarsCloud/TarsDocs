# C# 排错

| 现象 | 排查步骤 |
| --- | --- |
| 提示重复入口或顶级语句冲突 | 覆盖模板 Program.cs，检查是否把另一份 Check.cs 也放进项目 |
| `TestApp.User` 重复定义 | 清点默认编译目录，隔离[兼容与原生输出](migration.md) |
| TarsInputStream 类型不匹配 | 对照命名空间，Demo、TestApp、Tup.Tars 的流不能直接互换 |
| 找不到 Tup.Tars | 确认选择的生成模式。旧模型需引入[旧版运行库](tup.md) |
| `CS8602`、`CS8603` 等警告 | 记录 SDK 和生成器版本，在单独的生成类库检查可空诊断。启用警告即错误的项目需先处理这些诊断 |
| `InvalidOperationException` 提示未绑定 | 按[本地分发示例](projects.md)分别设置同步和异步委托，没有默认网络连接 |
| `getUserAsync` 没有输出对象 | 当前生成的异步签名只返回 Task<int>，需要 out 时使用同步方法 |
| 字节无法解析 | 先跑[固定字段样本](compatibility.md)，再确认真实输入是否包含长度和包头 |

控制台工程运行成功不能证明 Unity、IL2CPP 或其他裁剪环境可用。接入前在目标运行时另测集合、反射和异步行为。
