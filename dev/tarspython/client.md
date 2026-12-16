# Python 客户端调用

启动 [Hello World](../../hello-world/tarspython.md) 后，在服务目录新建 `call.py`。客户端和服务端应使用同一份 IDL 生成的代码。

## 同步调用

```python
from Test.Hello import HelloProxy, HelloPrxCallback, TestReq

proxy = HelloProxy("Test.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 11111 -t 60000")
proxy.prx.tars_timeout(10000)
req = TestReq()
req.a, req.b = 3, 4
ret, rsp = proxy.test(req)
if ret != 0:
    raise RuntimeError(f"test returned {ret}")
print(rsp.c)
```

执行 `python call.py` 应输出 `7`。代理调用超时以毫秒设置。业务返回值由接口定义，连接失败等调用异常另行处理。

## 使用回调

将以下内容追加到同一个文件。通过事件等待回调完成，避免主线程退出过早。

```python
from threading import Event

done = Event()

class Callback(HelloPrxCallback):
    def callback_test(self, ret, rsp):
        print("callback", ret, rsp.c)
        done.set()

    def callback_test_exception(self, ret):
        print("callback error", ret)
        done.set()

cb = Callback()
req.a, req.b = 100, 200
proxy.async_test(cb, req)
if not done.wait(12):
    raise TimeoutError("no callback within 12 seconds")
```

再次运行应额外输出 `callback 0 300`。`wait(12)` 的单位是秒，只限制调用线程等待事件的时间。请求发送阶段也可能直接抛出异常。回调应尽快返回，耗时处理可交给业务线程池。
