# 多文件与跨模块引用

先根据工程结构选择示例。下文默认在本页所在目录运行命令。接入已有项目时，将 idl 目录整体复制到项目根目录，保留子目录结构。

| 工程中遇到的问题 | 先看哪组文件 | 接入要点 |
| --- | --- | --- |
| 接口依赖公共模型，公共模型再依赖基础类型 | Query → User → Base | 用 -I 找到依赖，显式传入需要生成的三个文件 |
| 公共模型和接口在同一个模块里，想分开维护 | Service → App | Rust 按文件挂载，按模块交付时可以先合并 |
| 两个业务模块都定义了 User 和 State | Orders → Common | IDL 中写全模块名，Python 使用导入别名，Swift 可为模型加模块前缀 |

遇到跨团队交付或增量构建问题，可以直接查以下场景。

| 工程中遇到的问题 | 对应示例 |
| --- | --- |
| 同一模块的常量分散在多个文件 | [Java 和 Kotlin 汇总常量](#java-与-kotlin-共用一个模块的常量) |
| 不同目录都有 Types.tars | [通过描述文件交付](#不同目录都有-typestars-时怎样交付) |
| 合并后字段默认值变化 | [搜索路径与声明顺序](#合并声明顺序与搜索路径) |
| 修改公共 IDL 后接口头文件没更新 | [Make 增量构建](#用-make-追踪多个头文件) |
| Go 提示 import cycle | [拆分公共类型](go.md) |

## 跨语言命名规范

各语言的转换规则和迁移步骤见[跨语言命名规范](naming.md)。准备新工程时，先看[四团队、九文件的完整示例](commerce.md)。下面是面向多语言仓库的约定，编译器只检查其中一部分。旧项目先用实际目标语言编译，再决定是否改名。

| 对象 | 推荐 | 避免与原因 |
| --- | --- | --- |
| 目录与文件 | 目录用小写业务名，文件用唯一的英文大驼峰名，如 payment/PaymentTypes.tars | 目录能区分 IDL，扁平输出目录可能只保留文件名。不同目录都叫 Types.tars 有冲突风险 |
| 文件主名 | 字母开头，后续只用英文字母和数字 | user-model、user.service、123order、payment api 会破坏导入或头文件保护宏。当前原生 C++、Python、Rust 生成器会拒绝这类文件，包括依赖。带空格的输出目录仍可加引号使用 |
| 模块 | Accounts、Orders、Payments。一个模块只有一种拼写 | Account 与 account 会落入同一个 Go 包。还要避免 UserInfo 与 user_info 转成相同的蛇形名称 |
| 类型与接口 | Purchase、PaymentService，按业务区分同名类型 | 避免各目标语言的关键字、内置类型及生成器使用的后缀，例如 Foo 接口与 FooPrx 模型 |
| 字段、方法、枚举 | buyerId、getBuyer、PAYMENT_REJECTED | 不用大小写区分两个字段。枚举成员加业务前缀，避免 C 头文件短名冲突 |

原生 Go 还会拒绝以点或下划线开头以及带测试、平台后缀的文件，如 _common.tars、job_test.tars、job_linux.tars、job_arm64.tars。Python 保留 __init__.py。重命名时同步修改 include、输入清单、按逻辑名选择的描述条目和业务导入。在新目录生成并编译，防止旧文件掩盖缺失依赖。

## 三个文件怎样组织

第一组示例包含三个独立的 Tars 模块。文件路径决定编译器如何找到源文件，模块名用于解析类型。各语言对包名和文件名的映射不同。

```text
idl/
├── common/
│   ├── Base.tars        # Base::Meta
│   └── User.tars        # Shared::User，包含 Base::Meta
└── service/
    └── Query.tars       # QueryApp::Query，返回 Shared::User
```

查看 [Base.tars](idl/common/Base.tars)、[User.tars](idl/common/User.tars) 和 [Query.tars](idl/service/Query.tars)。Query 使用 `#include "User.tars"`，通过 `-I idl/common` 搜索；User 再引用同级的 Base。接口的 out 参数写作 `Shared::User`。

## 按语言选择生成方式

下表使用[当前源码构建的编译器](versions.md)，描述本页示例的接入方法。按文件拆分时，先确定类型定义在哪个 IDL，再确定它在目标语言中的包或模块。多份 IDL 共用一个模块时，尽量在一次生成命令中列出全部输入。

| 语言 | 公共类型与接口怎样组织 | 构建或运行时需要注意 |
| --- | --- | --- |
| [C++](cpp.md) | 每个 IDL 一个头文件，Query.h 引用 User.h | 将输出目录加入编译器的头文件搜索路径，保持 include 指向的文件可用 |
| [Go](go.md) | 同模块多个 .go 可以同包编译，不要求合并 | 先检查包间有无循环，再设置 module 前缀，拆文件和合并产物只能选一套 |
| [Java](java.md) | 保留 base、shared、queryapp 等包层级 | 将生成根目录作为源码目录。不同模块都定义 User 时不要用同一个 package 覆盖包名 |
| [Kotlin](kotlin.md) | 每个模型有自己的 .kt 文件 | 用 package_prefix 保留模块边界，编译时把所依赖的公共模型一起加入 |
| [Android](others.md) | 默认模型位于 prx 下，保留模块大小写 | 例如 prx.Orders.User 与 prx.Common.User，使用与生成模式匹配的编解码库 |
| [Python](python.md) | 原生布局按模块建包，flat 按文件组织 | 原生布局可处理单文件内同名类型，flat 需要不同文件名和可区分的导出名 |
| [Node.js](nodejs.md) | runtime=tars 的依赖生成 Tars.js，客户端生成 Proxy.js | 依赖与代理放在同一目录，统一 long_type |
| [TypeScript](typescript.md) | 同上，生成 .ts，类型按模块导出 | 将依赖和代理一起交给 TypeScript 编译器 |
| [Rust](rust.md) | 每个文件作为一个同级 Rust 模块，内部再按 IDL 模块分组 | 按定义文件导入类型，间接依赖也要声明 mod |
| [C#](others.md) | 同命名空间可分文件编译，也可使用下文合并方式 | 每个命名空间保留一份 TarsCodec.cs，以及所需的 Prx 和 Servant |
| [PHP](php.md) | 单文件模式按模块目录和文件名组织 | 先加载公共模型再创建依赖它的对象，使用 phptars，避免重复 require |
| [C](others.md) | 同时生成所有依赖的 .h 和 .c | 同名枚举成员用完整名称，建议开启 enum_prefix |
| [Swift](others.md) | Codable 模型统一使用 models_only,namespaced | 模型名加模块前缀，接口不会生成代理 |
| [Objective-C](others.md) | models_only 按模块名和文件名生成 .h/.m | 将所有 .m 加入启用 ARC 的 Foundation 目标，依赖头文件要在搜索路径内 |

## C++ 与 Java 一起生成

```sh
tarsc -I idl/common -I idl/service -o cpp:gen/query/cpp -o java:gen/query/java --manifest_out=gen/query/files.json idl/common/Base.tars idl/common/User.tars idl/service/Query.tars
```

打开 gen/query/files.json，确认 files 包含本次生成的 C++ 和 Java 相对路径。清单本身不在列表中。在 cpp 目录检查 Base.h、User.h 和 Query.h，在 java 目录检查 base、shared 和 queryapp 三个包。`-I` 决定查找范围，显式传入的文件决定哪些依赖也会生成代码。构建系统只重建 Query 时，可单独生成它并记录依赖：

```sh
tarsc -I idl/common --cpp_out=gen/query/cpp --dependency_out=gen/query/query.d idl/service/Query.tars
```

打开 query.d，应同时看到 Query、User 和 Base。公共字段修改后，除了重新编译 Query，还应重新生成发生变化的公共类型。参见 [Makefile 示例](examples.md)。

## Go 必须设置正确的导入前缀

假设项目 go.mod 声明 `module example.com/hello`，已引入 TarsGo 或按[独立工程](getting-started.md)在 go.mod 中设置了本地 replace。将 idl 目录复制到模块根目录，并从那里执行：

```sh
tarsc -I idl/common --go_out=gen/go --go_opt=module=example.com/hello/gen/go idl/common/Base.tars idl/common/User.tars idl/service/Query.tars
go build -mod=mod ./gen/go/...
go test -mod=mod ./gen/go/...
```

首次编译时 `-mod=mod` 允许 Go 补齐 go.mod 和 go.sum。仅设置 replace 时也可这样运行。检查依赖变化后提交两个文件。在依赖已完整的工程或只读 CI 中，使用 `go test -mod=readonly ./gen/go/...`。

检查 `gen/go/queryapp/Query.go` 中对 `example.com/hello/gen/go/shared` 的导入，以及 `shared/User.go` 对 `example.com/hello/gen/go/base` 的导入。实际前缀为 **go.mod 模块名 + 生成目录相对模块根的路径**。若生成目录本身就是模块根，则仅填模块名。

遗漏前缀时生成过程仍可能成功，但 go test 会报 `package shared is not in std`。兼容入口写法不同，`-module` 只填模块名，`-outdir` 由工具追加。详见 [Go 使用指南](go.md)。

## C# 共享类型和代理

在当前源码版中，三个模块可以一起生成。把以下命令输出目录中的所有 .cs 文件加入同一个工程。

```sh
tarsc -I idl/common -I idl/service --csharp_out=gen/query/cs idl/common/Base.tars idl/common/User.tars idl/service/Query.tars
```

在 QueryApp.QueryPrx 调用 `find(7L, out var user)`，返回业务码成功后从 `user.Meta.TraceId` 读取公共字段。服务端实现 `QueryApp.QueryServant` 的 `find(long id, out Shared.User user)`，给 user 和其中的 Base.Meta 赋值。每个命名空间都有自己的 TarsCodec.cs，保留全部文件，并用同一版本重生成所有模块。旧生成器若报 CS0246，先检查输入文件是否齐全，再核对生成的类型是否带 `global::Shared.` 前缀。

公共模块声明枚举后可写 `1 optional Shared::State state = Shared::State::CLOSED;`。即使当前模块也有 State，也要写出目标模块。代理调用和 out 参数见 [C# 示例](others.md)。

## Python 多包导入

先安装 [TarsPython](python.md)。将下面的代码保存为 check_query.py，和 idl 目录同级。这个例子不需要启动服务，先检查代理方法是否存在，再用二进制往返验证嵌套对象的包和字段。

```python
from QueryApp.Query import QueryProxy
from Shared.User import User
from Base.Base import Meta

assert callable(QueryProxy.find)
user = User()
user.id = 42
user.meta.traceId = "trace-001"
copy = User()
copy.fromBuffer(user.toBuffer())
assert type(copy.meta) is Meta
print(copy.id, copy.meta.traceId)
```

```sh
tarsc -I idl/common --python_out=gen/query/python idl/common/Base.tars idl/common/User.tars idl/service/Query.tars
PYTHONPATH=gen/query/python python3 check_query.py
```

预期输出 `42 trace-001`。原生模式保留模块名的大小写。PYTHONPATH 指向 Base、Shared、QueryApp 的共同父目录。若找不到 Base.Base，先确认生成了 Base/Base.py，再检查是否把 PYTHONPATH 设到了包内。

## 一个模块分成多个文件

以下示例使用当前源码编译的 tarsc。从本页目录执行生成命令，每种方式使用独立输出目录。[App.tars](idl/modules/App.tars) 定义 App::State 和 App::Job，[Service.tars](idl/modules/Service.tars) 引入 App.tars，继续在 App 中定义 Batch 和 Service。Batch.jobs 是 `vector<Job>`，next 返回 State，并通过 out 返回 Job。文件名影响 include 和部分目标文件名，两个文件的类型都属于 App。

| 接入方式 | 生成和引用方法 |
| --- | --- |
| Rust 分文件 | 每个 .rs 文件声明一个同级模块。两个文件内部各有一个 app |
| Swift 分文件 | 统一使用下文的 namespaced 选项。每个源文件有自己的模型文件 |
| Go、C#、PHP、Objective-C 共用一份输入 | 先合并，再生成。适合希望按模块交付、避免多个文件重复生成辅助代码的工程 |

### Rust 保留两个源文件

在已配置 [Cargo 依赖](rust.md) 的项目根目录放好 idl 目录。执行下面的命令，把紧随其后的代码保存到 src/main.rs，运行 `cargo run --quiet`。

```sh
tarsc --rust_out=src/generated idl/modules/App.tars idl/modules/Service.tars
```

```rust
#[path = "generated/App.rs"] mod app;
#[path = "generated/Service.rs"] mod service;

use app::app::{Job, State};
use service::app::Batch;

fn main() {
    let mut batch = Batch::default();
    batch.jobs.push(Job { id: 42, state: State::CLOSED });
    println!("{} {}", batch.jobs[0].id, batch.jobs[0].state.0);
}
```

输出 `42 20`。service::app 中的代理为 ServiceProxy，方法签名使用 app::app 中的类型。若编译器提示找不到 super::app，请确认两个文件按上述名称挂在同一父模块下。不要把两个生成文件直接拼接到一起。

### 合并后生成

```sh
tarsc merge --out=All.tars idl/modules/Service.tars
tarsc --go_out=gen/merged/go --csharp_out=gen/merged/cs --php_out=gen/merged/php --objc_out=models_only:gen/merged/objc --swift_out=models_only:gen/merged/swift All.tars
```

All.tars 保留两个 `module App` 块。当前源码生成的 app/All.go、App/All.cs、App/All.php、AppAll.h 和 App/AppTypes.swift 都包含 Job 和 Batch。C# 还要加入同目录的代理、服务端和编解码文件。Swift 与 Objective-C 此处只输出模型。不要再把原始两份 IDL 的生成物加入同一构建目标，否则可能重复声明。若两个块都定义了 App::Job，应消除重复定义。旧版生成器可能只保留最后一块，升级后从空目录重新生成并编译。

## 两个模块有同名类型

[Common.tars](idl/modules/Common.tars) 的 User 只有 id，[Orders.tars](idl/modules/Orders.tars) 的 User 只有 name。Orders::Pair 中 local 用本地 User，external 和 reviewers 则显式写 Common::User。两个 State 都有 READY，Pair.current 的默认值是 Orders::State::READY（20），Pair.other 的默认值是 Common::State::READY（21）。仅检查类名或字段名无法发现绑定错误。如果还要把枚举成员作为公共常量发布，参见[跨模块枚举常量](defaults.md)。

```sh
tarsc --python_out=gen/pair idl/modules/Common.tars idl/modules/Orders.tars
```

将下面的代码保存为 check_pair.py，执行 `PYTHONPATH=gen/pair python3 check_pair.py`，应输出 `Lin 7 20 21`。

```python
from Common.Common import User as CommonUser
from Orders.Orders import Pair, User as LocalUser

pair = Pair()
assert type(pair.local) is LocalUser
assert type(pair.external) is CommonUser
pair.local.name = "Lin"
pair.external.id = 7
print(pair.local.name, pair.external.id, pair.current, pair.other)
```

### 一个文件内有多个模块

若上游把 Orders.tars 和依赖合并成 Both.tars 交付，两个模块的名字不变。用 Python 原生布局生成 Both.tars 后，导入路径变为 `from Common.Both import User as CommonUser` 和 `from Orders.Both import Pair`。同一文件中的两个模块会各自生成 Both.py，分别位于 Common 和 Orders 包内。不要改用 flat 把两份 User 和 State 都导出到一个 Both.py，当前源码会报告 `both export`。需要 flat 时保留两个独立源文件，并在同一包下生成。

### Swift 在同一应用中使用多组模型

多个团队独立生成模型时，建议统一使用当前源码的 `models_only,namespaced`。先创建空输出目录或使用新路径。将下方 Swift 代码保存为 main.swift，再执行命令。

```swift
import Foundation

var pair = Orders_Pair()
pair.local.name = "Lin"
pair.external.id = 7
pair.reviewers = [pair.external]
let data = try JSONEncoder().encode(pair)
let copy = try JSONDecoder().decode(Orders_Pair.self, from: data)
var batch = App_Batch()
batch.jobs = [App_Job(id: 42)]
print(copy.local.name, copy.reviewers?.first?.id ?? -1, batch.jobs[0].id)
```

```sh
tarsc --swift_out=models_only,namespaced:gen/models idl/modules/App.tars idl/modules/Service.tars idl/modules/Common.tars idl/modules/Orders.tars
swiftc gen/models/*/*.swift main.swift -o read-pair
./read-pair
```

输出 `Lin 7 42`。类型名是 `模块名_类型名`，例如 Common_User 和 Orders_User，路径是 `模块名/模块名_文件名Types.swift`，例如 App/App_ServiceTypes.swift。只含接口的块没有模型文件。Swift 可选字段的 JSON 缺省行为见 [Codable 示例](others.md)。

单一工程沿用 models_only 时，普通类型保留短名。这里 Common 定义 User，Orders 引入 Common 后自己的同名类型会生成 Orders_User。同一模块在依赖里出现时，后续模型文件名会附加源文件名。例如本页的 App.tars 和 Service.tars 分别生成 App/AppTypes.swift 和 App/App_ServiceTypes.swift。没有 include 关系的独立文件无法靠这种方式消除同名类型冲突。若两个文件需要写到同一路径，批量生成可能报输出冲突。分批生成的保护范围见本页末尾。切换到 namespaced 时请同步修改调用代码、清理旧文件，并为全部依赖使用相同选项。

## 从模型走到真实 RPC

将 [App.tars](idl/modules/App.tars) 和 [Service.tars](idl/modules/Service.tars) 保留在 idl/modules 下。在空的工作目录准备以下文件。

- 复制 demo/modules 目录，保留[服务入口](demo/modules/server.go)、 [server.conf](demo/modules/server.conf)、[Go 客户端](demo/modules/client.go)和 [Rust 客户端](demo/modules/client.rs)。
- 按[独立 Go 工程](getting-started.md)准备 go.mod，模块名为 `example.com/hello`，引入 TarsGo。只运行 Go 时不需要 Cargo。
- 使用 Rust 客户端时，按 [Rust 指南](rust.md)配置 Cargo.toml。也可以复制 [Cargo.toml.in](demo/Cargo.toml.in) 为 Cargo.toml，将所有 `@RUST@` 替换为本地 TarsRust 工作区路径。

终端一执行以下命令。服务注册为 TestApp.HelloServer.JobObj，使用本机 10000 和 10002 端口。请先停止 Hello 示例。

```sh
tarsc --go_out=gen/rpc idl/modules/App.tars idl/modules/Service.tars
go build -mod=mod -o job-server demo/modules/server.go
./job-server --config=demo/modules/server.conf
```

等服务启动后，在同目录的终端二执行 Go 客户端。

```sh
go run -mod=mod demo/modules/client.go
```

也可以用 Rust 调同一个 Go 服务。以下命令会写入 src/main.rs，请在独立示例工程中执行。

```sh
tarsc --rust_out=src/generated idl/modules/App.tars idl/modules/Service.tars
cp demo/modules/client.rs src/main.rs
cargo run --quiet
```

两个客户端都应输出 `20 42 20`。输入为 OPEN（10），第一个 20 是 next 的返回值 CLOSED，42 和最后一个 20 分别是 out 参数 Job 的 id 和 state。Go 传入 `&job`，Rust 用 `let (state, job) = ...` 接收返回值。要分清返回值和输出字段，可以保留 `job.State = CLOSED` 的赋值效果，只把服务端的 `return job.State, nil` 改成 `return app.State_OPEN, nil`，重启前重新编译。此时两个客户端应输出 `10 42 20`。恢复原代码再继续。调用结束后用 Ctrl+C 停止服务。

联调时可以把服务端创建 Job 的 `Id: 42` 改为 `Id: 73`，停止旧进程，重新构建并启动服务。两个客户端无需修改，都应输出 `20 73 20`。若仍返回 42，检查 10000 端口上的进程和服务地址。停服后重新执行客户端应报告连接或调用错误。

## 第三个模块引用已拆分的类型

[Client.tars](idl/modules/Client.tars) 只引入 Service，读取 App::Job 和 App::Batch。[Gateway.tars](idl/modules/Gateway.tars) 同时引入 App、Service 和 Client。这里既有间接依赖，又有多条路径通向同一文件。

```text
Gateway ──→ Client ──→ Service ──→ App
   ├──────────────────→ Service
   └─────────────────────────────→ App
```

在配置过 Cargo 的工程中生成四个文件。即使入口只引用了间接依赖，构建目标仍需要实际定义这些类型的文件。

```sh
tarsc --rust_out=src/graph idl/modules/App.tars idl/modules/Service.tars idl/modules/Client.tars idl/modules/Gateway.tars
```

将下面代码保存为 src/main.rs，执行 `cargo run --quiet`，输出 `42 1`。

```rust
#[path = "graph/App.rs"] mod app;
#[path = "graph/Service.rs"] mod service;
#[path = "graph/Client.rs"] mod client;
#[path = "graph/Gateway.rs"] mod gateway;

fn main() {
    let mut queue = gateway::gateway::Queue::default();
    let job = app::app::Job { id: 42, state: app::app::State::OPEN };
    queue.snapshot.current = job.clone();
    queue.snapshot.pending.jobs.push(job);
    println!("{} {}", queue.snapshot.current.id, queue.snapshot.pending.jobs.len());
}
```

不要从 service::app 导入 Job。它定义在 app::app 中，Batch 才定义在 service::app 中。若旧产物报告 E0603 或 E0425，请用当前源码重生成整组文件。只给入口再加一个 include 无法修复旧代码的路径错误。

## C 与 Objective-C 的跨模块模型

在本页目录生成公共类型与订单模型。

```sh
tarsc --c_out=enum_prefix:gen/c-pair --objc_out=models_only:gen/objc-pair idl/modules/Common.tars idl/modules/Orders.tars
```

- C 工程同时编译 Common.c、Orders.c，包含 Orders.h，并按 [C 环境说明](others.md)链接 TUP C。用 `Orders_Pair_new()` 创建对象后，current 是 `Orders_State_READY`（20），other 是 `Common_State_READY`（21）。使用结束调用 `Orders_Pair_del(&pair)`。建议新项目对全部依赖统一开启 enum_prefix。默认模式也提供完整名称，并为同一编译单元中首先声明的成员保留短名。短名 READY 依赖头文件顺序，不能用于区分模块。
- Objective-C 工程启用 ARC，链接 Foundation，编译 CommonCommon.m 和 OrdersOrders.m。包含 OrdersOrders.h 即可访问 CommonUser 和 CommonState。`[OrdersPair new]` 会创建本地和外部 User 对象。合并成 Both.tars 后请改用 CommonBoth.m、OrdersBoth.m 和 OrdersBoth.h。

## Node.js 与 TypeScript 公共类型

使用 runtime=tars 模式时，先为被引用文件生成类型模块，再单独为接口生成代理。若提示找不到 BaseTars，检查是否把全部输入都用 client=true 生成了 Proxy 文件。两次命令应使用相同的输出目录和 long_type。完整命令见[订单示例](orders.md)。

## Java 与 Kotlin 共用一个模块的常量

[Model.tars](idl/modules/store/Model.tars) 定义 Store::Item 和 PER_PAGE，[Page.tars](idl/modules/store/Page.tars) 继续声明 Store，增加 STATUS 和 Page。Page.count 引用 PER_PAGE 作为默认值。用当前源码版一次传入两个文件。

```sh
tarsc --java_out=gen/store/java --kotlin_out=gen/store/kotlin idl/modules/store/Model.tars idl/modules/store/Page.tars
```

| 使用方 | 读取分页大小和状态码 | 预期值 |
| --- | --- | --- |
| Java | `store.StoreConst.PER_PAGE` 和 `store.StoreConst.STATUS` | 10 和 21 |
| Kotlin | `store.StoreConsts.PER_PAGE` 和 `store.StoreConsts.STATUS` | 10 和 21 |

每个模块只有一份常量文件。编译器汇总显式输入中的常量，先 merge 再生成也会合并同一模块的多个声明块。仅 include 的文件用于解析，未列入输入的常量不会自动发布。编译应用时按 [Java](java.md) 或 [Kotlin](kotlin.md) 的步骤加入对应源码目录和 SDK。

**命名时留出生成器使用的类名。** 在同一目标包中，Store 模块有常量时，Java 需要 StoreConst，Kotlin 需要 StoreConsts。接口 Foo 的客户端会生成 FooPrx、FooPrxProxy、FooPrxCallback，服务端会生成 FooServant、FooServantDispatcher。如果业务模型恰好也叫 FooPrx，合并 IDL 仍会冲突。优先改用业务名称，例如 FooRequest，或将独立模块放到不同包。只改源文件名不会改变类名。

增量构建时始终把贡献常量的文件一起传入。若只传一部分，写入已有其他来源标记的常量文件会报 `conflicting outputs`。增删来源文件时，在新目录完整生成再切换。必须分批构建或使用旧版编译器时，把同一模块的常量集中到一个文件的同一个 module 块中。

## 不同目录都有 Types.tars 时怎样交付

[Entry.tars](idl/modules/Entry.tars) 使用两个带目录的 include，分别引用 [Account::User](idl/modules/account/Types.tars) 和 [Sales::Item](idl/modules/order/Types.tars)。两者虽然同名为 Types.tars，但属于不同模块。以下命令同时演示从源码生成和只交付描述文件两条路径。

```sh
tarsc -I idl/modules --python_out=gen/source --descriptor_set_out=entry.json --include_imports idl/modules/account/Types.tars idl/modules/order/Types.tars idl/modules/Entry.tars
tarsc --descriptor_set_in=entry.json --python_out=gen/replay
```

检查 entry.json 中的 `file[].name`，应有 `account/Types.tars`、`order/Types.tars` 和 `Entry.tars`。在已安装 Python SDK 的环境中运行下列命令，再把 gen/replay 换成 gen/source，两次都应输出 `73 tea`。

```sh
PYTHONPATH=gen/replay python3 -c 'from Entry.Entry import Line; x = Line(); x.buyer.id = 73; x.item.name = "tea"; print(x.buyer.id, x.item.name)'
```

多个团队分开发布时，参见[合并描述与按需生成](advanced.md)。发布时固定公共根目录和 include 写法。当前源码版遇到重复逻辑名会尝试补上父目录，但输入集合变化可能改变自动推导的名字。指定描述文件中的部分输入时使用完整逻辑名。收到含重复文件名的旧描述文件，应从源 IDL 重新导出。使用按文件名平铺的后端时仍应给源文件取不同名字，避免两个 Types.h 或 TypesTars.js 写到同一路径。

### 只生成下游也会遇到同名依赖

假设账户和订单团队已分别交付头文件，消费方仅生成 Entry。两个 include 虽能精确定位 IDL，生成代码却都要引用 Types.h。调换头文件搜索顺序只会改变先找到哪一份。当前源码版检查本次所选入口及其直接和传递依赖，忽略文件主名的大小写。即使两个入口各自只引入一份 Types.tars，一起生成也会检查冲突。C、C++、Rust、Python 的 layout=flat 和 Node.js/TypeScript 的 runtime=tars 遇到这种歧义会报 conflicting outputs。通过 JSON 选择入口时也一样。

1. 发布前把文件改成 AccountTypes.tars 和 OrderTypes.tars，保留模块和类型名。同步修改所有 include、团队清单和消费方选择的逻辑名。
2. 在空目录重新导出描述、生成所有依赖和入口。同步更新业务导入，移除旧的 Types.h 搜索路径。只换输出目录不能修复生成的扁平导入。
3. 如果只能使用旧 SDK，Python 可采用上面的按模块建包方式。C/C++ 手写代码可显式包含不同目录下的两个头文件，前提是模块、符号和保护宏均不冲突。旧版同名头可能共享保护宏，需验证两种包含顺序。这个办法不能改变 Entry 自动生成的导入路径。

## 合并、声明顺序与搜索路径

以 Query 为例，执行下列命令后，QueryAll.tars 中应按依赖顺序包含 Base、Shared、QueryApp。

```sh
tarsc merge -I idl/common --out=QueryAll.tars idl/service/Query.tars
```

生成与合并时使用相同顺序的 -I 和相同的入口文件。当前源码版始终读取显式传入的磁盘主文件，merge 也一样。例如工作目录和 v1 都有 Types.tars，传入 -I v1 和主文件 Types.tars 时读取工作目录的文件。对 #include 而言，显式搜索目录优先于自动加入的输入目录。若 common/Base.tars 的 CODE 为 99，接口同目录的 Base.tars 为 21，写 `#include "Base.tars"` 并将 common 放在首位会选中 99。省略该目录可能得到 21。普通生成遇到同目录文件被遮蔽时会给出警告，可用 `--fatal_warnings` 阻止构建。多版本项目宜使用 [虚拟路径](advanced.md)，例如 `#include "shared/Base.tars"` 配合 `-I shared=idl/common`。

单文件包含多个模块时，建议公共定义写在前面。当前源码版的 C++ 和 runtime=tars 的 Node.js、TypeScript 会先输出枚举，因此 Policy 写在 Common 前面时也能用 `Common::State::READY` 初始化常量和字段。这个保证限于枚举，按值嵌套的结构体仍建议先声明被依赖类型。TypeScript 编译后还要实际加载模块，检查 [Policy](idl/modules/Policy.tars) 中 LOCAL 为 20、EXTERNAL 和 Options.initial 为 21。

## 用 Make 追踪多个头文件

[Service](idl/build/Service.tars) 引用 [App](idl/build/App.tars)，Invoice 的 charge 字段又依赖 [Rates](idl/build/Rates.tars)。依赖文件只告诉 Make 哪些输入变化需要重建。即使里面出现了 Rates.tars，仍需安排生成 Rates.h。以下两种方式任选其一，命令行以 Tab 开头。

### 一个工程生成全部头文件

从本页目录运行 `make -f Makefile.modules`。修改 Rates.tars 后单独执行 `make -f Makefile.modules gen/headers/Service.h` 也会重建。将下面内容保存为 Makefile.modules。

```makefile
TARSC ?= tarsc
sources := idl/build/Rates.tars idl/build/App.tars idl/build/Service.tars
headers := gen/headers/Rates.h gen/headers/App.h gen/headers/Service.h
.PHONY: all
all: $(headers)
dep := gen/headers/modules.d
include $(dep)
$(headers) $(dep): $(sources)
	$(TARSC) --cpp_out=gen/headers --dependency_out=$(dep) $(sources)
```

当前源码版的 modules.d 将三个头文件都列为目标。首次构建或丢失依赖文件时，GNU Make 会先重建再读取它。删除单个头文件后执行 all 也会补齐。示例使用串行 Make。并行构建用 GNU Make 4.3 及以上的分组目标 `$(headers) $(dep) &: $(sources)`，或让一个任务独占生成目录。删除或改名时更新文件列表并移走旧的 .d 文件。

### 公共团队独立交付 Rates

下面模拟两条发布流水线。保存为 Makefile.split，执行 `make -f Makefile.split`。公共团队交付 Rates.tars 和同版本的 Rates.h。业务团队用 -I 读取公共 IDL，只生成自己的两个头文件。消费预编译 SDK 时，可将第一条生成规则替换为项目获取固定版本公共头文件的步骤。

```makefile
TARSC ?= tarsc
business := idl/build/App.tars idl/build/Service.tars
.PHONY: all
all: gen/business/Service.h gen/business/App.h
gen/public/Rates.h: idl/build/Rates.tars
	$(TARSC) --cpp_out=gen/public $<
gen/business/Service.h gen/business/App.h: $(business) gen/public/Rates.h
	$(TARSC) -I idl/build --cpp_out=gen/business $(business)
```

按 [C++ 环境说明](cpp.md)配置 TarsCpp 后，用一个源文件包含 `#include "Service.h"` 并声明 `Billing::Invoice invoice;`。第一种方式加 `-Igen/headers`，第二种加 `-Igen/business -Igen/public`。漏掉公共目录会报找不到 Rates.h。

## 增量生成与多人协作

假设 account/Types.tars 和 order/Types.tars 都声明 module App。即使 First 和 Second 两个结构体名称不同，仍可能写入同一个 app/Types.go、App/Types.py 或 App/App_TypesTypes.swift。Swift 的 namespaced 选项区分模块，同一模块仍需区分源文件名。

1. 首选把两个源文件改名为 AccountTypes.tars 和 OrderTypes.tars，更新 include 和业务导入路径。不能改名时使用独立的生成根目录，并确认构建系统能区分两个包或编译单元。**分两次执行命令但共用同一个输出目录仍有覆盖风险。**
2. 当前源码对本页的 Go 原生、Android、Python、Swift 模型、C、C++、Objective-C 模型、C#、PHP 单文件、Rust 及 Node.js/TypeScript 的 runtime=tars 单来源产物写入来源标记。分批生成时若目标已有不同标记，会报 conflicting outputs。检查 IDL 路径和输出目录，不要直接删除另一个团队的产物。同一来源的内容更新可以正常覆盖。
3. 来源标记包含生成语言和输入相对于输出根目录的路径摘要。即使输入相同，C 和 C++ 的 App.h 也不能共享目录，分别指定 gen/c 和 gen/cpp。旧版标记仅有路径摘要，升级时还会检查 C 和 C++ 头部的生成器注释。移动目录层级或切换生成模式后，建议换空目录整批重建。未标记的旧文件、共享辅助文件、压缩包、其他后端及手写文件不能依赖这项保护。避免并发写入同一目录。
4. 公共 IDL 由一个团队发布并锁定版本。比如修改 App.tars 后，重新生成 App、Service、Client 和 Gateway，重编译引用方。用 manifest 核对生成文件集合，用 dependency_out 记录输入依赖。删除或改名不会自动清除旧产物，建议在空目录生成并通过构建后再替换旧目录。
