# Rust IDL 与 Cargo 代码生成

**先检查 examples/interop/build.rs。** 例如 TarsRust 9503708 在仓库内的 protoc 目录启动 Go，需要安装 Go 并保留该目录，直接运行 `cargo build --locked -p tars-interop`。采用 compiler.rs 和 tarsc.lock 的版本才使用下文的安装脚本，解析失败不会自动改用 Go。独立 Cargo 工程可按 [Rust 示例](../tarsc/rust.md)直接生成并引入模块。

`hello-rs` 自带生成的 `src/hello.rs`。需要在修改 IDL 后自动更新代码时，可参考 [interop 工程](https://github.com/TarsCloud/TarsRust/tree/main/examples/interop) 的 `build.rs` 和 `compiler.rs`。本节说明[统一编译器 tarsc](../tarsc.md)的接入方式。

## 构建并检查产物

在 TarsRust 根目录运行。先检查 rust 项目自己的 tarsc.lock。首次安装执行第一条命令。已安装的机器从第二条开始，--resolve 只查本地。

```sh
sh scripts/install-tarsc.sh
sh scripts/install-tarsc.sh --resolve
cargo build --locked -p tars-interop
```

安装脚本若找不到锁定版本，使用 `sh scripts/install-tarsc.sh --assets /absolute/path/to/packages`，目录内放与锁匹配的宿主机 ZIP。Windows 使用 `.\scripts\install-tarsc.ps1`，解析路径使用 -Resolve。独立查看生成结果时，以下命令不改变项目的 OUT_DIR。

```sh
compiler=$(sh scripts/install-tarsc.sh --resolve) &&
out=$(mktemp -d) &&
"$compiler" -o "rust:$out" -I examples/interop/idl examples/interop/idl/interop.tars &&
ls "$out"
```

## 构建脚本做了什么

1. 遍历 `examples/interop/idl`。文件名去掉扩展名后必须以小写字母开头，只包含小写字母、数字和下划线，且跨目录唯一。
2. 调用编译器，将各模块和 `generated_modules.inc` 写入 Cargo 提供的 `OUT_DIR`。IDL 变动会触发重新生成。
3. `src/lib.rs` 通过 `include!(concat!(env!("OUT_DIR"), "/generated_modules.inc"));` 引入模块。文件 `interop.tars` 中的 `module InteropApp` 对应 `interop::interop_app`。

在自己的工程复用该流程时，一并检查 `Cargo.toml` 的构建依赖和 `build.rs` 计算工作区路径的逻辑。不要硬编码 `target/debug/build` 下带哈希的目录。

## 类型映射

| IDL | Rust |
| --- | --- |
| `byte`、`short`、`int`、`long` | `i8`、`i16`、`i32`、`i64` |
| `float`、`double`、`string` | `f32`、`f64`、`String` |
| `vector<byte>`、`vector<int>` | `Vec<u8>`、`Vec<i32>` |
| `map<string, string>` | `HashMap<String, String>` |

例如 `optional int optInt = 42` 在 `ComplexPayload` 中对应 `opt_int: i32`。缺失时使用默认值。更改接口后运行[互通测试](interop.md)，同时检查字段编号、默认值和输出参数。

这些命名限制来自 interop 的 build.rs。其他工程可按[多文件工程](../tarsc/multi-file.md)生成，再用[模块名规则](../tarsc/naming.md)组织 mod。升级前检查[缺省枚举值](../tarsc/rust.md)，特别是首个枚举值不为 0 的字段。

## 版本选择与回退

compiler.rs 通过安装脚本查找编译器。显式设置 TARSC_EXECUTABLE 或 TARSC_BIN 时使用绝对路径，两个变量不能指向不同程序。指定的文件也必须通过锁中的 SHA256 校验。没有覆盖时先查 PATH，再查共享缓存。解析失败会终止构建。

执行 `unset TARSC_EXECUTABLE TARSC_BIN` 取消覆盖。要恢复旧版，恢复项目的锁文件与对应 SDK，重新安装后再次构建。Cargo 的 --offline 只影响 Cargo 依赖，需另外准备编译器。
