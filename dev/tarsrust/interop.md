# Rust、Go 与 C++ 跨语言互通

使用 `examples/interop/idl/interop.tars` 作为三种语言的共同接口。对象名为 `InteropApp.InteropServer.InteropObj`。Python 和 Rust 的 Hello 演示虽然对象名相同，但方法签名不同，不能直接互调。

## 第一步：验证 Rust 两端

在 TarsRust 根目录按[代码生成说明](tarsc.md)准备编译器，运行以下命令。

```sh
cargo build --locked -p tars-interop --bins
./target/debug/interop-rust-server
```

看到 `READY 127.0.0.1:18081` 后，在第二个终端执行 `./target/debug/interop-rust-client`。成功时输出 `RUST_CLIENT_OK 127.0.0.1:18081`。用 Ctrl+C 停止示例服务。

## 第二步：验证九种组合

准备 Go、C++17 编译器、TarsGo 源码及 TarsCpp 安装目录。后者应包含 `include` 和 `lib`，并能链接 `tarsservant`、`tarsutil` 及其依赖。以下以总仓库中的同级 `go` 目录为例，按实际环境调整路径。

```sh
export TARSGO_DIR="$(cd ../go && pwd)"
export TARSCPP_INSTALL_DIR=/usr/local/tars/cpp
unset TARS_SKIP_CROSS_LANG
cargo test --locked -p tars-interop --test cross_lang_interop -- --nocapture
```

测试会生成各语言接口、编译测试程序、启动本机服务，并让每种客户端依次访问三种服务端。确认日志包含 `ALL 9/9 CROSS-LANGUAGE PAIRS PASSED!`。仅看到 Cargo 测试成功还要排除设置了跳过开关的情况。

## 定位失败

- 生成阶段失败时先看 `TARSC_EXECUTABLE` 和 IDL 文件名。
- C++ 链接阶段出现 `_BIO_*`、`_SSL_*` 等未定义符号时，检查静态库是否启用了 OpenSSL。为测试使用未启用 SSL 的 TarsCpp 构建，或在编译器链接命令末尾补齐对应版本的 `-L<库目录> -lssl -lcrypto`。
- 某一组合失败时记录客户端和服务端语言，先比较 `echoPayload` 的嵌套结构、字节数组与默认值，再核对 `computeAndSplit` 的多个输出参数。
