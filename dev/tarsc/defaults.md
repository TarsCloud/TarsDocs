# 常量、默认值与初始化

需要给分页大小设置默认值、复用业务常量，或者传递超过 JS 安全整数范围的编号时，可以从 [Defaults.tars](Defaults.tars) 开始。以下步骤使用[当前源码构建的编译器](versions.md)。项目锁定旧版本时请先阅读本页末尾的兼容说明。

## 先跑一次

按[示例环境](demo/README.md)安装 Node.js 依赖，设置 NODE_TEST_ROOT。先在同一个终端运行 `"${TARSC_DEMO:-${TARSC_EXECUTABLE:-tarsc}}" --version`。命令优先使用 TARSC_DEMO，其次使用 TARSC_EXECUTABLE，两者都为空时才从 PATH 查找。把 Defaults.tars 复制到空目录，在该目录执行以下命令。如果项目已经有相应的 node_modules，可以省略第一行。

```sh
ln -s "$NODE_TEST_ROOT/node_modules" node_modules
"${TARSC_DEMO:-${TARSC_EXECUTABLE:-tarsc}}" --node_out=runtime=tars,long_type=string:gen Defaults.tars
```

将下面的内容保存为 `read-defaults.cjs`，执行 `node read-defaults.cjs`。不需要启动服务。

```js
const S = require("@tars/stream");
const {Sample} = require("./gen/DefaultsTars");
const value = new Sample.Settings();
console.log(Sample.BIG, value.flag, value.limit);
value.limit = 0;
const input = new S.TarsInputStream(value.toBinBuffer());
const copy = Sample.Settings.create(input);
console.log(copy.limit, copy.enabled, copy.label === Sample.TEXT);
```

预期标准输出如下。

```text
9007199254740993 42 20
0 true true
```

如果第一行显示 `9007199254740992 0x2A 20`，先按[版本页](versions.md)设置 TARSC_DEMO，在同一终端重新执行生成命令和 Node 脚本。仅重启 Node 仍会加载旧文件。

第一行中，BIG 和 flag 都是十进制字符串，limit 是数字。第二行的 0 是显式写入的值。即使 label 没有写入报文，读取时也能得到声明的默认文本。可将赋值行改为 `value.limit = 20` 再运行，观察默认值与显式零值的区别。

## 如何声明和引用

下面是上面示例使用的完整文件。

```cpp
module Sample {
    const long BIG = 9007199254740993;
    const long COPY = BIG;
    const string TEXT = "你好\n\"Tars\"\\demo\t!";
    const int LIMIT = 20;
    const bool ENABLED = true;
    const float RATE = 1.25;
    const double COST = 2.5;

    struct Settings {
        0 require long id = COPY;
        1 require long flag = 0x2A;
        2 optional string label = TEXT;
        3 optional int limit = LIMIT;
        4 optional bool enabled = ENABLED;
        5 optional float rate = RATE;
        6 optional double cost = COST;
        7 optional string note = "";
    };
};
```

- **同模块引用**　COPY 引用 BIG，id 再引用 COPY。常量声明需要类型和结尾分号。使用类型匹配的常量，不要循环引用。
- **跨模块引用**　在另一个文件的 module 外写 `#include "Defaults.tars"`，模块内的结构体字段可以写 `0 optional int limit = Sample::LIMIT;`。用 `-I` 指定公共目录，见[多文件工程](multi-file.md)。
- **整数**　示例中的 0x2A 等于 42。对外交换编号优先使用十进制。JS/TS 的 string 模式会将直接 long 字段默认值规范化为十进制字符串。给运行时属性赋值时使用 `"42"`，不要传 `"0x2A"`。
- **字符串**　双引号内可以写 `\n`、`\t`、`\r`、`\"` 和 `\\`。空字符串写成 `""`。TEXT 包含真实换行、引号、反斜杠和制表符，取长度时要区分字符和编码字节。
- **浮点和布尔**　示例中的 RATE、COST 和 ENABLED 分别给 float、double 和 bool 字段赋值。业务开关显式声明 true 或 false，金额使用约定单位的整数。
- **枚举与复合类型**　枚举可参考 [UserService.tars](UserService.tars) 的 `2 optional UserStatus status = NORMAL;`。结构体、列表和字典在业务代码里创建并填充，避免把目标语言的对象初始化表达式写进 IDL。

## 默认值怎么选

下表适用于当前源码。常量和字段都受范围限制。要让新旧版本共同生成代码，优先使用不补零的十进制数和同一模块内的枚举成员名。

| 业务需求 | IDL 写法 | 结果与排错 |
| --- | --- | --- |
| 每页十条 | `0 optional int size = 10;` | `010` 按八进制解释为 8，`08` 非法。普通编号有前导零时用 string |
| 复用整数常量 | `const int MAX = 127;` 和 `0 optional byte level = MAX;` | 改成 128 会报 out of range。沿引用链检查最终数值，必要时改用更宽的字段并评估协议兼容性 |
| 无符号计数 | `0 optional unsigned byte count = 255;` | 负数和 256 都会报错，包括从有符号常量引用的负数 |
| 字符串内容包含首尾引号 | `0 optional string label = "\"Tars\"";` | 内容为 `"Tars"`，共 6 个 ASCII 字节。只含一个双引号写成 `"\""` |
| 最小有符号长整数 | `const long MINIMUM = -9223372036854775808;` | Kotlin 源码会使用 `kotlin.Long.MIN_VALUE`。不要在 IDL 里加 L 后缀 |

