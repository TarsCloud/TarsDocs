# 与 Go、Java 和 C++ 服务联调

先按[运行环境](../tarsc/demo/README.md)准备本地 SDK、tarsc 和两个 Android JAR。在两个终端分别进入 `docs/dev/tarsc`。一次只启动一组服务，避免占用相同端口。

```sh
# 终端一
bash demo/run.sh server
```

```sh
# 终端二
bash demo/run.sh android
```

[Go 服务](../tarsc/demo/server.go)与 [JVM 客户端](../tarsc/demo/AndroidClient.java)共用两份 IDL。客户端最终打印 `Hello, Tars 42`，两次调用都通过才有这一行。

| 对象名 | 端口 | 断言 |
| --- | --- | --- |
| TestApp.HelloServer.HelloObj | 10000 | hello 返回 Hello, Tars |
| TestApp.HelloServer.UserObj | 10001 | getUser 返回 0，输出对象 id 为 42，name 为 Tars |

切换语言时停止 Go 服务，准备相应 SDK，再把终端一的目标换成 `java-server` 或 `cpp-server`。先核对[服务端示例](../tarsc/demo/README.md)支持的方法和返回值，再复用客户端。只启动 Hello 的服务只能用[单接口应用](app.md)验证。

JVM 通过后，将应用的宿主机地址改为模拟器的 `10.0.2.2`。使用 adb reverse 时两个端口要分别转发。若只有第二个调用失败，单独排查 UserObj 的端口、对象名、输出字段和业务码。

## C++ 服务器链接失败

若 macOS 链接器提示 `found architecture 'x86_64', required architecture 'arm64'`，先在宿主机用 `uname -m` 查看架构，再用 `lipo -archs "$TARS_ROOT/cpp/build/lib/libtarsservant.a"` 检查实际使用的静态库。已有同架构 SDK 时，设置 `TARSCPP_INSTALL` 指向同时含 include 和 lib 的安装目录。源码构建可按 [CMake 步骤](../tarscpp/tarsc.md)重新生成匹配的库。服务启动成功后再运行客户端。
