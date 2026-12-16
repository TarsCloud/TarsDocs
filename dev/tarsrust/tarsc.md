# Rust IDL 与 Cargo 代码生成

`hello-rs` 自带生成的 `src/hello.rs`。需要在修改 IDL 后自动更新代码时，可参考 [interop 工程](https://github.com/TarsCloud/TarsRust/tree/main/examples/interop) 的 `build.rs` 和 `compiler.rs`。本节说明[统一编译器预览版](../tarsc.md)的接入方式。

## 构建并检查产物

在 TarsRust 根目录运行。使用已校验的编译器时，将 `TARSC_EXECUTABLE` 设为宿主机可执行文件的绝对路径。若同级 `protoc/dist` 已准备好候选包，可按以下方式解析路径。

```sh
compiler=$(../protoc/dist/tarsc resolve --lock ../protoc/dist/tarsc.lock --assets ../protoc/dist) &&
export TARSC_EXECUTABLE="$compiler" &&
cargo build --locked -p tars-interop
```

已有编译器路径时直接执行 `cargo build --locked -p tars-interop`。只想查看单个文件的生成结果时，可另用临时目录：

```sh
out=$(mktemp -d)
"$TARSC_EXECUTABLE" -o "rust:$out" -I examples/interop/idl examples/interop/idl/interop.tars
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

## 回退

`unset TARSC_EXECUTABLE TARSC_BIN` 取消手动指定。存在 SDK 或项目锁文件时，按锁定版本选择并校验工具。两者都没有时，源码工程可回退到通过 Go 运行仓库内的编译器。
