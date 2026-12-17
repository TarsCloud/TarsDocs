# 两种语言读到的数据不同，怎么定位

先确认两端比较的是[同一层数据](../../base/tars-protocol.md#先分清手里的数据)。使用 TUP 时，先从[属性表](../../base/tars-tup.md#数据封装与解析)取出同名属性。字段丢失、编号改变时先离线读写结构体。离线读写一致但调用失败时，再检查对象名、编解码方式和服务返回值。

## 用最小结构体对照字节

准备一个空目录，复制 [Hello.tars](Hello.tars)，按[示例环境](demo/README.md)安装 Python 运行时和 Node 依赖，只执行安装依赖的部分，无需启动服务。在这个空目录执行 `ln -s "$NODE_TEST_ROOT/node_modules" node_modules`，使生成的模块能加载 @tars/stream 和 @tars/rpc。以下命令都在这个目录执行。先核对实际选中的编译器，再用同一份文件生成两端代码。

```sh
tarsc --version
tarsc --python_out=py Hello.tars
tarsc --node_out=runtime=tars:js Hello.tars
```

保存为 write.py，执行 `PYTHONPATH=py python3 write.py`。只写 User 的字段，不附加 RPC 包头。

```python
from pathlib import Path
from TestApp.Hello import User

user = User()
user.no = 1
user.name = "Tars"
payload = bytes(user.toBuffer())
Path("user.bin").write_bytes(payload)
print(payload.hex())
```

保存为 read.cjs，执行 `node read.cjs`。先检查读出的值，再对同一对象重新编码。

```js
const fs = require("node:fs");
const S = require("@tars/stream");
const {User} = require("./js/HelloTars").TestApp;
const input = new S.TarsInputStream(new S.BinBuffer(fs.readFileSync("user.bin")));
const user = User.create(input);
console.log(user.no, user.name);
console.log(user.toBinBuffer().toNodeBuffer().toString("hex"));
```

两条命令的标准输出合起来应依次显示以下三行。部分 Node 版本还会把依赖的循环引用警告写到标准错误。

```text
0001160454617273
1 Tars
0001160454617273
```

这里 `00 01` 表示 tag 0 的整数 1，按单字节编码。`16 04` 表示 tag 1 的短字符串，长度为 4 字节。`54 61 72 73` 是 Tars。换成中文时按编码后的字节数计长。这个固定样例可以直接比较十六进制。遇到 map 要逐键比较，遇到 optional 要核对缺省值，合法编码可能因遍历顺序或省略默认值而不同。

## 按症状缩小范围

| 现象 | 下一步 |
| --- | --- |
| 一端自读正常，另一端丢字段 | 对比两端实际使用的 IDL、include 路径、生成参数、生成文件和运行库版本。对调写端和读端，分别复现。 |
| 只有前面的小编号字段变成默认值 | 检查写入和读取的 tag 顺序。旧生成器可能按声明顺序处理。若先处理 tag 2 再处理 tag 1，顺序读指针可能已经越过 tag 1。保留编号，按编号升序声明，重新生成两端，并验证旧数据。 |
| 只有大编号或大整数异常 | 分清字段 tag 和业务 ID。tag 范围是 0 到 255。检查 ID 在 JSON 入口、独立参数、容器元素和结构体字段各处的类型，参见[整数精度](types.md)。 |
| 本地正常，RPC 失败 | 先运行[直连示例](demo/README.md)，核对端口、对象名、方法名、参数顺序、out 位置以及两端是否都使用相同的 Tars 二进制、TUP 或 JSON 协议。 |
| 调用完成却拿不到数据 | 先处理超时或框架异常，再检查业务返回码，最后取 out 值。用相同输入对照[订单示例](orders.md)中的成功和失败路径。 |

复现时记录两个方向的字段值、最小 IDL、生成命令和[编译器摘要](versions.md)。共享样例前把生产数据替换为虚构值。升级或回滚前，按[接口演进](evolution.md)验证新旧读写组合。

## 本地能读写，为什么业务结果仍不对

| 复现步骤 | 预期与判断 |
| --- | --- |
| 运行[默认值示例](defaults.md)，比较 `Sample.BIG` 与 `String(Number(Sample.BIG))` | 原值末位为 3，转换后末位为 2。若进入 RPC 之前就不同，先排查输入解析。 |
| 把示例中 `value.limit = 0` 改成 `value.limit = 20`，再观察输出 | 0 和 20 应能分别读回。对比新旧定义时，字段缺失会触发各自的默认值。 |
| 只给外层对象写入 id，用带 optional 子结构体的新模型读取，再写出 | 在 JS/TS 的 runtime=tars 模式中，子对象可能已经被创建。比较字段是否存在，并检查业务是否把它理解为一次更新。 |
| 给 C# 的枚举列表写入一个值为 1 的成员 | 如果 tag 0 的整份报文只有 `09 00 01`，它只有列表头和数量 1，缺少元素。先检查生成的 TarsCodec.cs 与模型是否来自同一版本。 |
| 按[双版本示例](evolution.md)将带昵称的数据交给旧服务解码、重写 | 核对原始数据、旧端读到的值和新端再次读到的昵称，定位字段丢失发生在哪一步。 |
