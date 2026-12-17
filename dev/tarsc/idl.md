# 从零写一份 .tars 接口

假设需要根据订单编号查询订单。先确定三个问题：请求由谁提供哪些参数，返回值表示什么，成功时还需要带回什么数据。下面的文件可直接保存为 [Lookup.tars](Lookup.tars)。

```cpp
module Store {
    const int NOT_FOUND = -2;
    enum State { CREATED = 0, PAID = 1 };

    struct Order {
        0 require long id;
        1 require long amountCents;
        2 optional State state = CREATED;
        3 optional vector<string> labels;
        4 optional map<string, string> attrs;
    };
    key[Order, id];

    interface Lookup {
        int find(routekey long id, out Order order);
    };
};
```

在文件所在目录执行。先用一种语言检查方法签名，再决定如何接入应用。

```sh
tarsc --go_out=gen/go Lookup.tars
tarsc --cpp_out=gen/cpp Lookup.tars
tarsc --print_free_tags Lookup.tars
```

Go 生成 `gen/go/store/Lookup.go`，C++ 生成 `gen/cpp/Lookup.h`。在 Go 中准备一个 `store.Order`，把它的地址交给 `proxy.Find(42, &order)`。先判断 err，再判断业务码，成功才读取 order。本例约定 0 表示成功，NOT_FOUND 表示查无此单。生成代码不会自动实现查询逻辑，完整实现见[订单项目](orders.md)。

## 怎样设计字段

需要跨文件引用常量、设置非零默认值或处理字符串转义时，先运行[常量与默认值示例](defaults.md)。

1. **模块名**决定类型所属的命名空间。文件名用于生成文件，模块名用于推导包名，例如 Store 在原生 Go 模式生成 store。避免与目标语言的关键字冲突。
2. **字段编号**是二进制读写的依据。每个 struct 独立编号，示例按升序从 0 开始。使用 Tars 协议能表示的 0 至 255，不能重复。新增字段前还要查历史编号，空闲编号不一定从未使用过。**请按 tag 升序声明字段。** 旧版部分生成器按声明顺序读写，乱序时可能静默丢失可选字段。调整声明顺序时保留原编号，检查按位置传参的构造函数，重新生成读写两端。见[互通排查](debug.md)和[接口设计](design.md)。
3. **必选与可选**用 require 和 optional 表示。不要把已发布的 optional 直接改为 require。默认值影响旧数据的读取，枚举值要显式编号。新增昵称的双向读写见[接口演进](evolution.md)。
4. **金额和编号**示例用 long 表示分和编号，避免用浮点数做金额等值比较。JavaScript 调用方另需考虑安全整数范围。查看[类型映射](types.md)。
5. **集合**用 vector 表示有序序列，用 map 表示键值对。二进制内容使用 `vector<byte>`。例如 `5 optional vector<Order> recent;` 可放在另一个用户结构中。嵌套对象要按内层类型初始化，使用 map 前先确认运行时支持键类型。

## 枚举怎样编号

新接口建议显式分配数字，保留 0 表示尚未确定。例如在模块内声明 `enum OrderStatus { UNKNOWN = 0, CREATED = 10, PAID = 20 };`，在结构体里写 `2 optional OrderStatus status = UNKNOWN;`。已有接口请保留原来的编号和缺省语义。

| 场景 | 建议 |
| --- | --- |
| 指定编号 | 数值使用有符号 int32，范围 −2147483648 到 2147483647。十六进制和自动递增也受这个范围约束 |
| 新增成员 | 给新成员分配未使用过的值。若 LAST 已为 2147483647，在它后面直接写 NEXT 会越界 |
| 首个编号不是 0 | 需要初始状态为 CREATED 时写 `= CREATED`。不写默认值时不能假设得到第一个成员 |
| 保留旧名称 | `enum Phase { OLD = 1, NEW = OLD };` 的两个名称发到线上都是 1。不能靠接收的数字判断调用方用了哪个名称 |
| 收到新值 | 给 switch 保留未知值分支，验证目标 SDK 的解码与转发行为。定义中未声明的数字不能直接用作枚举字段默认值 |

新协议尽量使用唯一编号。当前 C++ 和 Swift 支持上述别名，老版本可能报重复 case 或 raw value 不唯一。其他目标能否保留别名取决于生成器和语言，发布前编译全部调用方。详见[默认值](defaults.md)和[接口演进](evolution.md)。

## 接口与参数

方法写作 `返回类型 方法名(参数列表);`，无业务返回值用 void。普通参数从客户端传给服务端，out 表示服务端回填结果。二进制 RPC 以参数位置分配字段编号，插入、删除或交换参数可能破坏兼容性。编号 0 留给返回值，输入和 out 一起按声明顺序从 1 编号，最多 255 个。例如 find 的 id 占 1，order 占 2。即使返回 void，首个参数仍用 1。

