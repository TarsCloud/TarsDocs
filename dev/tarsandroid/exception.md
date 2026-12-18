# 区分等待超时、请求失败和业务错误

`async_hello` 返回 Future。提交本身可能失败，异常处理要覆盖提交和等待两步。

| 观察结果 | 含义 | 处理方式 |
| --- | --- | --- |
| `RejectedExecutionException` | 并发达到上限 | 合并刷新或排队，避免立即循环重试 |
| `IllegalStateException: Client closed` | 使用了已经关闭的实例 | 检查连接所有者 |
| `Future.get` 抛 `TimeoutException` | 调用方等待到期 | 不再需要时取消 Future，避免继续占用资源 |
| `ExecutionException` | 异步任务失败 | 查 cause，客户端期限到达可见 SocketTimeoutException，断连可见 IOException |
| `InterruptedException` | 等待线程被中断 | 取消本次等待，恢复线程中断标记并返回 |
| `CancellationException` | 任务已取消 | 页面退出时不再提示请求失败 |
| `getUser` 返回非零 | 示例服务返回业务错误 | 按 IDL 约定处理，不读取 out 值 |

例如客户端配置 5000 毫秒，但页面只愿等待 2 秒，`get(2, TimeUnit.SECONDS)` 可能先超时。两者都设成 5 秒时不应依赖哪一个先发生。记录方法、耗时、业务码和异常类型，避免记录用户报文。

取消和超时都不能证明远端没有执行。对写入操作先查询状态或使用服务端支持的幂等机制，再决定是否补发。
