# Rust 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 Cargo 和 TarsRust。先在现有 crate 中检查类型和异步接口，或按下文从空 crate 运行两端。

## 在已有项目中生成代码

在 Cargo.toml 中按项目版本加入 `async-trait`、`tars-core`、`tars-protocol`、`tars-rpc` 和 `tars-transport`。

```sh
tarsc --rust_out=src/generated Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
src/generated/Hello.rs
```

输出 `src/generated/Hello.rs`。带缩写和数字的文件请按[跨语言命名规范](naming.md#rust-文件怎样挂载)读取文件头的模块名。文件名保留输入大小写，内部模块 `TestApp` 转为 `test_app`。下面是库模块片段，保存在 `src/lib.rs`。二进制项目请使用[带 Tokio main 的客户端](demo/client.rs)或[服务端](demo/server.rs)，并按下节同时生成两个 IDL。

```rust
#[path = "generated/Hello.rs"]
mod hello;

use hello::test_app::{Hello, HelloProxy, User};
use tars_core::{Context, Result};

pub async fn request(proxy: &HelloProxy) -> Result<String> {
    let user = User { no: 1, name: "Tars".into() };
    proxy.hello(Context::new(), user.no, user.name).await
}

struct HelloImpl;

#[async_trait::async_trait]
impl Hello for HelloImpl {
    async fn hello(&self, _ctx: &Context, _no: i32, name: String) -> Result<String> {
        Ok(format!("Hello, {name}"))
    }
}
```

运行 `cargo check`。[完整客户端](demo/client.rs)用 `Context::with_timeout(std::time::Duration::from_secs(5))` 为 hello 设置单次超时，通过 `.await?` 向上返回通信错误，后续独立调用另建 Context。客户端用 `HelloProxy::new(proxy)` 包装运行时的 `Arc<ServantProxy>`。服务端将 `HelloServant::new(HelloImpl)` 接入分发流程。注意代理接收 Context 所有权，服务实现接收引用。User 实现了 TarsEncode 和 TarsDecode，可用于二进制读写。

## 从空 crate 运行

在新目录放入 [Hello.tars](Hello.tars)、[UserService.tars](UserService.tars) 和 [Cargo.toml.in](demo/Cargo.toml.in)。将模板改名为 Cargo.toml，把 @RUST@ 换成 TarsRust 源码根目录的绝对路径。将 [client.rs](demo/client.rs) 另存为 `src/bin/client.rs`，将 [server.rs](demo/server.rs) 另存为 `src/bin/server.rs`。由于两个入口均在 bin 目录，生成物也放在它们旁边。

```sh
tarsc --rust_out=src/bin/generated Hello.tars UserService.tars
cargo check --bins
cargo run --bin server
```

在另一终端执行 `cargo run --bin client`。若已有 Go 服务占用相同端口，直接运行 client。`get_user` 的结果是 `Result<(i32, UserInfo)>`，先用 `await?` 处理调用错误，再检查元组中的业务码。首次成功后保留 Cargo.lock，在 CI 中用 `cargo build --locked`。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/client.rs) | `bash demo/run.sh server` | `bash demo/run.sh rust` | Hello, Tars 42 |
| 验证[服务端](demo/server.rs) | `bash demo/run.sh rust-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 升级时检查枚举默认值

当前源码生成的枚举是 i32 包装类型，`Default::default()` 的数值是 0。以前生成的代码使用第一个声明的成员。若 `enum Status { OPEN = 10, CLOSED = 20 };` 用在 `1 optional Status status;` 中，旧数据没有 tag 1 时，新版会从原来的 10 变为 0。调整声明顺序不会改变新版的缺省数字。

升级前查找没有显式默认值的枚举字段，核对旧业务含义。如果缺失就表示已打开，写 `1 optional Status status = OPEN;`，在新旧客户端分别读取缺失、显式 0 和未知值 77。仅调整 IDL 字段不会改变独立调用 `Status::default()` 的结果。业务代码需要 OPEN 时可直接用 `Status::OPEN`。跨语言发布见[接口演进](evolution.md)。

## 自动生成

需要每次构建跟随 IDL 更新时，参考 [Cargo 构建脚本与模块引入](../tarsrust/tarsc.md)，将生成物放入 OUT_DIR。示例构建脚本要求文件名使用 snake_case，请先将输入改名为 `hello.tars`，同步修改模块路径。交叉编译时用构建机可执行的 tarsc。参见 [Rust 服务示例](../../hello-world/tarsrust.md)。

通信错误走 Result 的 Err 分支。使用 `?` 向上传递时，为日志保留调用对象和方法。只有 Ok 才能解包业务码，业务码为 0 才使用 out。每次调用单独设置超时。任务取消或超时都不能证明对端没有执行写操作。

## 服务端拒绝请求时

[完整客户端](demo/client.rs)在 await 后通过 map_err 记录方法名，用 ? 把原始错误传给调用方。收到 Ok 后才判断业务码，失败时不消费返回的用户对象。更多排查步骤见[调用异常](faq.md)。

## 多文件工程

把每个生成文件声明为同级 Rust 模块，模块名按 IDL 文件名转为 snake_case。文件内部再按 IDL module 分组。一个 App 拆成 App.tars 和 Service.tars 时，从定义它的文件导入 Job，使用另一文件的 Batch 或 ServiceProxy。第三个文件使用 App::Job 时，仍然从定义文件 app::app 取类型。传递依赖和直接依赖同时出现时也遵循该规则。完整的 Cargo 入口、四文件示例和连接 Go 服务的命令见[多文件示例](multi-file.md)。

## 接入共享 IDL

按生成文件头标出的模块名挂载所有依赖。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
