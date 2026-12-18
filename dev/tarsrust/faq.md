# TarsRust 常见问题

**先检查 examples/interop/build.rs。** 例如 TarsRust 9503708 在仓库内的 protoc 目录启动 Go，需要安装 Go 并保留该目录，直接运行 `cargo build --locked -p tars-interop`。采用 compiler.rs 和 tarsc.lock 的版本才使用下文的安装脚本，解析失败不会自动改用 Go。独立 Cargo 工程可按 [Rust 示例](../tarsc/rust.md)直接生成并引入模块。

## 执行 cargo build 后找不到 hello-server

工作区默认构建 `tars`。从根目录执行 `cargo build --locked -p hello-rs --bins`，检查 `target/debug`，并核对 `CARGO_TARGET_DIR` 是否覆盖了默认位置。

## 修改 IDL 后 Hello 示例没有变化

`hello-rs` 使用已生成的文件。需要自动编译 IDL 时查看 `tars-interop` 的[构建流程](tarsc.md)。出现 `duplicate IDL basename` 时检查不同子目录中是否存在同名文件。

## 编译器冲突或找不到 Go

检查 `TARSC_EXECUTABLE` 和 `TARSC_BIN`，两个变量不能指向不同程序。在 TarsRust 根目录执行 `sh scripts/install-tarsc.sh --resolve`。若报 Missing tarsc，先按[安装步骤](tarsc.md)准备锁定的程序。若报 SHA256 mismatch，检查指定路径、宿主机架构与锁文件。锁定版构建脚本不再启动 Go 来编译 tarsc。三语言测试还要编译 Go 测试程序，单独提供 tarsc 无法替代这一步。

## 服务在监听，客户端却连不上

先运行[默认端口示例](../../hello-world/tarsrust.md)。检查传给客户端的端点是否加了引号，`--` 是否将 Cargo 参数与程序参数分隔开。配置模式下要核对业务端口而非管理端口。`hello-rs` 默认端口是 10987，`interop` 默认端口是 18081。

## 只看到三条响应，最后一条在哪里

`hello_oneway` 不等待业务应答。要判断处理结果，请改用[普通调用](client.md)并读取响应。若三次普通调用也未完成，请检查超时、服务日志与对象名。

## 互通测试构建失败

先跑 `cargo test --locked -p hello-rs` 隔离基础运行时问题，再依次检查 Go 模块、C++ 静态库和编译器路径。具体步骤见[互通测试](interop.md)。
