# 创建独立的 Rust 服务工程

先跑通 [Hello World](../../hello-world/tarsrust.md)，停止原服务。下面在 TarsRust 根目录创建独立的 Cargo 工程，复用示例的生成接口，保持上游源码不变。

## 创建项目

使用 Bash 或 Zsh，确认当前目录包含 `examples/hello-rs`。下面创建的临时目录用于练习，正式开发时可换成自己的项目目录。

```sh
sdk="$PWD"
work=$(mktemp -d)
cargo new --edition 2021 --bin "$work/greeting"
cd "$work/greeting"
cat >> Cargo.toml <<EOF
tars-core = { path = "$sdk/tars-core" }
tars-protocol = { path = "$sdk/tars-protocol" }
tars-rpc = { path = "$sdk/tars-rpc" }
tars-transport = { path = "$sdk/tars-transport" }
async-trait = "0.1"
tokio = { version = "1", features = ["full"] }
EOF
cp "$sdk/examples/hello-rs/src/hello.rs" src/hello.rs
pwd
```

`cargo new` 创建的清单以 `[dependencies]` 结尾，以上命令向该节追加本地依赖。路径指向同一份 SDK 检出目录。记录最后输出的项目路径。

## 编写服务

将 `src/main.rs` 替换为以下完整代码。接口来自 `hello.rs` 中的 `test_app` 模块，业务逻辑在 `Greeting` 中。

```rust
mod hello;

use async_trait::async_trait;
use hello::test_app::{Hello, HelloServant};
use tars_core::{Context, Result};
use tars_rpc::Application;

struct Greeting;

#[async_trait]
impl Hello for Greeting {
    async fn hello(&self, ctx: &Context, no: i32, name: String) -> Result<String> {
        ctx.set_res_status_value("x-server", "greeting");
        Ok(format!("欢迎你，{name}！编号 {no}"))
    }
}

#[tokio::main]
async fn main() -> Result<()> {
    let app = Application::new();
    app.add_servant(
        "Test.HelloServer.HelloObj",
        HelloServant::new(Greeting),
        "127.0.0.1:10987",
    )?;
    app.run().await?;
    Ok(())
}
```

执行 `cargo run`。首次构建会生成新工程自己的 `Cargo.lock`。保持服务运行，在另一终端从 TarsRust 根目录执行 `cargo run --locked -p hello-rs --bin hello-client`。第一条响应应包含 `欢迎你，alice！编号 1`，状态中的 `x-server` 应为 `greeting`。

若业务需要增加参数，请从 [IDL 和构建脚本](tarsc.md)入手，避免手工修改 `hello.rs`。