`1.1.0-dev.2` 可能接受 256 个参数，生成的 Go 代码会在 WriteInt32 或 ReadInt32 处因编号不能表示为 byte 而编译失败。含参数上限检查的新版源码在生成前报告 `maximum is 255 including out parameters`。实际设计优先使用请求和响应结构体，将新增内容作为可选字段追加。已上线的长参数方法应保留原签名，另加一个接收结构体的新方法。

`key[Order, id]` 和参数前的 routekey 作用不同，见[排序键和路由键](routing.md)。模块、结构体和接口的右花括号后保留分号。可用 `//` 和 `/* ... */` 写注释。

### Java、Kotlin 和 Android 的方法参数限制

255 是二进制协议的参数编号上限。还要保证每个生成方法的 JVM 参数槽位不超过 255。实例方法的接收者占一槽，long 和 double 各占两槽，引用类型各占一槽。同步 out 用 Holder，回调会把 out 值展开。还要计算上下文、回调参数，以及 Kotlin 挂起函数的 continuation 和默认参数等。

以 `int many(long p0, long p1, ...);` 为例，以下各行假定所有参数都是输入 long。省略号只用于说明。

| 生成方式 | 此签名最多可声明的 long 参数 |
| --- | --- |
| Java 默认代理 | 126 |
| Java 仅生成 servant | 127 |
| Kotlin 默认代理，开启协程 | 123 |
| Android 启用 client | 126 |

例如 128 个 long 输入仅显式参数已占 256 槽。含 JVM 检查的源码会在生成时报告 `JVM parameter slots`，旧版本可能到 javac 才提示参数过多。混合参数、out 和返回值会改变计算结果。优先把相关字段合并到请求或响应结构体，并在目标 SDK 上实际编译所有生成文件。

## 将定义拆到多个文件

把公共结构放在单独文件中，在引用方头部写 `#include "Order.tars"`，跨模块写 `Shop::OrderInfo`。用 -I 指定搜索目录，命令行中显式列出需要生成代码的每个输入。同一模块可以拆成多个文件，每个类型只定义一次。即使在同一个模块里，使用另一文件的声明也要引入它。两个模块都有 User 时，在定义 Pair 的字段处分别写明 User 和 Common::User。见[三层引用、同模块拆分和同名类型](multi-file.md)。

## 旧版 IDL 迁移前检查

[基础协议](../../base/tars-protocol.md)还描述了历史工具支持的语法。下表以 tarsc 1.0.0 和 1.1.0-dev.2 的 C++ 生成结果为准。

| struct 内的写法 | 实际行为 | 迁移建议 |
| --- | --- | --- |
| `0 require byte payload[16];` | 生成 vector，未生成 payloadLen | 明确改为 `vector<byte>`，业务侧校验长度，调整依赖旧数组布局的代码 |
| `0 require byte *payload;` | 解析报 expected field name | 改用 `vector<byte>`，重新检查缓冲区的生命周期和复制成本 |
| `0 require vector<byte> payload;` | 生成 `vector<tars::Char>` | 通过容器取得长度，使用真实旧报文验证互读 |

语法能被接受不代表生成的 API 与历史版本完全一致。替换旧工具前先按[迁移步骤](migration.md)核对两端。

## 从报错定位到字段和文件

先只生成一个目标，按错误中第一个文件、行号和列号定位。以下片段分别放在对应的 struct 或 module 内观察，不要一起复制到有效 IDL 中。

| 写法或症状 | 诊断 | 修正方法 |
| --- | --- | --- |
| `0 require int id; 0 optional string name;` | `duplicate field tag` | 保留 id 的编号，给新字段选择从未用过的编号 |
| `0 require int id; 1 optional int id;` | `duplicate field name` | 使用不同字段名，检查 JSON 和调用方受影响的名字 |
| `0 require Nope data;` | `undefined type` | 引用定义文件并写全模块名，例如 `Shop::OrderInfo` |
| 同一个模块定义两次 `struct Order` | `duplicate symbol` | 只保留一处定义。不同模块同名时用 `Sales::Order` 和 `Returns::Order` 区分 |
| A 引用 B，B 又引用 A | `circular #include detected` | 把双方需要的类型下移到 Common.tars，让 A、B 分别引用它 |
| 旧数据缺少新增的 require 字段 | 接收方可能在解码时直接报缺字段 | 新增字段使用 optional，先演练[双向读取](evolution.md)，不要靠缺省值弥补必选字段缺失 |

### 字段编号的上限

例如 `255 optional string note;` 可以编码，`256 optional string note;` 超过 Tars 二进制协议能表示的范围。使用最后一个编号前仍需检查历史版本。编号耗尽时应设计新结构或新方法，保留旧入口完成迁移。

`1.1.0-dev.2` 对 256 仍可能生成代码，开启 `--fatal_warnings` 也拦不住。只占用 255 的结构会显示 `free: 0-254 256-max`，其中只有 0 到 254 可以考虑使用。加入编号检查的新版源码会在生成前拒绝 256，同一结构只显示 `free: 0-254`。无论使用哪个版本，都不要把 max 理解成允许无限追加。
