# 创建第一个 Python 服务

准备好[开发环境](install.md)，先停掉其他 HelloServer 实例。脚手架会写入同名文件，使用空目录创建工程。

```sh
mkdir -p workspace
cd workspace
test ! -e HelloServer && create_tars_svr.py --app Test --server HelloServer --servant Hello
```

确认创建成功后进入 `HelloServer`。`Test` 是应用名，`HelloServer` 是服务进程名，`Hello` 是接口名，最终对象名为 `Test.HelloServer.HelloObj`。

| 文件 | 用途 |
| --- | --- |
| `Hello.tars` | 定义 TestReq、TestRsp 和 test 接口 |
| `Test/Hello.py` | 编译器生成的代理、回调和服务基类 |
| `main.py` | 脚手架生成的启动入口及 HelloImp 实现 |
| `HelloClient.py` | 同步和异步测试 |
| `Test.HelloServer.config.conf` | 框架参数和适配器 |
| `HelloServer.conf` | 业务参数 |

## 实现同步加法

脚手架模板展示了延迟应答。先将 `main.py` 中 `HelloImp.test` 的整个方法替换为以下同步实现，保留类内缩进。不要同时执行模板中的 `current.setResponse(False)`。

```python
    def test(self, req, rsp, current):
        rsp.c = req.a + req.b
        return 0
```

```sh
cd HelloServer
sed -e '/^[[:space:]]*node=/d' -e '/^[[:space:]]*locator=/d' \
    -e '/^[[:space:]]*stat=/d' -e '/^[[:space:]]*property=/d' \
    -e 's/0\.0\.0\.0/127.0.0.1/g' Test.HelloServer.config.conf >local.conf
python main.py --config=local.conf
```

在另一终端激活同一环境，进入同一工程目录运行 `python HelloClient.py`。模板默认只调用 `test_rpc_async()`，应看到回调结果 300。取消文件末尾 `#test_rpc();` 的注释再运行，即可同时看到同步结果 7 和回调结果 300。将加法改为乘法并重启服务，结果应变为 12 和 20000。仅修改业务逻辑无需重新生成代码。

仓库自带的 [Hello World](../../hello-world/tarspython.md) 使用 `HelloServer.py` 启动。修改接口定义时请继续阅读[代码生成](tarsc.md)。
