# Tars 二进制协议

<span id="chapter-1"></span>

开发服务时，从[编写 IDL](../dev/tarsc/idl.md)和[生成代码](../dev/tarsc/README.md)开始。实现编解码器、接入自定义传输或分析抓包时，用本页核对字段和 RPC 报文。

<span id="chapter-2"></span>

## 先分清手里的数据

以 [Hello.tars](../dev/tarsc/Hello.tars) 为例，`User` 有编号和姓名两个字段，`hello` 方法也接收编号和姓名。即使值相同，下面三种数据的字节也不同。

| 数据 | 从哪里开始读 | 例子 |
| --- | --- | --- |
| 结构体字段流 | 按结构体声明的 tag 读取 | `User.no` 从 tag 0 开始 |
| Tars v1 方法参数 | 在 `sBuffer` 内按参数位置读取 | `hello` 的 `no` 从 tag 1 开始 |
| 完整 TCP 帧 | 先读 4 字节总长度，再解码包体 | 请求包的 tag 1 是版本号 |

本文以标准 Tars 二进制 RPC（`iVersion = 1`）为例。若版本为 3，先看 [TUP 统一协议](tars-tup.md)，它按名称传递参数，响应包的布局也不同。

## 字段编码

每个字段由字段头和数据组成。首字节的**高 4 位是 tag，低 4 位是类型码**。按无符号字节读取字段头。

| tag | 字段头 | 示例 |
| --- | --- | --- |
| 0～14 | 一个字节，值为 `(tag << 4) + type` | tag 1 的短字符串为 `16` |
| 15～255 | 首字节高 4 位为 `F`，第二字节是完整 tag | tag 15 的短字符串为 `F6 0F`，tag 255 为 `F6 FF` |

示例字节均为十六进制。多字节数值按网络字节序（大端）存放。结构体字段按 tag 递增写入，解码器可利用类型码跳过未知字段。已发布字段的编号和含义要保持稳定，见[协议演进与兼容性](../dev/tarsc/evolution.md)。

### 类型码与数据布局

类型码表示本次写入的格式。同一个 IDL 整数类型可以随数值大小采用不同宽度。

| 类型码（十进制） | 格式 | 字段头之后的内容 |
| --- | --- | --- |
| 0、1、2、3 | Byte、Short、Int、Long | 分别为 1、2、4、8 字节有符号整数 |
| 4、5 | Float、Double | 分别为 4、8 字节浮点数 |
| 6 | String1 | 1 字节无符号长度，随后是字符串字节 |
| 7 | String4 | 4 字节长度，随后是字符串字节 |
| 8 | Map | 键值对数，再依次写每对的键（tag 0）和值（tag 1） |
| 9 | List | 元素数，每个元素都是 tag 0 的字段 |
| 10、11 | StructBegin、StructEnd | 嵌套结构的开始与结束。结束标记为 `0B` |
| 12 | ZeroTag | 不带数据，表示数值 0 |
| 13 | SimpleList | 元素类型头 `00`（tag 0 的 Byte）、字节数、原始字节 |

