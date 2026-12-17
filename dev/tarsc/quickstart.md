# 五分钟上手

目标是生成 `gen/cpp/Hello.h` 并找到客户端代理。只需要[安装 tarsc](install.md)，无需下载总仓库、安装 C++ SDK 或启动服务。

## 保存 Hello.tars

在空目录新建 [Hello.tars](Hello.tars)，注意文件名首字母大写。复制以下内容并保存。

```cpp
module TestApp
{
    struct User
    {
        0 require int no;
        1 require string name;
    };

    interface Hello
    {
        string hello(int no, string name);
    };
};
```

`User` 用来练习数据读写。`Hello.hello` 接收编号和姓名，返回字符串。两个参数分别传入。

## 先生成一种语言

在 `Hello.tars` 所在目录执行。`cpp` 是目标语言，冒号后的 `gen/cpp` 是输出目录。

```sh
tarsc -o cpp:gen/cpp Hello.tars
```

打开 `gen/cpp/Hello.h`，搜索 `TestApp`、`User` 和 `HelloPrx`。能看到类型与代理声明就说明生成成功。

**到这里就完成了第一次生成。** 要在自己的项目里使用，直接选[对应语言](README.md)。要自己定义数据和方法，继续读[编写 IDL](idl.md)。下面三项练习可任选一项。多语言生成只需编译器，读写数据需要 Python 运行库，RPC 联调需要 Go 和示例工程。

## 一次生成三种语言

```sh
tarsc -o cpp:gen/cpp -o java:gen/java -o rust:gen/rust --manifest_out=gen/files.json Hello.tars
```

在 `gen/files.json` 的 `files` 数组中可看到 8 个文件。

```text
gen/
├── cpp/Hello.h
├── java/testapp/
│   ├── User.java
│   ├── HelloPrx.java
│   ├── HelloPrxCallback.java
│   ├── HelloPrxProxy.java
│   ├── HelloServant.java
│   └── HelloServantDispatcher.java
├── rust/Hello.rs
└── files.json
```

## 用生成的类型读写数据

已安装 TarsPython 的开发者可以直接运行下面的示例，无需启动服务。Go 项目也可以直接运行[本地编解码示例](go.md)。其他语言请从[语言列表](README.md)选择对应页面。

```sh
tarsc --python_out=gen/python Hello.tars
```

保存为 `check.py`，与 `Hello.tars` 同级。

```python
import sys
sys.path.insert(0, "gen/python")
from TestApp.Hello import User

user = User()
user.no, user.name = 1, "Tars"
copy = User()
copy.fromBuffer(user.toBuffer())
if (copy.no, copy.name) != (1, "Tars"):
    raise RuntimeError("Unexpected Tars data")
print(copy.no, copy.name)
```

运行 `python3 check.py`，预期输出 `1 Tars`。如果提示缺少 `tars`，请先配置 [Python 运行时](python.md)。

## 接入 RPC

在服务端实现 `hello` 并注册对象，启动服务后再从客户端调用。下文统一使用对象 `TestApp.HelloServer.HelloObj` 和直连地址 `tcp -h 127.0.0.1 -p 10000`，请换成实际配置。示例实现返回 `Hello, Tars`。仅生成文件不会启动服务。

### 在两个终端中完成第一次调用

没有总仓库时可按[独立 Go 工程](getting-started.md)准备文件。已有总仓库及 go 子模块、安装 Go 和 tarsc 后，在总仓库根目录运行下面两步。脚本会根据本手册的 IDL 生成代码并使用本地 TarsGo。

1. 终端一执行 `bash docs/dev/tarsc/demo/run.sh server`，启动[服务实现](demo/server.go)和[本机配置](demo/server.conf)，保持进程运行。
2. 终端二执行 `bash docs/dev/tarsc/demo/run.sh go`，预期看到 `Hello, Tars 42`。

第一段是 hello 的返回值，42 是第二次 RPC 通过 out 参数返回的用户编号。[客户端](demo/client.go)还验证了批量查询和业务错误码。使用 Ctrl+C 停止服务。


下一步可以[切换客户端语言](demo/README.md)或[接入自己的构建流程](build.md)。
