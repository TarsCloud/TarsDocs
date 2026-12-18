# Java、Kotlin 和 Rust 共用 tarsc

> 使用下文的锁定工具前，先按[版本选择](tarsc/versions.md)核对 SDK 或已安装包。只有包含 tarsc.lock 和配套安装脚本的版本才能执行 --resolve。旧版请沿用原构建入口，或单独生成后检查运行库兼容性。

选择接入方式时，已有 Maven 服务先保留原插件和生成目录。新 Gradle 项目先核对 java/tarsc.lock，再按下文验证生成任务。独立工程可直接使用 [Java](tarsc/java.md)、[Kotlin](tarsc/kotlin.md)、[Android](tarsc/others.md) 或 [Rust](tarsc/rust.md) 示例。Java 与 Kotlin 需要分别核对包名、运行时依赖和 [JVM 参数槽位](tarsc/idl.md)。Android 默认只生成编解码模型，调用服务需开启 client 并配置对应运行时。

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

先按[Cargo 接入](tarsrust/tarsc.md)验证本地编译器。Java 和 Rust 分别使用各自项目的锁，共用缓存前先比较宿主机摘要。

`examples/interop/build.rs` 将 `idl/` 下的所有 IDL 生成到 Cargo 的 `OUT_DIR`。此示例要求文件名去掉扩展名后是唯一、合法的 snake_case Rust 模块名。修改引用文件会触发重建。

## 离线与回退

依赖缓存齐全后可为 Gradle 和 Cargo 加上 `--offline`。取消覆盖后使用 PATH 或共享缓存。需使用历史实现时，恢复完整的旧发行版。涉及 Go 的跨语言测试仍需 Go。