- **整数**可缩短到能表示该值的有符号宽度。tag 0 的整数 0、1、128 分别可写成 `0C`、`00 01`、`01 00 80`。布尔值按 0 或 1 传递。
- **字符串**的长度只计算内容字节，不含字段头、长度本身或额外的结束符。以 TarsCpp 为例，255 字节以内用 String1，超过后用 String4。两端需约定字符编码。
- **容器**的数量是一个带字段头的 tag 0 整数。SimpleList 的原始字节没有逐项字段头。例如 tag 0 的字节序列 `AA BB` 可写成 `0D 00 00 02 AA BB`。
- **结构体**作为字段写入时有起止标记。直接调用生成类的 `writeTo` 写出顶层字段流时，外层没有这两个标记。缺失的可选字段按[默认值规则](../dev/tarsc/types.md#常量与默认值)处理。

## 编解码示例

`User{no=1, name="Tars"}` 的顶层字段流共 8 字节。

```text
00 01  16 04 54 61 72 73
│  │   │  │  └─ "Tars" 的 4 个字节
│  │   │  └──── 字节数
│  │   └─────── tag 1，String1
│  └─────────── 数值 1
└────────────── tag 0，Byte
```

将这个 User 作为 tag 2 的嵌套结构写入时，前面加 `2A`，末尾加 `0B`。可用 [Python 写入、Node.js 读取](../dev/tarsc/debug.md)复现顶层字段流。

调用 `hello(1, "Tars")` 时，输入参数独立编号。请求的 `sBuffer` 为 `10 01 26 04 54 61 72 73`。如果方法返回 `"Hello, Tars"`，响应的 `sBuffer` 以 `06 0B` 开始，表示 tag 0 的字符串，长度为 11。

**参数编号**从 1 开始，输入和 `out` 共用声明顺序，tag 0 留给方法返回值。例如 `int getUser(long id, out UserInfo user)` 的响应里，业务返回值用 tag 0，`user` 用 tag 2。详见[接口与参数](../dev/tarsc/routing.md)。

## TCP 分帧

```text
[4 字节总长度 N][RequestPacket 或 ResponsePacket 的字段流，共 N − 4 字节]
```

1. 缓冲区不足 4 字节时继续接收。按大端读取总长度 N，长度包含这 4 字节。
2. 拒绝小于 4 或超过接收端上限的长度。缓冲区不足 N 字节时保留已有数据，等待余下部分。
3. 取前 N 字节作为一帧，多余字节留给下一帧。解码标准包体时跳过长度头，读到 `sBuffer` 后再按方法签名解码。

长度字段只用于分帧。解码字符串和容器前还要检查长度、元素数量和剩余字节。使用已经封装完整帧的 SDK 接口时避免重复添加长度头。

## 请求包

`RequestPacket` 的 10 个字段均为 `require`。即使值为 0、空字符串或空容器，也要按定义编码。字段定义见 [RequestF.tars](https://github.com/TarsCloud/TarsProtocol/blob/a35c297d7fc2ece47428d661a2834a5a3521e5a0/tup/RequestF.tars)。

| tag | 字段 | 类型 | 用途 |
| --- | --- | --- | --- |
| 1 | iVersion | short | 协议版本，Tars v1 为 1 |
| 2 | cPacketType | byte | 普通调用为 0，单向调用为 1 |
| 3 | iMessageType | int | 消息标志位 |
| 4 | iRequestId | int | 关联请求与响应 |
| 5 | sServantName | string | 对象名，如 `TestApp.HelloServer.HelloObj` |
| 6 | sFuncName | string | 方法名，如 `hello` |
| 7 | sBuffer | `vector<byte>` | 方法参数的编码结果 |
| 8 | iTimeout | int | 超时时间，单位为毫秒 |
| 9 | context | `map<string, string>` | 业务上下文 |
| 10 | status | `map<string, string>` | 框架状态信息 |

## 响应包

标准 v1 调用使用 `ResponsePacket`。注意请求编号在请求中是 tag 4，在响应中是 tag 3。单向调用不等待响应。

| tag | 字段 | 类型 | 约束 | 用途 |
| --- | --- | --- | --- | --- |
| 1 | iVersion | short | 必填 | 协议版本 |
| 2 | cPacketType | byte | 必填 | 包类型 |
| 3 | iRequestId | int | 必填 | 与请求编号匹配 |
| 4 | iMessageType | int | 必填 | 消息标志位 |
| 5 | iRet | int | 必填 | 框架返回码 |
| 6 | sBuffer | `vector<byte>` | 必填 | 方法返回值与输出参数 |
| 7 | status | `map<string, string>` | 必填 | 框架状态信息 |
| 8 | sResultDesc | string | 可选 | 结果描述 |
| 9 | context | `map<string, string>` | 可选 | 响应上下文 |

## 消息类型与返回码

`cPacketType` 决定是否等待响应。`iMessageType` 是可组合的位标志，普通消息为 0。下列取值来自 [BaseF.tars](https://github.com/TarsCloud/TarsProtocol/blob/a35c297d7fc2ece47428d661a2834a5a3521e5a0/servant/BaseF.tars)，具体功能依赖运行库和配置。

| 位值 | 含义 | 位值 | 含义 |
| --- | --- | --- | --- |
| `0x01` | 哈希路由 | `0x02` | 灰度 |
| `0x04` | 染色 | `0x08` | 统计采样 |
| `0x10` | 异步消息 | `0x80` | 按 Set 名称选路 |
| `0x100` | 调用链跟踪 | | |

**先检查通信错误和框架返回码，再解码业务结果。** 例如 `iRet = -2` 表示服务端编码失败，而 `iRet = 0` 且方法返回 −2 可能表示查无订单。下表同时列出框架在客户端本地报告的错误，连接失败或超时时可能没有响应帧。

| 代码 | 含义 |
| --- | --- |
| 0 | 框架处理成功 |
| −1、−2 | 服务端解码、编码失败 |
| −3、−4 | 方法、服务对象不存在 |
| −5、−6 | 灰度重置、服务端排队超时 |
| −7、−8 | 调用超时、代理连接失败 |
| −9、−10 | 服务端过载、无可用节点 |
| −11、−12、−13 | Set 调用非法、客户端解码失败、发送请求失败 |
| −99 | 服务端未知错误 |

## 附录：从旧 IDL 核对报文

旧接口迁移时，先区分代码生成差异和字节变化。以下示例用于对照历史数据。完整语法见[编写 IDL](../dev/tarsc/idl.md)。

- `0 require vector<byte> payload;` 传递变长字节。固定 16 字节的业务约束需单独校验。
- `0 require byte payload[16];` 在当前 tarsc 的 C++ 目标中生成容器，没有独立的 `payloadLen`。
- `0 require byte *payload;` 在该目标下会报 `expected field name`。迁移时保留字段编号，按[旧版 IDL 迁移检查](../dev/tarsc/idl.md#旧版-idl-迁移前检查)复测历史报文。

下面四段声明放在同一个 `module` 中。枚举在线上使用数值，`E2` 在这里是 1。常量声明本身不产生字段。

```
enum TE { E1, E2, E3 };
```

```
const int a = 0;
```

`key` 影响对象比较，不会在字段流里添加排序键。若旧报文只有 `06 01 41`，`s` 为 `"A"`，缺失的 `i` 使用默认值 23。

```
struct Test { 0 require string s; 1 optional int i = 23; };
key[Test, s, i];
```

`get` 返回 0 且输出空列表时，方法结果可编码为 `0C 19 0C`，依次为返回值 0、tag 1 的 List 和元素数 0。

```
interface Demo { int get(out vector<map<int, string>> v); };
```

独立模块中的 `get` 多了一个输入参数，输出 `v` 因而使用 tag 2。若返回 0 且 `v.s` 为 `"A"`，结果为 `0C 2A 06 01 41 0B`。结构体内部的 tag 0 和外层返回值的 tag 0 分属不同层级。

```
module MemCache {
    struct Key { 0 require string s; };
    struct Value { 0 require string s; };
    interface MemCacheI { int get(Key k, out Value v); };
};
```
