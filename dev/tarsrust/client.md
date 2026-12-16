# Rust 客户端开发

启动 [Hello World](../../hello-world/tarsrust.md) 服务后，把以下内容保存到[独立工程](tarsrust.md)的 `src/bin/call.rs`，先创建 `src/bin` 目录。

```rust
#[path = "../hello.rs"]
mod hello;

use hello::test_app::HelloProxy;
use std::time::Duration;
use tars_core::{Context, Result};
use tars_rpc::Communicator;

#[tokio::main]
async fn main() -> Result<()> {
    let comm = Communicator::new();
    let proxy = comm.string_to_proxy(
        "Test.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10987",
    )?;
    proxy.set_timeout(3000);
    let client = HelloProxy::new(proxy);
    let ctx = Context::with_timeout(Duration::from_millis(1500));
    let reply = client.hello(ctx.clone(), 1, "alice".to_string()).await?;
    println!("{reply} {:?}", ctx.res_status());
    client.hello_oneway(Context::new(), 99, "oneway".to_string()).await?;
    Ok(())
}
```

在独立工程执行 `cargo run --bin call`。连接原始示例服务时应看到 `hello#1 alice` 和状态字段 `x-server`。若启动的是自定义服务，则会收到中文问候。工程有两个二进制目标后，启动自定义服务请用 `cargo run --bin greeting`。

## 如何选择调用方式

- `hello(...).await?` 等待响应。保留 `ctx.clone()` 对应的原始上下文，可在完成后读取 `server_ip()`、`server_port()` 和 `res_status()`。
- `hello_oneway(...).await?` 不返回服务端业务结果。需要确认业务处理成功时使用普通调用。
- `set_timeout(3000)` 设置代理超时，单位为毫秒。`Context::with_timeout` 为单次请求设定时间预算。每次请求创建新上下文，避免混用响应信息。

停止服务后重新调用，观察进程返回的错误。对于可能已经到达服务端的写请求，应先判断幂等性，再决定是否重试。[服务发现](config.md)可以将端点选择从调用代码中移出。
