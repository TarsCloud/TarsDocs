# 实现 Python 服务端

以 [HelloServer.py](https://github.com/TarsCloud/TarsPython/blob/main/example/HelloServer/HelloServer.py) 为例，框架启动和业务处理分属两个类。`MyApp` 管理服务进程，`HelloImp` 继承生成的 `Hello` 并处理请求。

## 注册服务

下面是只保留加法接口的最小实现。可在 [Hello World](../../hello-world/tarspython.md) 的临时目录保存为 `minimal.py`，先停掉原服务，再运行 `python minimal.py --config=local.conf`。

```python
import sys
from tars.kernel import Application, ServerConfig
from Test.Hello import Hello

class HelloImp(Hello):
    def initialize(self):
        print("Hello ready")

    def destroy(self):
        print("Hello stopped")

    def test(self, req, rsp, current):
        rsp.c = req.a + req.b
        return 0

handler = HelloImp()

class MyApp(Application):
    def initialize(self):
        obj = f"{ServerConfig.Application}.{ServerConfig.ServerName}.HelloObj"
        self.addServant(handler, obj)

    def destroyApp(self):
        pass

if __name__ == "__main__":
    app = MyApp()
    app.main(sys.argv)
    app.waitForShutdown()
```

`addServant` 的对象名必须和[适配器配置](config.md)中的 `servant` 完全一致。用 `python HelloClient.py` 验证两种客户端调用。客户端使用回调时，服务端仍可同步应答。

## 何时使用延迟应答

需要把工作交给线程池时，可参考脚手架的 `main.py`。先调用 `current.setResponse(False)` 关闭框架自动应答，保留请求上下文，工作完成后调用 `Hello.async_response_test(current, 0, rsp)`。任务提交失败和执行异常也要有明确的失败应答，避免客户端一直等到超时。每个请求只应答一次。

仓库示例 `HelloImp.test` 在同步分支已经 `return 0`，其后的异步片段不会执行。切换模式时要替换整个处理逻辑。多个请求可能同时进入同一实例，应保护共享数据，关闭时在 `destroy` 或 `destroyApp` 中释放自建资源。
