# Rust 服务端开发

结合[独立工程](tarsrust.md)和 [hello_server.rs](https://github.com/TarsCloud/TarsRust/blob/main/examples/hello-rs/src/bin/hello_server.rs) 阅读服务启动流程。

## 从接口到监听地址

1. 实现生成的 `Hello` trait。`hello` 接收 `&Context`、`i32` 和 `String`，返回 `Result<String>`。使用 `#[async_trait]` 与生成接口保持一致。
2. 用 `HelloServant::new(HelloImpl)` 包装实现。生成的分发代码负责解码参数、调用方法并编码结果。
3. 在运行 Tokio 的入口中创建 `Application`，注册对象后调用 `app.run().await?`。不要在异步处理函数中用同步休眠模拟耗时任务。

以下为启动逻辑片段，`HelloImpl` 是示例定义的业务类型。

```rust
let obj = "Test.HelloServer.HelloObj";
let app = Application::from_args()?;
if app.conf().is_some() {
    app.add_servant_from_config(obj, HelloServant::new(HelloImpl))?;
} else {
    app.add_servant(obj, HelloServant::new(HelloImpl), "127.0.0.1:10987")?;
}
app.run().await?;
```

传入 `--config` 时需要对应的[适配器配置](config.md)。两种注册方式选择其一。对象名决定客户端调用目标，IDL 模块名决定生成代码中的路径。

## 返回值与状态

示例返回 `Ok(format!("hello#{} {}", no, name))`，并通过 `ctx.set_res_status_value("x-server", "hello-rs")` 附加响应状态。客户端可独立读取这两部分。可失败的操作使用 `?` 传播兼容的错误，避免在请求处理路径中直接 `unwrap()`。

## 验证并发与退出

在 TarsRust 根目录运行以下回归测试，分别检查单连接并发、过载和停止接收请求后的处理行为。

```sh
cargo test --locked -p hello-rs --test runtime_regression p1_single_connection
cargo test --locked -p hello-rs --test runtime_regression p2_overload
cargo test --locked -p hello-rs --test runtime_regression parity_reconnect_graceful_drain
```

每条命令应选中一个测试并通过。具体断言见[示例索引](../../demo/tarsrust/README.md)。
