# 构建 TarsRust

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
| [构建 interop](tarsc.md) | 可执行的 tarsc，或满足仓库内置编译流程的 Go 环境 |
| [运行三语言测试](interop.md) | Go、TarsGo 源码、C++17 工具链和已安装的 TarsCpp |

使用 `--locked` 可以发现清单和锁文件不匹配。离线构建前先在联网环境运行 `cargo fetch --locked`，并另外准备 IDL 编译器和非 Cargo 依赖。
