# TarsPython 示例索引

从 [TarsPython 示例目录](https://github.com/TarsCloud/TarsPython/tree/main/example/HelloServer) 开始。先按 [Hello World](../../hello-world/tarspython.md) 验证结果，再按请求路径阅读源码。

| 阅读顺序 | 文件 | 观察点 |
| --- | --- | --- |
| 1 | `Hello.tars` | 找到 `test` 的请求、响应和字段编号 |
| 2 | `Test/Hello.py` | 对照 `HelloProxy.test`、`async_test` 和 `Hello` 的参数 |
| 3 | `HelloClient.py` | 比较 `test_rpc` 与 `test_rpc_async` 的返回方式 |
| 4 | `HelloServer.py` | 从 `MyApp.initialize` 定位到 `HelloImp.test` |
| 5 | `Test.HelloServer.config.conf`、`HelloServer.conf` | 区分服务监听端口和业务参数 |
| 6 | `CountStat.py` | 结合 `testCost` 和 `fetchCost` 阅读耗时统计逻辑 |

练习时将客户端的同步请求改成 `a=8`、`b=9`，保留异步请求。预期前三次结果变为 17，回调仍为 300。若要从空工程开发，参见[创建服务](../../dev/tarspython/tarspython.md)。
