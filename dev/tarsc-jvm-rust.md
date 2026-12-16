# Java、Kotlin 和 Rust 共用 tarsc（预览）

从总仓库根目录运行。使用 JDK 21、Bash、Rust 工具链和各项目锁定的编译器。

```bash
set -e
unset TARSC_EXECUTABLE TARSC_BIN
sh java/scripts/install-tarsc.sh
sh rust/scripts/install-tarsc.sh
(cd java && ./gradlew :interop:compileJava :interop:checkKotlinRpc)
(cd rust && cargo build --locked -p tars-interop)
```

## Java 和 Kotlin

Gradle 继续使用 `generateTarsJava`。在 `tarsIdl` 中配置 `packagePrefix` 和 `mode`，可选 `all`、`client`、`servant`。用 `includeDirs` 声明额外引用目录，使 Gradle 能跟踪文件变化。

`checkKotlinRpc` 在本机通过 TarsJava 运行时验证同步、Promise 和协程调用，成功时打印 `KOTLIN_RPC_OK`。独立生成时可传入 `--kotlin_opt=coroutines=false` 关闭 suspend 扩展。

## Rust

`examples/interop/build.rs` 将 `idl/` 下的所有 IDL 生成到 Cargo 的 `OUT_DIR`。此示例要求文件名去掉扩展名后是唯一、合法的 snake_case Rust 模块名。修改引用文件会触发重建。

## 离线与回退

依赖缓存齐全后可为 Gradle 和 Cargo 加上 `--offline`。取消覆盖后使用 PATH 或共享缓存。需使用历史实现时，恢复完整的旧发行版。涉及 Go 的跨语言测试仍需 Go。
