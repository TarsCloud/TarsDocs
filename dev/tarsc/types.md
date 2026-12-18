# 数据类型与默认值

| 需要表达的数据 | 推荐写法 | 注意事项 |
| --- | --- | --- |
| 编号、金额 | `long id`、`long amountCents` | 金额约定最小单位，JS 和 TS 要验证整数精度 |
| 状态 | `optional UserStatus status = NORMAL` | 给枚举分配稳定的数字，明确旧数据缺字段时读到的值 |
| 有序列表、键值对 | `vector<string>`、`map<string, string>` | 需要顺序或重复值时用列表 |
| 原始字节 | `vector<byte>` | 比较字节内容，留意语言的有符号表示 |

查具体语言时可直接看[类型映射](#userinfo-的字段类型)、[容器赋值](#如何填充容器)或[极值与二进制验证](#用极值和二进制数据验证本机环境)。

## 常量与默认值

在模块内声明 `const int LIMIT = 20;`，在结构体中用 `3 optional int limit = LIMIT;`。旧报文缺少这个字段时读取默认值 20，显式写入的 0 仍应读成 0。修改默认值会影响旧报文的解释。用 [Defaults.tars](Defaults.tars) [验证初始化、转义和跨模块常量](defaults.md)。

## 结构体与容器

先打开 [UserService.tars](UserService.tars)。它使用一个枚举、一个结构体和三个方法。[本机示例](demo/README.md)使用同一接口演示不同语言的调用方法。

```cpp
module Demo
{
    enum UserStatus { NORMAL = 0, DISABLED = 1 };

    struct UserInfo
    {
        0 require long id;
        1 require string name;
        2 optional UserStatus status = NORMAL;
        3 optional vector<string> tags;
        4 optional map<string, string> attrs;
    };

    interface UserService
    {
        int getUser(long id, out UserInfo user);
        int getUsers(vector<long> ids, out vector<UserInfo> users);
        int updateUser(UserInfo user);
    };
};
```

## 用哪个字段接收结果

方法声明与参数顺序见[接口与参数](routing.md)。

`getUser` 的返回值是业务状态码，输出参数 user 是一份独立的数据。调用成功后先检查状态码，再读取 user。以下各行对应可运行客户端中的写法。

| 语言 | 输入和输出 |
| --- | --- |
| [C++](demo/client.cpp) | 先声明 `Demo::UserInfo user;`，用 `users->getUser(42, user)` 得到状态码 |
| [Go](demo/client.go) | `code, err := proxy.GetUser(42, &user)`。先查 err，再查 code |
| [Java](demo/Client.java)、[Android](demo/AndroidClient.java) | 传入 `Holder<UserInfo>`，返回后取 `out.value` |
| [Kotlin](demo/Client.kt) | `users.getUser(42L, out)`，读取 `out.value.id` |
| [Python](demo/client.py) | `code, user = users.getUser(42)` |
| [Node.js](demo/client.cjs)、[TypeScript](demo/client.ts) | `response.return` 为状态码，`response.arguments.user` 为对象 |
| [PHP](demo/client.php) | 先实例化 UserInfo，再传给 `$users->getUser(42, $user)`，代理按引用更新 |
| [C#](others.md) | 同步 getUser 的 out 返回 UserInfo，生成的 getUserAsync 仅返回业务码 |
| [Rust](demo/client.rs) | `let (code, user) = users.get_user(Context::new(), 42).await?;` |

## 标量、无符号整数与字节流

[Fields.tars](Fields.tars) 将常用内置类型各声明一次。下面命令用于核对 Go 和 Java 字段，其他目标可从[命令速查](README.md)复制生成命令，把文件名换为 Fields.tars。

```sh
tarsc --go_out=gen/go --java_out=gen/java Fields.tars
```

在 gen/go/sample/Fields.go 和 gen/java/sample/Fields.java 查看结构体。下表按 1.1.0-dev.2 生成的字段类型整理。JavaScript、Python 和 PHP 列出运行时表示，C++ 的数值类型省略 tars:: 前缀，Swift 和 Objective-C 使用 models_only。

| 语言 | bool | byte / short / int / long | float / double | string | `vector<byte>` |
| --- | --- | --- | --- | --- | --- |
| C++ | Bool | Char / Short / Int32 / Int64 | Float / Double | std::string | `vector<tars::Char>` |
| Go | bool | int8 / int16 / int32 / int64 | float32 / float64 | string | `[]int8` |
| Java、Android | boolean | byte / short / int / long | float / double | String | byte[] |
| Kotlin | Boolean | Byte / Short / Int / Long | Float / Double | String | ByteArray |
| Node.js、TypeScript | boolean | number，直接 long 字段可选 string | number | string | Stream.BinBuffer |
| Python | bool | int，按字段宽度编码 | float | str | bytes |
| PHP | bool | int，long 需 64 位环境 | float | string | TARS_Vector，元素类型 CHAR |
| Rust | bool | i8 / i16 / i32 / i64 | f32 / f64 | String | `Vec<u8>` |
| C | Bool | Char / Short / Int32 / Int64 | Float / Double | JString* | JString* |
| C# | bool | sbyte / short / int / long | float / double | string | byte[] |
| Swift | Bool | Int8 / Int16 / Int32 / Int64 | Float / Double | String | Data |
| Objective-C | BOOL | int8_t / int16_t / int32_t / int64_t | float / double | NSString* | NSData* |

当前源码在生成前校验整数常量及字段默认值，包括多级常量引用。有符号 byte、short、int、long 分别为 8、16、32、64 位，n 位范围是 −2ⁿ⁻¹ 到 2ⁿ⁻¹−1。例如 byte 只允许 −128 到 127。看到 `out of range` 时，按诊断中的字段名追查[默认值](defaults.md)和引用的常量。旧生成器可能让 Java 把 128 截断为 −128，或直到 Go 编译时才发现溢出。运行时收到的业务输入仍需要单独校验。

无符号字段示例依次为 unsigned byte、unsigned short、unsigned int。值域分别是 0 至 255、65535、4294967295。即使目标语言使用更宽的容器，也应在序列化前校验范围。

| 目标 | ub / us / ui |
| --- | --- |
| C、C++ | UInt8 / UInt16 / UInt32 |
| Go | uint8 / uint16 / uint32 |
| Java、Android、C# | short / int / long |
| Kotlin | Short / Int / Long |
| Rust | u8 / u16 / u32 |
| Python、PHP | int，编解码器使用对应无符号类型 |
| Node.js、TypeScript | number |
| Swift 模型 | UInt16 / UInt32 / UInt64 |
| Objective-C 模型 | uint16_t / uint32_t / uint64_t |

**新建对象时要主动给布尔字段赋值。** Fields.enabled 为没有显式默认值的 require bool。在 1.1.0-dev.2 下，Node.js 和 TypeScript 的 runtime=tars 模式初始化为 true，Go、C++、Java、C#、Python 初始化为 false。PHP 中未赋值的该属性初始为 null。业务开关请在 IDL 中明确声明，例如 `0 require bool enabled = false;`，发送前再按业务赋值。必选字段仍需要写入报文。optional bool 在原生 runtime=tars 中默认 false，旧兼容入口的行为见[迁移说明](migration.md)。

**使用时注意以下边界。**

- 金额优先用整数表示最小单位。float 和 double 的精度分别对应单精度和双精度，业务侧要明确舍入规则。
- 文本两端约定一致的编码，例如 UTF-8。二进制数据保留字节序列，特别注意 Go 生成的是有符号切片。将 0xff 转成 int8 后数值为 -1，转换回 byte 才得到 255。
- 不能把 [C++ 旧式固定数组](idl.md) 的长度检查直接套用到 vector。Java 的 byte[] 和集合可能初始为 null，Kotlin 示例生成空容器，Go 的 nil map 必须先 make 才能写入。
- JS 中的编号 9007199254740993 已经超出 Number 安全范围。应从输入开始保留十进制字符串，不要先解析为 number 再转字符串。

### 浮点数能否准确往返

float 在线上占 32 位，double 占 64 位。JavaScript 的 number 和 Python 的 float 在本地能表示的值可能超出 IDL float 的范围。当前源码会在生成前检查常量和默认值，包括最终赋给 float 的 double 常量。

| 类型 | 最大有限值（约） | 最小正非零值（约，含次正规数） |
| --- | --- | --- |
| float | 3.4028235e38 | 1.40129846e-45 |
| double | 1.7976931348623157e308 | 4.94e-324 |

非零数值舍入到 0 时会报 `underflows to zero`，超出有限范围会报 `incompatible default value`。先检查指数、单位和常量引用链。可表示的值也会舍入，例如 0.1。运行时从外部接收数值时仍需检查范围，并用适合业务的误差验证编码前后的结果。金额优先用分等固定单位的整数。

### 枚举字段缺失时怎么处理

以 `enum State { OPEN = 10, CLOSED = 20 };` 为例，当前 Go、Rust、Node.js 的二进制读取中，缺失的 `optional State status` 得到 0，即使 0 没有成员名。写成 `optional State status = OPEN` 后，缺失时读到 10，显式发来的 0 仍是 0。Swift models_only 的可选属性在 JSON 缺失时是 nil。旧版 Rust 的迁移见[Rust 指南](rust.md)。

## UserInfo 的字段类型

以本手册使用的生成选项为准。下表中 tags 的元素和 attrs 的键值都是字符串。

| 目标 | id（long） | status | tags / attrs |
| --- | --- | --- | --- |
| C++ | tars::Int64 | UserStatus | vector / map |
| Go | int64 | UserStatus | []string / map[string]string |
| Java | long | int | List / Map |
| Kotlin | Long | Int | MutableList / MutableMap |
| Android | long | int | String[] / Map，列表模式可调整 |
| Node.js、TypeScript | string，启用 long_type=string | 枚举数值 | Stream.List / Stream.Map |
| Python | int | 枚举数值 | 生成的类型化容器 |
| PHP | 64 位 int | 类常量 | TARS_Vector / TARS_Map |
| Rust | i64 | UserStatus | Vec / HashMap |
| C | Int64 | Int32 | JArray / JMapWrapper |
| C# 原生 | long | UserStatus | List / Dictionary |
| Swift 模型 | Int64 | UserStatus? | 可选数组 / 字典 |
| Objective-C 模型 | int64_t | DemoUserStatus | NSArray / NSDictionary |

## 如何填充容器

[Go 服务](demo/server.go)在 getUser 中返回一条记录。Go 字段名会首字母大写，id 对应 Id。getUsers 返回切片，调用方传入切片地址，详见[完整客户端](demo/client.go)。

```go
user := demo.UserInfo{
    Id: 42, Name: "Tars", Status: demo.UserStatus_NORMAL,
    Tags: []string{"developer"}, Attrs: map[string]string{"lang": "go"},
}
```

Python 使用 `tarsc --python_out=gen/python UserService.tars` 后，在 gen/python 下运行以下代码。保留生成的容器，以便编码器识别元素类型。

```python
from Demo.UserService import UserInfo

user = UserInfo()
user.id, user.name = 42, "Tars"
user.tags.append("developer")
user.attrs["lang"] = "python"
copy = UserInfo()
copy.fromBuffer(user.toBuffer())
if not (copy.tags[0] == "developer" and copy.attrs["lang"] == "python"):
    raise RuntimeError("Unexpected Tars data")
```

## 三个容易忽略的边界

- **大整数**　JS 的 Number 无法精确表示所有 64 位整数。`long_type=string` 在这里保障 UserInfo.id 这样的直接字段。getUser 的独立参数和 getUsers 的列表元素仍是 number。Node.js 和 TypeScript 用户服务示例对不安全的独立编号和列表元素返回 -2。完整范围请用[结构体 RPC 示例](demo/README.md)，并从数据源开始保留十进制字符串。
- **缺省值**　UserInfo 的 IDL 默认值是 NORMAL。Swift models_only 使用 Codable，缺失 status 或值为 null 时解码结果是 nil。未知数字会让整个对象解码失败，详见 [Swift 错误处理](others.md)。使用该模型时由应用决定是否回退为 NORMAL。不要用字段值为 0 判断字段是否在报文中出现。不同生成器对容器的初始值可能是空容器或 null。对外发布后保留原字段编号、类型和缺省值，新字段优先使用 optional。
- **错误处理**　示例的 updateUser 在姓名为空时返回 -1。网络连接仍然正常。超时或断线则由运行时报告异常或错误。调用方应分别处理，避免在请求失败后误读旧的输出对象。

修改已上线的结构体前，先按[接口演进与兼容性](evolution.md)验证新旧数据互读。

## 用极值和二进制数据验证本机环境

在 Fields.tars 所在目录生成 Python 模型。使用装有 TarsPython 的解释器，保存下方代码为 fields.py。在 Linux 或 macOS 上执行 `PYTHONPATH=gen/python python3 fields.py`。

```sh
tarsc --python_out=gen/python Fields.tars
```

```python
from Sample.Fields import Fields

for number, text in [(-(2**63), ""), (2**63 - 1, "小林🙂")]:
    value = Fields()
    value.big, value.title = number, text
    value.data = bytes([0x00, 0x80, 0xff])
    value.ub, value.us, value.ui = 255, 65535, 4294967295
    result = Fields()
    result.fromBuffer(value.toBuffer())
    print(result.big, repr(result.title), result.data.hex(), result.ub, result.us, result.ui)
```

```text
-9223372036854775808 '' 0080ff 255 65535 4294967295
9223372036854775807 '小林🙂' 0080ff 255 65535 4294967295
```

### Node.js 如何传递大编号

先安装 [Node.js 依赖](demo/README.md)，让当前项目能加载 @tars/stream。把以下代码保存为 big.cjs，生成后执行 `node big.cjs`。两行输出应与输入字符串完全相同。

```sh
tarsc --node_out=runtime=tars,long_type=string:gen/model UserService.tars
```

```js
const Stream = require("@tars/stream");
const { Demo } = require("./gen/model/UserServiceTars");
for (const id of ["9007199254740993", "-9223372036854775808"]) {
    const value = new Demo.UserInfo();
    value.id = id;
    value.name = "Tars";
    const input = new Stream.TarsInputStream(value.toBinBuffer());
    console.log(Demo.UserInfo.create(input).id);
}
```

空列表用生成对象自带的空容器表示。缺失、空集合和显式零值是否可区分取决于运行时。若业务必须区分“没有改动”和“清空”，可增加独立的更新标志。嵌套数据可参考[订单对象](idl/orders/Order.tars)中的 Buyer 和属性 map。

## JS 和 TS 的有符号 long 字段校验

当前源码在下述模式下也会将导出的有符号 long 常量生成为 string，详见[常量、默认值与初始化](defaults.md)。

使用 `runtime=tars,long_type=string` 时，在接收 HTTP 或 JSON 输入时就要求编号为字符串。先检查格式 `^-?[0-9]+$`，再用 BigInt 比较上下界，最后把十进制字符串赋给结构体。合法范围是 -9223372036854775808 至 9223372036854775807，含两端。前导零和负零在数值往返后不会保留。先转为 Number 再转回字符串可能已经丢失精度。

当前源码生成的二进制写入代码对直接 long 字段执行上述格式与范围检查，非法值会抛出 RangeError。请使用支持 BigInt 的运行环境，TypeScript 示例以 ES2020 为目标。旧版可能将 `9223372036854775808` 回绕为负数或将 `1.5` 截断。独立 long 参数、long 列表元素以及 JSON 和 TUP 路径不能依赖这项检查。用[完整编号示例](demo/README.md)核对两端极值。

## 复杂类型能否正确传输

下表列出当前源码已经验证的组合。类型列中的尖括号是 IDL 写法。判断自己的项目能否使用某个组合时，先确认[语言与模式](capabilities.md)，再用非空数据验证接收端的值。表中没有列出的组合需要另行验证。

| 字段或组合 | 已生成并编译或加载 | 实际读写 | 跨语言验证范围 |
| --- | --- | --- | --- |
| long、字符串、布尔、浮点与默认值 | [Defaults.tars](Defaults.tars) 覆盖全部 14 种语言 | C、C++、C#、Go、Java、Kotlin、Android JVM、Node.js、TS、Python、Rust 二进制往返。PHP 和 Objective-C 检查初始化，Swift 检查 JSON 往返 | 完整 int64 另用 [Exact](demo/README.md) 验证 Go 与 JS、TS |
| 枚举、嵌套结构体、`vector<Child>` | Go、C# | C# 本地二进制往返 | Go 与 C# 双向互读 |
| `vector<State>`、`map<string, State>` | Go、C# | 空值以外还要验证首个非零枚举和数值 0 | Go 与 C# 双向互读 |
| `vector<vector<int> >`、`map<string, vector<int> >` | Go、C# | 核对内层顺序、负数和多组数据 | Go 与 C# 双向互读 |
| `vector<map<string, string> >`、`vector<vector<byte> >` | Go、C# | 核对中文、0x00 和 0xff | Go 与 C# 双向互读 |
| 嵌套结构体、字符串列表和字典 | Go、Node.js、TS | 检查空集合、重复值、多个键和特殊字符 | Go 分别与 JS、TS 双向互读 |

C# 原生模式的 `vector<vector<byte> >` 映射为 `List<byte[]>`。Go 中对应 `[][]int8`，0xff 的有符号表示为 -1。传输时比较原始字节。不要把 C# 原生模式的结果套用到旧 Tup.Tars 模式。

如果希望在业务模型中同时表达“保持不变”“清空”“替换”，建议另传操作类型或更新字段列表。仅靠空容器或 null 无法保证各端保留三种状态。参见[演进案例](evolution.md)。
