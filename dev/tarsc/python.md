# Python：生成包、读写结构体和调用服务

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.py) | `bash demo/run.sh server` | `bash demo/run.sh python` | Hello, Tars 42 |
| 验证[服务端](demo/hello_server.py) | `bash demo/run.sh python-server` | `bash demo/run.sh go` | Hello, Tars 42 |

客户端同时生成 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。下文单独使用 Hello 展示接入现有项目的关键代码。其他生成选项见[参数表](options.md)。

## 实现 UserService

[完整服务端](demo/hello_server.py)在 10000 提供 HelloObj，在 10001 提供 UserObj。getUser 原地设置传入的 user，getUsers 对生成的容器逐条 append。不要把参数重新绑定到另一个局部对象。最后一个 current 提供请求上下文。注册两个对象时，服务保留两个实现的引用，适配器见 [dual.conf](demo/dual.conf)。

终端二执行 `bash demo/run.sh go`。客户端查询多个编号，检查批量查询的逆序、重复编号和空列表，再提交普通姓名、带中文和特殊字符的姓名及空姓名。updateUser 只校验输入，返回 0 或 -1，不写数据库。成功时打印 `Hello, Tars 42`。同一客户端也可用于[其他语言的实现](demo/README.md)。

## 在已有项目中生成代码

在 [Hello.tars](Hello.tars) 所在目录执行。语法检查只需要 Python 3，导入和调用前先[安装 TarsPython](../tarspython/install.md)。

```sh
tarsc --python_out=gen/python Hello.tars
python3 -m py_compile gen/python/TestApp/Hello.py
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/python/TestApp/Hello.py
gen/python/TestApp/__init__.py
```

生成 `gen/python/TestApp/__init__.py` 和 `Hello.py`。在项目根目录运行下列脚本时，把 `gen/python` 加入模块搜索路径。正式项目可把它加入 PYTHONPATH。已有 __init__.py 会保留，重复生成的 manifest 可能少列这些文件。打包前请看[完整 ZIP 与增量清单的区别](commerce.md)。

## 验证编解码

```python
import sys
sys.path.insert(0, "gen/python")
from TestApp.Hello import User

user = User()
user.no, user.name = 1, "Tars"
other = User()
other.fromBuffer(user.toBuffer())
print(other.no, other.name)
```

预期输出 `1 Tars`。`fromBuffer` 将结果写入现有对象。需要查看 JSON 时调用 `user.toJsonString()`。

## 实现服务

配置好模块搜索路径后，在服务程序中继承生成的 Hello。

```python
from TestApp.Hello import Hello

class HelloImp(Hello):
    def initialize(self):
        pass

    def destroy(self):
        pass

    def hello(self, no, name, current):
        return "Hello, " + name
```

按 [Python 本机服务示例](../../hello-world/tarspython.md) 配置适配器和注册对象。这里的类名、方法参数和对象名应使用本页定义。

## 调用服务

```python
from TestApp.Hello import HelloProxy

proxy = HelloProxy("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000")
print(proxy.hello(1, "Tars"))
```

如果使用旧目录结构，执行 `tarsc --compat=tars2py --dir=gen/python/TestApp Hello.tars`。兼容模式直接写入指定目录，原生模式会追加模块名。找不到 `TestApp` 时检查搜索路径是否指向包的父目录。更多示例见 [Python 代码生成](../tarspython/tarsc.md)。

## 异步回调与容器

同步的 `code, user = users.getUser(42)` 将业务码和 out 对象作为元组返回。服务端则接收 `getUser(self, id, user, current)`，写入 user 的属性并返回状态码。容器字段使用 `user.tags.append("developer")` 和 `user.attrs["lang"] = "python"`，详见[读写示例](types.md)。

异步接口需要让回调对象和进程存活到响应返回。下面接在本页创建 proxy 的代码之后运行。

```python
from threading import Event
from TestApp.Hello import HelloPrxCallback

done = Event()
errors = []
class Reply(HelloPrxCallback):
    def callback_hello(self, value):
        print(value)
        done.set()

    def callback_hello_exception(self, code):
        errors.append(code)
        done.set()

callback = Reply()
proxy.async_hello(callback, 1, "Tars")
if not done.wait(5):
    raise TimeoutError("hello")
if errors:
    raise RuntimeError(f"hello failed: {errors[0]}")
```

## 跨文件导入

原生布局按 `模块名.文件名` 导入。当前源码生成的字段、容器和代理按类型的定义位置引用依赖。业务代码直接从定义文件导入，避免依赖其他文件的通配导入。两个模块都定义 User 时可写 `from Common.Common import User as CommonUser`。使用 layout=flat 时，一起生成到同一个包，从包外用 `from gen.Orders import Pair` 导入，避免直接执行生成文件。不同文件要有不同文件名。单文件内有多个模块且短名重复时请改用原生布局。详见[多包导入与同名类型示例](multi-file.md)。
