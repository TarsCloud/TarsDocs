# Python IDL 与代码生成

在包含 `Hello.tars` 的目录中操作。接口 `int test(TestReq req, out TestRsp rsp)` 的输入为请求对象，Python 代理将返回值和输出参数组合成 `ret, rsp`。服务端给 `rsp.c` 赋值并返回整数状态码。

| IDL | Python 用法 |
| --- | --- |
| `int`、`long` | `int`，写入时遵守 IDL 的整数范围 |
| `string` | `str` |
| `vector<int>` | 在生成的容器上调用 `append` 或 `extend` |
| `map<string,string>` | 在生成的容器上按字符串键赋值 |
| `TestReq` | `TestReq()`，通过 `req.a` 等属性访问 |

旧生成器使用带有类型信息的容器。请用 `rsp.ids.extend([1, 2])` 和 `rsp.data["key"] = "value"` 填入数据。用普通列表直接替换容器可能导致编码时找不到 `vtype`。

## 生成与检查

安装 wheel 后可运行 `tars2py --dir=Test Hello.tars`。新版启动器也支持 `tars2python`。要试用[统一编译器](../tarsc.md)，先将 `TARSC_EXECUTABLE` 设为已校验的宿主机可执行文件绝对路径。下列两种写法任选一种。

```sh
"$TARSC_EXECUTABLE" --python_out=. Hello.tars
# 或使用 wheel 中的兼容入口
tars2py --dir=Test Hello.tars
```

原生模式根据 `module Test` 创建子目录，兼容模式直接使用 `--dir`。同包依赖使用相对导入，已有的 `__init__.py` 会保留。业务代码放在生成目录之外。

```sh
python -m py_compile Test/Hello.py
python -c 'from Test.Hello import HelloProxy, Hello, TestReq; print(TestReq())'
```

第一条只查语法，第二条还需要运行时。更改字段时保留已发布的字段编号，同步生成两端代码并重跑[调用示例](../../hello-world/tarspython.md)。

## 切换编译器

`TARSC_BIN` 也可指定编译器。两个变量同时存在时必须指向同一个文件。执行 `unset TARSC_EXECUTABLE TARSC_BIN` 后启动器从 PATH 或共享缓存查找已安装的工具。带有 `tarsc.lock` 的 wheel 会按宿主机平台校验工具摘要，手工指定的工具也必须匹配锁定版本。若确实需要旧生成器，请在独立环境中安装携带该生成器的历史 wheel。
