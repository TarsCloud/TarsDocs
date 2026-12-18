# 附录：自定义传输的边界

当前 C# 生成器不提供网络 RPC 运行库。以下说明面向已有传输层的开发者，仅描述接入时需要实现的接口。验证字段读写请直接运行[编解码示例](codec.md)。

[Check.cs](../tarsc/demo/Check.cs) 中的 Service 继承 HelloServant。代理把方法名和参数字节交给调用函数，服务端 Dispatch 按方法名解码、执行业务并编码返回值。两条调用路径需要分别绑定。

| 注册入口 | 委托 | 本地实现 |
| --- | --- | --- |
| SetInvokeFunc | Func<string, byte[], byte[]> | service.Dispatch |
| SetInvokeAsyncFunc | Func<string, byte[], Task<byte[]>> | Task.FromResult 包装 Dispatch 的结果 |

未绑定对应函数会抛 InvalidOperationException。Task.FromResult 会先执行本地调用，网络层应提供实际的异步 I/O。在 UI 线程用 await，并在等待处处理超时和断连。

接入 Tars v1 服务时，适配器将参数字节写入[请求包](../../base/tars-protocol.md#请求包)的 `sBuffer`，填入对象名、方法、请求编号和超时等字段，再按 [TCP 分帧规则](../../base/tars-protocol.md#tcp-分帧)发送。收到[响应包](../../base/tars-protocol.md#响应包)后，匹配请求编号并检查 `iRet`，成功后将 `sBuffer` 交还代理。非幂等方法超时后核对执行状态，避免重复提交。

需要 getUser 的 out 用户对象时使用同步方法，检查业务返回码后再取值。异步 getUserAsync 只返回 Task<int>。参见[完整签名](../tarsc/others.md)。

进阶示例见[.NET 独立类库、out 参数与批量调用](projects.md)。
