# C++ 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 TarsCpp 的头文件和库，使用 Visual Studio 时参考 [Windows 构建](../tarscpp/windows.md)。

## 在已有项目中生成代码

```sh
tarsc --cpp_out=gen/cpp Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/cpp/Hello.h
```

生成的 `gen/cpp/Hello.h` 同时包含 `TestApp::User`、客户端句柄 `HelloPrx` 和服务基类 `Hello`。将 `gen/cpp` 加入头文件搜索路径。

## 实现服务

```cpp
#include "Hello.h"

class HelloImp : public TestApp::Hello {
public:
    void initialize() override {}
    void destroy() override {}
    std::string hello(tars::Int32 no, const std::string& name,
                      tars::TarsCurrentPtr current) override {
        return "Hello, " + name;
    }
};
```

在应用的 `initialize()` 中调用 `addServant<HelloImp>("TestApp.HelloServer.HelloObj");`。对象名需与适配器配置一致。启动流程见 [TarsCpp Hello World](../../hello-world/tarscpp.md)。

## 调用服务

在已包含 `Hello.h` 且已创建 `tars::Communicator comm` 的客户端函数内执行：

```cpp
TestApp::User user;
user.no = 1;
user.name = "Tars";
TestApp::HelloPrx proxy;
comm.stringToProxy("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000", proxy);
auto reply = proxy->hello(user.no, user.name);
```

预期 `reply` 为 `Hello, Tars`。独立检查字段时可用 `user.writeToJsonString()` 和另一个 User 的 `readFromJsonString` 做往返验证。二进制流分别用 `writeTo` 和 `readFrom`。

## 接入 CMake

已有链接 TarsCpp 的目标 `client` 时，在定义目标之后加入以下内容。示例要求 CMake 3.18+，文件位于当前源码目录。

```cmake
find_program(TARSC_EXECUTABLE tarsc REQUIRED)
set(gen "${CMAKE_CURRENT_BINARY_DIR}/gen")
set(idl "${CMAKE_CURRENT_SOURCE_DIR}/Hello.tars")
add_custom_command(OUTPUT "${gen}/Hello.h"
    COMMAND "${TARSC_EXECUTABLE}" "--cpp_out=${gen}" "${idl}"
    DEPENDS "${idl}" "${TARSC_EXECUTABLE}" VERBATIM)
target_sources(client PRIVATE "${gen}/Hello.h")
target_include_directories(client PRIVATE "${gen}")
```

有引用时将依赖 IDL 加入 DEPENDS，并为每个被引用文件也生成头文件。`--cpp_opt=header=servant` 给引用的头文件加 `servant/` 前缀，查找 IDL 用 `-I`。SDK 构建参见 [tarsc 与 TarsCpp 配置](../tarscpp/tarsc.md)。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.cpp) | `bash demo/run.sh server` | `bash demo/run.sh cpp` | Hello, Tars 42 |
| 验证[服务端](demo/HelloServer.cpp) | `bash demo/run.sh cpp-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 实现 UserService

[完整服务端](demo/HelloServer.cpp)在 10000 提供 HelloObj，在 10001 提供 UserObj。getUser 通过引用填写 UserInfo，getUsers 逐条追加到输出 vector。最后一个 TarsCurrentPtr 是当前请求的上下文，不占用 IDL 参数编号。两个对象都要用 addServant 注册，配置见 [dual.conf](demo/dual.conf)。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## 精简输出和异步调用

- 只需要结构体时使用 `tarsc --cpp_out=os=true:gen/models Hello.tars`。此时不能再引用 HelloPrx。
- 无需 JSON 辅助方法时设置 `--cpp_opt=unjson=true`。如果项目依赖 writeToJsonString，请保留默认设置。
- [客户端](demo/client.cpp)分别用同步和 Promise 调用一次只读的 hello，并比较两次结果。创建订单等写操作应只选择一种方式，避免重复提交。
- 同步接口使用 `proxy->hello(1, "Tars")`。Promise 方式用 `auto future = proxy->promise_async_hello(1, "Tars");` 发起请求，在需要结果时读取 `future.get()->_ret`，处理等待过程中抛出的异常。
- 回调方式继承 `TestApp::HelloPrxCallback`，覆盖 callback_hello 和 callback_hello_exception，再将回调句柄交给 async_hello。协程调用还需要框架协程调度环境，不能只改函数名。

若链接阶段提示 ignoring file 或 undefined symbols，先检查 SDK 是否与构建目标架构一致。例如在 Apple Silicon 上链接 x86_64 静态库时，请重新构建 arm64 库或选择对应的 TARSCPP_INSTALL。

[完整客户端](demo/client.cpp)在调用前用 `tars_timeout(5000)` 和 `tars_async_timeout(5000)` 分别设置同步和异步超时，单位为毫秒。同步调用或 Promise 的 get 都可能抛出异常。回调模式还需处理生成的异常回调，保持回调对象存活，避免阻塞网络线程。

## 服务端拒绝请求时

[完整客户端](demo/client.cpp)在 main 中统一捕获同步调用和 future.get 抛出的异常，向标准错误写入原因并返回非零退出码。若同步调用失败，后续 Promise 调用不会执行。更多排查步骤见[调用异常](faq.md)。

## 枚举别名怎样转成文本

对于 `enum Phase { OLD = 1, NEW = OLD };`，两个名称都可用于赋值。当前生成器为每个不同的数字生成一个 switch 分支，`etos(NEW)` 返回 `"OLD"`。`stoe("NEW", value)` 仍接受别名，成功时返回 0。若旧头文件报 duplicate case value，使用当前编译器重新生成。跨语言接口优先选择[唯一的枚举编号](idl.md)。

## 接入共享 IDL

分别发布头文件时先检查传递依赖的文件主名。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
