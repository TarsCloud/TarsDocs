# TarsRust 示例索引

示例均位于 [TarsRust 的 examples 目录](https://github.com/TarsCloud/TarsRust/tree/main/examples)。当前版本仅供实验。以下路径相对于 TarsRust 根目录。

| 目标 | 源码 | 运行说明 |
| --- | --- | --- |
| 启动服务并发起请求 | `examples/hello-rs/src/bin/hello_server.rs`、`hello_client.rs` | [Hello World](../../hello-world/tarsrust.md) |
| 阅读代理与分发代码 | `examples/hello-rs/src/hello.rs` | [开发独立服务](../../dev/tarsrust/tarsrust.md) |
| 验证并发、过载、超时、重连 | `examples/hello-rs/tests/runtime_regression.rs` | [服务端测试](../../dev/tarsrust/server.md) |
| 查看 IDL 生成过程 | `examples/interop/idl/interop.tars`、`build.rs`、`compiler.rs` | [Cargo 集成](../../dev/tarsrust/tarsc.md) |
| 测试多语言客户端与服务端 | `examples/interop/tests/cross_lang_interop.rs` | [三语言互通](../../dev/tarsrust/interop.md) |

第一次阅读时从 `HelloProxy::hello` 跟到 `HelloImpl::hello`，观察 `x-server` 如何经响应上下文返回。随后执行 `cargo test --locked -p hello-rs --test runtime_regression a8_caller_deadline`，查看单次调用时间预算的回归测试。
