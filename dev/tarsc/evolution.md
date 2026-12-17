# 已上线接口怎样演进

假设线上客户端和服务端都使用 [UserService.tars](UserService.tars)。现在要给 UserInfo 增加一个昵称。先保存现网 IDL、编译器、SDK 版本和对应生成物，再改一份副本。下面的步骤可以在没有注册中心的开发机上完成。

## 给结构体追加可选字段

在 UserInfo 的 attrs 后添加一行，其他字段保持原样。

```cpp
5 optional string nickname;
```

选择 5 之前还要查历史版本，确保它从未用于其他字段。旧请求不携带昵称，业务代码需要定义缺省行为，例如昵称为空时展示 name。若空串与未设置具有不同业务含义，应另外约定存在标志，并验证各语言的默认值处理。

| 变更 | 风险和做法 |
| --- | --- |
| 新增字段 | 优先追加 optional，先验证旧端能跳过新字段、新端能处理缺失字段 |
| 删除或重命名字段 | 保留历史编号。改名还会影响生成 API、JSON 和使用字段名的工具，先迁移调用方 |
| 改变类型、容器元素或默认值 | 保留原字段，使用新编号表达新语义。迁移期间明确双写及读取优先级 |
| 修改枚举 | 保留已有数值，给新值显式编号，验证旧端收到未知值时的行为 |
| 修改方法参数顺序、返回类型或 out 方向 | 建议增加新方法，例如 getUserV2。先部署能同时处理两套方法的服务端 |
| 新增方法 | 旧服务端没有该方法，待所有目标实例升级后再放开客户端调用 |

## 用两版 Go 代码验证二进制互读

按[独立项目步骤](getting-started.md)准备模块名为 `example.com/hello` 的 Go 工程和 TarsGo。把未修改的 UserService.tars 放在 v1 目录，把增加上述字段的同名文件放在 v2 目录。分别生成到不同目录，保留相同的 IDL 模块名。

```sh
tarsc --go_out=gen/v1 v1/UserService.tars
tarsc --go_out=gen/v2 v2/UserService.tars
```

将以下代码保存为项目根目录的 compat.go。两个导入别名用于区分同名的 Demo 模块。

```go
package main

import (
    "fmt"
    old "example.com/hello/gen/v1/demo"
    next "example.com/hello/gen/v2/demo"
    "github.com/TarsCloud/TarsGo/tars/protocol/codec"
)

func main() {
    v1 := old.UserInfo{Id: 42, Name: "Tars"}
    buf := codec.NewBuffer()
    if err := v1.WriteTo(buf); err != nil { panic(err) }
    var v2 next.UserInfo
    if err := v2.ReadFrom(codec.NewReader(buf.ToBytes())); err != nil { panic(err) }
    if v2.Id != 42 || v2.Name != "Tars" || v2.Nickname != "" { panic("v1 to v2") }

    v2.Nickname = "T"
    buf = codec.NewBuffer()
    if err := v2.WriteTo(buf); err != nil { panic(err) }
    var roundTrip next.UserInfo
    if err := roundTrip.ReadFrom(codec.NewReader(buf.ToBytes())); err != nil { panic(err) }
    if roundTrip.Nickname != "T" { panic("v2 nickname missing") }
    var decoded old.UserInfo
    if err := decoded.ReadFrom(codec.NewReader(buf.ToBytes())); err != nil { panic(err) }
    if decoded.Id != 42 || decoded.Name != "Tars" { panic("v2 to v1") }
    // 旧服务把已知字段写到新报文，昵称会丢失。
    buf = codec.NewBuffer()
    if err := decoded.WriteTo(buf); err != nil { panic(err) }
    var relayed next.UserInfo
    if err := relayed.ReadFrom(codec.NewReader(buf.ToBytes())); err != nil { panic(err) }
    if relayed.Id != 42 || relayed.Nickname != "" { panic("unexpected relay result") }
    fmt.Println("v1 <-> v2 OK")
}
```

运行 `go run -mod=mod compat.go`，应打印 `v1 <-> v2 OK`。示例使用同一编译器和 SDK 处理两版 IDL。真实升级还需要用线上旧产物验证。这里第三次读写走的是 v2 → v1 → v2。旧服务重新编码后，昵称从 T 变成空串。需要保留未知字段的转发场景，应在升级前验证原始报文能否直接透传。

### 怎样复现不兼容的修改

在临时工程中每次仅改 v2 的一处，重新执行上面的 v2 生成命令和 `go run -mod=mod compat.go`。先观察第一段读取，下一次试验前还原 v2。

| 修改 | 预期与影响 |
| --- | --- |
| 将昵称改成 `5 require string nickname;` | 旧报文不含 5，新版 ReadFrom 返回错误 |
| 将 name 从 1 改成 6 | 新版找不到必选的 6，字段同名也不能恢复 |
| 把 1 改为 `1 require int name;` | 旧 string 无法按 int 解码。修改 Go 的字段比较后再观察读取错误 |
| 把昵称改成 `5 optional string nickname = "Guest";` | 同一份旧报文得到 Guest，原本判断空串的逻辑改变 |
| 删除 name 后把 1 分配给 string email | 解码可能成功，但 email 读到旧姓名。把示例中的新版 Name 改为 Email 后查看实际值 |

对枚举新增值要验证旧程序收到未知数字时走哪个分支。RPC 的两个同类型参数互换后可能仍能解码，建议用不同的值分别验证业务含义，不能只看通信是否成功。

## 调用成功也可能读错数据

以本例的 Go 二进制协议为例，分别对同一份旧报文做下列改动。每行只改一处，方便定位原因。

