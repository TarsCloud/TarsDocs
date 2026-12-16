# Python 服务配置、日志与上报

[HelloServer 示例](../../demo/tarspython/README.md) 有两份配置。启动参数 `--config` 读取框架配置，业务参数另存于 `HelloServer.conf`。排查配置问题时先分清哪个文件由谁加载。

## 框架配置

| 参数 | 本地验证 | 接入平台 |
| --- | --- | --- |
| `app`、`server` | `Test`、`HelloServer` | 与平台部署名称一致 |
| 适配器 `servant` | `Test.HelloServer.HelloObj` | 与代码注册的对象名一致 |
| `endpoint`、`local` | 业务 11111、管理 16009 | 使用节点分配的地址和端口 |
| `basepath`、`logpath` | 当前目录，可写 | 确认进程有访问权限 |
| `node`、`locator` | 直连演示中移除 | 分别指向节点和注册中心 |
| `stat`、`property` | 直连演示中移除 | 核对统计与属性服务地址 |

直连客户端在对象名后拼接 `@tcp ...`。使用名字服务时，先确认通信器已加载有效的 `locator`，再用逻辑对象名调用。仅修改服务端配置不会改变独立客户端的配置。

## 业务配置

在 `MyApp.initialize` 中使用以下片段。平台环境需要先发布对应配置文件，本地运行则将它放在 `basepath` 下。

```python
from tars.kernel import TC_Config, ServerConfig
from tars.util.logger import Logger

self.addConfig("HelloServer.conf")
conf = TC_Config()
conf.parseFile(ServerConfig.BasePath + "HelloServer.conf")
timeout = conf.get("/main/basic<timeout>", "3000")
Logger.roll("timeout", timeout)
Logger.day("logic", "server ready")
```

将示例文件中的 `timeout` 改为 4500 并重启，检查滚动日志是否读到新值。这里读取的是业务字段，需要代码显式使用才会改变实际行为。避免将整个配置或数据库连接信息打印到日志。

`HelloServer.py` 中还展示了 `getDomainMap`、`getDomainKey` 和 `getDomainLine`。`Helper.REPORT_COUNT` 等示例默认被注释，接入上报服务后再启用，并在平台检查相应指标。
