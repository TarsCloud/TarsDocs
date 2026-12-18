# TUP 统一协议

TUP（Tars Uni-Protocol）用**参数名**组织一次调用的数据。每个值先按 [Tars 二进制规则](tars-protocol.md#字段编码)编码，再放进属性表。接收方按名称取值，并按约定的类型解码。

已有 Tars 客户端代理时，可以直接用 [tarsc 生成代码](../dev/tarsc/README.md)并调用服务。需要对接已有 TUP 客户端、实现协议网关或排查 TUP 报文时，再使用下文的封装方式。

## TUP 与 Tars RPC 的关系

以 [Hello.tars](../dev/tarsc/Hello.tars) 中的 `string hello(int no, string name)` 为例。两种调用都指定对象名和方法名，区别在参数和响应的组织方式。

| 对照项 | Tars 二进制 RPC v1 | TUP v3 |
| --- | --- | --- |
| `iVersion` | 1 | 3 |
| 请求包 | `RequestPacket` | `RequestPacket` |
| `sBuffer` 中的输入 | `no` 用 tag 1，`name` 用 tag 2 | 分别按键 `"no"`、`"name"` 取值 |
| 响应包 | `ResponsePacket` | 仍按 `RequestPacket` 布局解码 |
| 框架结果 | `iRet` 和 `sResultDesc` | TarsCpp 从 `status` 中读取结果码和描述 |
| 方法返回值 | tag 0 | 常用空字符串键 `""`，部分生成器还写入 `"tars_ret"` |
| 输出参数 | 按方法声明中的位置 | 按 `out` 参数名 |

完整字段见[请求包](tars-protocol.md#请求包)和[响应包](tars-protocol.md#响应包)。用 v1 的响应布局读取 TUP v3 时，连请求编号都会读错位置。

## 适用场景

- **协议网关**。例如应用通过 HTTP 发送 TUP 数据，网关按约定拆出完整包或属性表。若下游只接受 v1，网关还需按方法签名重新编码参数和响应。
- **自定义客户端**。客户端已有网络层，服务端也支持同一 TUP 版本，可直接封装请求。连接管理、收发、超时、加密和压缩由传输层或应用承担。
- **只交换属性**。双方只需要按名称交换数据时，可单独编码 `UniAttribute`。它不包含对象名、方法名或 RPC 帧长度。

## 数据封装与解析

### 先确定传递哪一层数据

| TarsCpp 接口 | 编码内容 | 对端如何读取 |
| --- | --- | --- |
| `tup::UniAttribute<>` | 一张属性表 | 直接解码表，按名称和类型取值 |
| `tup::UniPacket<>` | 4 字节总长度和包体，属性表放入 `sBuffer` | 拆出完整帧，连长度头一起传给 `decode` |
| `tup::TarsUniPacket<>` | 同一包格式，另提供超时、上下文和框架结果等访问方法 | 发起 Tars 调用时使用，先查框架结果再取业务数据 |

标准 TCP 流按[总长度分帧](tars-protocol.md#tcp-分帧)。TarsCpp 的 `UniPacket::encode` 已写入长度，发送时不要再加一次。HTTP 网关需明确约定请求体包含哪一层数据。

### v3 属性表怎样编码

`sBuffer` 是一个 tag 0 的 `map<string, vector<byte>>`。每个属性值内部从 tag 0 开始独立编码。以 `hello(1, "Tars")` 为例，下表仅列出每个键对应的值字节。

| 键 | IDL 类型 | 值 | 值的编码 |
| --- | --- | --- | --- |
| `"no"` | int | 1 | `00 01` |
| `"name"` | string | Tars | `06 04 54 61 72 73` |

外层 Map 还要编码条目数、键和字节序列。不同语言可能按不同顺序写入条目，排查时先按键比较值。结构体属性仍按内部字段 tag 编码，读写类型可以从同一份 IDL 生成。

### 如何判断调用成功

1. 收齐一帧，核对版本和 `iRequestId`。同一连接上的并发请求应使用可区分的编号。
2. 在 TarsCpp 中，`getTarsResultCode()` 读取 `status["STATUS_RESULT_CODE"]`，缺少该键时返回 0。非零时用 `getTarsResultDesc()` 读取 `STATUS_RESULT_DESC`，对照[框架返回码](tars-protocol.md#消息类型与返回码)。
3. 框架成功后按方法签名读取返回值和输出参数。例如 `int getUser(long id, out UserInfo user)` 先读取业务码，按业务约定确认成功后再读取 `"user"`。`void` 方法无需读取返回值。

## 版本与兼容性

| 版本 | 属性表结构 | 接入要点 |
| --- | --- | --- |
| 旧版 TUP v2 | 参数名 → 类型描述 → 字节序列 | 旧 SDK 可能使用双层 Map，保留配套编解码器和样本 |
| TUP v3 | 参数名 → 字节序列 | 由调用方提供目标类型，确认服务端支持 v3 分发 |

版本号和调用方式是两个字段。在 TarsCpp 中用 `setTarsVersion(3)` 选择版本，`setTarsPacketType(0)` 表示普通调用。切换 v2 和 v3 涉及属性表布局，不能只改包头版本号。

升级接口时，除了保持结构体字段编号，还要保留已发布的参数名。即便顺序不变，改名也会使旧客户端找不到属性。兼容多个 SDK 时，核对空字符串键与 `"tars_ret"` 的实际写入方式，用历史请求和响应做双向验证。

## C++ 示例：在本机完成一次往返

下面的程序在内存中分别模拟客户端和服务端，检查请求参数、响应编号、框架结果和业务返回值。它只使用基础类型，无需生成代理或启动服务。

将代码保存为 `hello_tup.cpp`。

```cpp
#include <tup/tup.h>
#include <iostream>
#include <string>
#include <vector>

int main() {
    tup::TarsUniPacket<> request;
    request.setTarsVersion(3);
    request.setTarsPacketType(0);
    request.setRequestId(42);
    request.setServantName("TestApp.HelloServer.HelloObj");
    request.setFuncName("hello");
    request.setTarsTimeout(3000);
    request.put<tars::Int32>("no", 1);
    request.put<std::string>("name", "Tars");

    std::vector<char> frame;
    request.encode(frame);

    tup::TarsUniPacket<> incoming;
    incoming.decode(frame.data(), frame.size());
    if (incoming.getTarsVersion() != 3 ||
        incoming.get<tars::Int32>("no") != 1) return 1;
    const auto name = incoming.get<std::string>("name");

    tup::TarsUniPacket<> reply;
    reply.setTarsVersion(incoming.getTarsVersion());
    reply.setRequestId(incoming.getRequestId());
    reply.setServantName(incoming.getServantName());
    reply.setFuncName(incoming.getFuncName());
    reply.put<std::string>("", "Hello, " + name);

    std::vector<char> response;
    reply.encode(response);

    tup::TarsUniPacket<> result;
    result.decode(response.data(), response.size());
    if (result.getTarsVersion() != 3 ||
        result.getRequestId() != request.getRequestId()) return 2;
    if (result.getTarsResultCode() != 0) {
        std::cerr << result.getTarsResultDesc() << '\n';
        return 3;
    }
    const auto text = result.get<std::string>("");
    if (text != "Hello, Tars") return 4;
    std::cout << text << '\n';
}
```

在 macOS 或 Linux 上，将 `TARSCPP_INSTALL` 指向包含 `include/tup/tup.h` 的 TarsCpp 安装目录，执行以下命令。

```sh
c++ -std=c++17 -I"$TARSCPP_INSTALL/include" hello_tup.cpp -o hello_tup
./hello_tup
```

预期输出 `Hello, Tars`。此例验证本地编解码。接入真实服务时，还要确认服务端支持 TUP，按上文处理分帧，并捕获解码异常。要验证普通 RPC，可继续运行[服务端与客户端示例](../dev/tarsc/demo/README.md)。

## 常见问题

| 现象 | 优先检查 |
| --- | --- |
| 解码时包长异常 | 是否把属性表当成完整帧，或重复添加、去掉了长度头 |
| 服务端提示缺少属性 | 参数名的大小写、版本和类型是否一致，是否漏传输入参数 |
| 框架成功但取不到结果 | 方法是否返回 `void`，返回值键和输出参数名是否与服务端一致 |
| 同一结构体两端读到的值不同 | 从属性表取出对应字节，按[跨语言编解码排查](../dev/tarsc/debug.md)核对 tag、默认值和整数范围 |