例如在 `module Edge` 中声明 `enum State { OPEN = 10, CLOSED = 20 };`。字段 `1 optional State status = CLOSED;` 在新建并完成默认值初始化后为 20。当前编译器也接受 `State::CLOSED`、`Edge::State::CLOSED` 和 `20`，数字必须匹配已声明的成员。成员重值时数字引用按声明顺序取第一个，建议避免重值。`UNKNOWN`、`999` 和未声明的 `0` 都会在编译时被拒绝。遇到旧生成器报 `State_20` 或找不到包 `state.State`，可先使用 `CLOSED` 并重新生成。

上线前对照[类型范围](types.md)和[接口演进](evolution.md)，分别检查首次初始化、缺失字段和显式零值。旧版如果曾把 `010` 当作 10，请先确定业务实际需要 8 还是 10，再把 IDL 改为明确的十进制写法。

### 常见的两个误区

- **不声明枚举默认值**。以上面的 State 为例，`1 optional State status;` 在当前 Rust、Go 和 Node.js 中缺失时得到 0。若业务要求缺失时为 OPEN，请显式写 `= OPEN`。新版 Rust 不再按第一个枚举成员初始化，升级前检查旧报文。
- **只检查常量声明的类型**。`const double RATE = 3.5e38;` 本身有效，但 `0 optional float rate = RATE;` 超出 float 范围。`1e-50` 作为 float 会舍入为 0，也会被拒绝。新设计可以选 double 或调整单位，已上线的字段按[演进规则](evolution.md)迁移。参见[数值范围](types.md)。

## 什么时候会得到默认值

| 场景 | 预期与注意事项 |
| --- | --- |
| 新建对象 | Go 的零值对象不会自动套用 IDL 默认值，使用 `var v sample.Settings` 后调用 `v.ResetDefault()`。Java、Kotlin 可直接调用无参构造。 |
| 收到缺失的 optional 字段 | 以接收方的定义解释。使用上述二进制示例时 limit 缺失得到 20。Swift models_only 的可选属性在 JSON 中缺失时为 nil。 |
| 收到显式零值 | 默认值为 20 时，传入 0 应读到 0。字段等于默认值时编码器可能省略它，不能靠解码后的数值推断字段是否出现。 |
| 缺少 require 字段 | 有默认值也应发送。缺少必选字段时按解码失败处理，不能用初始化值代替协议校验。 |
| 修改已上线默认值 | 同一份旧报文可能被新旧客户端解释成不同的业务值，发布前验证两个方向的互读。参见[接口演进](evolution.md)。 |

## 旧工程升级注意事项

旧版本对常量引用和字符串转义的处理因语言而异。遇到 BIGL 未定义、C# 找不到常量、Go 或 Python 报字符串没有结束时，先核对实际编译器，再重新生成并编译。暂时无法升级时，可以用等值的简单字面量，复杂文本改由业务代码赋值。已经发布的协议应先确认缺省语义不变。

当前源码的 Node.js 和 TypeScript 在 `runtime=tars,long_type=string` 下还会把导出的有符号 long 常量生成为字符串。旧版可能生成 number 并发生舍入。升级后检查严格相等比较、运算和类型声明，重新编译调用方。独立 RPC 参数与容器元素的限制见[类型表](types.md)。

## 跨模块枚举常量

[Policy.tars](idl/modules/Policy.tars) 引用 [Common.tars](idl/modules/Common.tars)。两个模块都有 State 和 READY。Policy 中的 `const State LOCAL = READY;` 取本地成员 20，`const Common::State EXTERNAL = Common::State::READY;` 取外部成员 21。字段默认值和独立常量是两处不同的使用位置，两者都要写对类型。

从本页目录执行 `tarsc --python_out=gen/policy idl/modules/Common.tars idl/modules/Policy.tars`。安装 TarsPython 后执行 `PYTHONPATH=gen/policy python3 -c 'from Policy.Policy import LOCAL, EXTERNAL; print(LOCAL, EXTERNAL)'`，应得到 `20 21`。替换生成目标时，同样要把 Common.tars 加入输入。

| 语言和模式 | 读取外部常量 | 对应枚举成员 |
| --- | --- | --- |
| C++ | `Policy::EXTERNAL` | `Common::READY` |
| Go | `policy.EXTERNAL` | `common.State_READY` |
| C# | `Policy.PolicyConst.EXTERNAL` | `Common.State.READY` |
| Python | `from Policy.Policy import EXTERNAL` | 从 Common.Common 导入的 `State.READY` |
| Node.js / TypeScript（runtime=tars） | `Policy.EXTERNAL` | `Common.State.READY` |
| Swift（models_only,namespaced） | `Policy_PolicyConstants.eXTERNAL` | `Common_State.rEADY` |

如果生成文件里出现孤立的 READY，导致 undefined、NameError 或找不到标识符，请更新编译器并重生成全部依赖。不要把 21 直接写进生成文件，后续生成会覆盖修改。
