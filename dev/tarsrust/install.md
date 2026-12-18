# 构建 TarsRust

**先检查 examples/interop/build.rs。** 例如 TarsRust 9503708 在仓库内的 protoc 目录启动 Go，需要安装 Go 并保留该目录，直接运行 `cargo build --locked -p tars-interop`。采用 compiler.rs 和 tarsc.lock 的版本才使用下文的安装脚本，解析失败不会自动改用 Go。独立 Cargo 工程可按 [Rust 示例](../tarsc/rust.md)直接生成并引入模块。

准备 Git、支持 Rust 2021 edition 的稳定版 Rust 工具链和系统链接器。首次构建需要下载 Cargo 依赖。使用 Tars 总仓库时进入 `rust/`，单独获取源码时可执行以下命令。

```sh
git clone https://github.com/TarsCloud/TarsRust.git
cd TarsRust
rustc --version
cargo --version
```

## 编译与测试

以下命令都在包含工作区 `Cargo.toml` 和 `Cargo.lock` 的 TarsRust 根目录运行。

```sh
cargo build --locked -p hello-rs --bins
cargo test --locked -p hello-rs
```

检查测试结果中的 `failed` 为 0。默认输出目录为 `target/debug/`，应包含 `hello-server` 和 `hello-client`。设置了 `CARGO_TARGET_DIR` 时以实际目录为准。工作区默认成员是 `tars`，需要显式指定 `-p hello-rs` 才会选择示例工程。

## 选择依赖

| 任务 | 除 Rust 工具链外所需内容 |
| --- | --- |
| [跑通 Hello](../../hello-world/tarsrust.md) | 示例已提供生成文件，无需另装 IDL 编译器 |
| [构建 interop](tarsc.md) | 与 tarsc.lock 匹配的宿主机编译器。在仓库根目录运行 `sh scripts/install-tarsc.sh` 后，用 `sh scripts/install-tarsc.sh --resolve` 检查路径 |
| [运行三语言测试](interop.md) | Go、TarsGo 源码、C++17 工具链和已安装的 TarsCpp |

使用 `--locked` 可以发现清单和锁文件不匹配。离线构建前先在联网环境运行 `cargo fetch --locked`，并另外准备 IDL 编译器和非 Cargo 依赖。