| 新端定义 | 旧报文到达新端时的结果 | 上线前的处理 |
| --- | --- | --- |
| `5 require string nickname;` | 旧报文缺少编号 5，解码失败 | 先使用 optional，业务层处理缺省值 |
| name 从编号 1 移到 6，仍为 require | 找不到编号 6，解码失败 | 保持原编号 |
| 编号 1 从 string 改为 int | 旧字符串无法按整数读取 | 为新类型分配新编号 |
| 编号 1 改作 string email | 能解码，email 却是原来的姓名 Tars | 停用的编号永久保留 |
| `5 optional string nickname = "Guest";` | 没有昵称的旧记录读出 Guest | 明确缺省值的业务含义，避免把它当成用户实际填写的昵称 |

还有两种情况需要单独检查。

- **枚举新增取值**。Go 生成的 UserStatus 能读到未定义的数值 77。处理状态的 switch 要有默认分支。换用其他语言前，分别核对未知数值的解码和再次编码结果。
- **方法参数顺序**。旧客户端按 `int width(int start, int end);` 发送 10 和 30，新服务按 `int width(int end, int start);` 读取。两端都用 `end - start` 计算宽度。RPC 正常返回，结果却从 20 变成 -20。二进制参数按位置编号，保持原方法签名，改用新方法承载新顺序。

## 发布和回退

多个团队分开发版时，固定其他团队的描述，只替换一个版本。先验证旧写旧读和新写新读，再做旧写新读和新写旧读。检查新增字段是否真的写入，并区分字段不存在与默认空值。参见[账户升级、订单互读与回滚](multi-team.md)。对于共享状态码，还要比对每个枚举的数值含义。接口参数要核对顺序、类型和 out 方向，用旧客户端调用新服务并反向验证，模型互读覆盖不到这些行为。

1. 在测试环境分别验证旧客户端到新服务、新客户端到旧服务以及两端都升级。至少覆盖旧请求、携带昵称的新请求、业务错误、缺省值和容器。
2. 先升级服务端并验证旧客户端，再逐步启用新客户端。观测解码错误、方法不存在、超时和业务错误码。
3. 需要回退时先关闭依赖新字段或新方法的功能，恢复旧客户端调用路径，再回退服务。检查已经持久化或进入队列的新数据能否被旧程序读取。

## 如何维护生成代码

把 IDL、生成命令、SDK 依赖版本与编译器锁文件放在同一变更中评审。构建时生成的项目应在空目录生成，缓存键包含全部传递引用、编译器摘要和生成参数。提交生成物的项目应在 CI 中重新生成并对比文件清单和内容，检查新增、变更和删除的文件。业务代码放在生成目录外，尤其注意 Node.js 和 TypeScript 的实现模板可能保留已有文件。

大量接口可按模块维护[响应文件](command.md)，配合[增量构建](examples.md)。不要让并行任务写入同一目录。编译器升级与业务 IDL 变更尽量分开验证，便于定位问题。

## 改默认值和增加可选结构体之前

先区分未声明默认值和显式声明默认值。旧版 Rust 会把第一个成员作为隐式默认值，重新排列成员也可能改变业务结果。当前源码使用 0，升级前先检查第一个成员不是 0 的枚举。把相同旧报文交给各语言读取，至少覆盖字段缺失、显式 0 和未知数字，并检查读后转发。想保留旧业务值时，在 IDL 中声明明确的成员名，再分批重新生成和发布。详见[Rust 升级说明](rust.md)。

成员改名时保持原编号，并更新引用该名称的源码。别名只能帮助保留源码入口，线上无法区分同一数字的两个名称。C++ 的 etos 和 Swift 的 description 都返回最先声明的名称，依赖日志或文本协议的程序要单独核对。

枚举默认值也会影响没有携带字段的旧报文。假设 OPEN 为 10、CLOSED 为 20，旧端会省略默认的 OPEN。新端若把默认值改成 CLOSED，就可能把同一条旧记录解释为已关闭。保留现有默认值，新增字段或显式的迁移逻辑来表达变化。编译器会拒绝 IDL 中未声明的数字默认值，线上报文仍可能携带新版本新增的枚举值，接收端要保留未知值处理分支。

以[默认值示例](defaults.md)的 limit 为例。旧客户端省略默认值 20 时，报文里没有对应字段。新服务若改用默认值 50，同一条请求就会查询 50 条记录。旧客户端若显式传入 0，接收方应读到 0。迁移时保留旧默认值，用新字段或新方法显式选择新行为。

| 变化 | 实际影响 | 建议做法 |
| --- | --- | --- |
| 增加枚举成员 | Go 示例可以保留未知数值。其他语言可能无法把它映射到已有枚举成员 | 先更新读取端，给未知值保留明确处理分支，再启用新写入端 |
| 增加 optional 结构体 | 当前 JS/TS 的 runtime=tars 模式会为缺失的子对象创建实例。再次写出时原先缺失的字段可能出现 | 更新请求明确标注需要变更的字段，避免直接回写读取对象 |
| 缺失列表和空列表 | 同一绑定可能把二者都读成空集合 | 用独立的操作标志表达清空，转发时同时验证字段是否保留 |
| 经过旧服务转发 | 旧模型不认识的字段可能被丢弃，已有字段也可能被填入默认值 | 分别验证新写旧读、旧写新读和读后重写。要求原样保留时，先验证能否转发原始数据 |

不要把“解码成功”当作升级验收条件。用固定的业务输入同时比较查询数量、返回状态和更新后的实际数据。

Swift 的 models_only 使用 Codable。增加枚举成员前，用新数字验证旧客户端，未知数字会导致整个对象解码失败。可选字段只能容纳缺失和 null，详见 [Swift 示例](others.md)。
