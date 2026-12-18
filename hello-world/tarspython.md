# Python Hello World

在本机启动一个加法服务，通过三次同步请求和一次异步请求验证通信。先[安装 TarsPython](../dev/tarspython/install.md)，确认 `11111`（业务）和 `16009`（管理）端口可用。无需启动注册中心。

## 终端一：运行仓库示例

在 TarsPython 根目录操作。使用临时副本，避免生成文件、日志和定时任务写入源码目录。当前示例已包含 `Test/Hello.py`，可直接跳到下方的“启动服务”。

```sh
. .venv/bin/activate
work=$(mktemp -d)
cp -R example/HelloServer "$work/"
cd "$work/HelloServer"
pwd
```

### 可选：重新生成接口

在上面的目录中使用 wheel 附带的启动器。先按[Python 代码生成](../dev/tarspython/tarsc.md)准备与 wheel 锁一致的编译器。若要指定外部统一编译器，先执行 `export TARSC_EXECUTABLE=/absolute/path/to/tarsc`，将路径换为已校验的宿主机程序。

```sh
tars2py --dir=Test Hello.tars
python -c 'from Test.Hello import HelloProxy; print(HelloProxy)'
```

只生成代码也可以直接使用 `"$TARSC_EXECUTABLE" --python_out=. Hello.tars`，无需 Go 或 C++ 工具链。原生命令按模块创建 `Test/Hello.py`，兼容命令 `tars2py` 和 `tars2python` 直接写入指定目录。关于同包导入、`TARSC_BIN` 和回退方式，见[代码生成](../dev/tarspython/tarsc.md)。

### 启动服务

从模板去掉平台节点、注册中心和上报地址，业务端口只监听本机。保留当前目录下的 `HelloServer.conf`。

```sh
sed -e '/^[[:space:]]*node=/d' -e '/^[[:space:]]*locator=/d' \
    -e '/^[[:space:]]*stat=/d' -e '/^[[:space:]]*property=/d' \
    -e 's/0\.0\.0\.0/127.0.0.1/g' Test.HelloServer.config.conf >local.conf
python HelloServer.py --config=local.conf
```

看到 `server init end..` 后保持进程运行。

## 终端二：调用服务

从同一个 TarsPython 根目录激活环境，替换为终端一中 `pwd` 输出的绝对路径。

```sh
. .venv/bin/activate
cd /path/to/temporary/HelloServer
python HelloClient.py
```

三次同步调用应返回 `ret: 0`，响应字段 `c` 为 7（3 + 4）。随后应看到 `callback_test: 0`，`c` 为 300（100 + 200）。若只有前者，检查[回调生命周期](../dev/tarspython/client.md)。用 Ctrl+C 停止服务。

下一步：[创建自己的工程](../dev/tarspython/tarspython.md)。
