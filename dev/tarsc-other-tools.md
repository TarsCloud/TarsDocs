# C#、Swift、Objective-C 和独立工具（预览）

在 protoc 仓库根目录使用 P6 或更新的候选程序。将路径换成已校验的宿主机程序。不同模式使用单独的空目录，避免上次生成的代理文件参与编译。

```bash
export TARSC_EXECUTABLE=/absolute/path/to/tarsc
idl=test/compat/p6/Sample.tars
"$TARSC_EXECUTABLE" --csharp_out=gen/cs "$idl"
"$TARSC_EXECUTABLE" --swift_out=models_only:gen/swift "$idl"
"$TARSC_EXECUTABLE" --objc_out=models_only:gen/objc "$idl"
```

| 目标 | 新输出与本轮验证 | 兼容限制 |
| --- | --- | --- |
| C# | Demo 下生成 Sample.cs、TarsCodec.cs、EchoPrx.cs 和 EchoServant.cs。Mono 6.13.0、Roslyn 3.7.0 通过编解码与进程内同步、异步调用。同步接口保留 out，异步接口只返回方法结果 | 原生模式需提供调用函数，未验证网络 RPC。兼容模式 `--compat=tars2cs --dir=gen` 按类型生成 Com/QQ/Demo/*.cs，保留属性原名，依赖 Tup.Tars。支持 --base-package，接受 --with-servant 但不生成 RPC |
| Swift | Demo/DemoTypes.swift 使用 Foundation 和 Codable。Apple Swift 6.2.4 通过 JSON 往返 | 没有对应的旧 C++ 命令。去掉 models_only 会生成依赖 TarsKit 的客户端、服务端和序列化代码，仓库未提供可验收的 TarsKit 版本 |
| Objective-C | DemoSample.h 和 DemoSample.m 使用 NSObject，Apple Clang 17、ARC 和 Foundation 通过对象初始化及属性读写 | 默认代理仍为占位实现。使用 `--compat=tars2oc --dir=gen` 按类型生成 DemoMsg.h 和 DemoMsg.m，依赖 TarsObjectV2.h。支持 --arc、--nonamespace、--with-namespace=ZZ |

Apple 的 models_only 只生成数据模型。以下四个兼容入口只生成类型和编解码。安装别名后也可以直接执行同名命令。

```bash
for tool in tars2c tars2cs tars2oc tars2android; do
  "$TARSC_EXECUTABLE" --compat="$tool" --dir="gen/$tool" "$idl"
done
```

## 复测

在 protoc 根目录分别执行 `bash test/compat/p6/run.sh cs` 或 `bash test/compat/p6/run.sh apple`。C# 测试需要 mono 和 Roslyn csc，也可以设置 CSC_EXE 为 csc.exe 绝对路径。Apple 测试需要 swiftc、clang 和 macOS SDK。脚本在临时目录中编译运行 Sample.tars，并检查 test/example.tars。

运行 `bash test/compat/p6/run.sh all` 对照 Msg 样例的编码字节。需要同级 cpp、tup 仓库及 C 编译器。用 LEGACY_BIN 指定 tarsmerge 和 tars2case 所在目录。设置 ANDROID_TEST_CP 可通过 TarsJava 适配器验证 Android 编解码。

## Android 编解码

`tarsc --android_out=gen Sample.tars` 与 `tarsc --compat=tars2android --dir=gen Sample.tars` 等价。安装别名后也可直接用 `tars2android`。即使 IDL 含 interface，也只生成数据类型和编解码，不生成 Agent、回调或服务端。默认保留模块大小写并使用 com.tars.tup.tars。依赖其他 IDL 时请同时将这些文件列为输入。请使用空输出目录，旧 Agent 文件不会自动删除。

兼容参数包括 `--base-package=org.example`、`--extends-package=com.tars`、`--not-force-array`、`--check-default=true`、`--with-JavaBeanRule` 和 `--include`。默认 vector 使用数组，启用列表模式后 vector<byte> 仍为 byte[]。新命令通过 `--android_opt=base-package=org.example,not-force-array=true` 传入选项。字符集由运行时流设置。旧版生成的对象比较、克隆和哈希辅助方法未移植。

## C++ 兼容工具

从 TarsCpp 7dc4f29 迁入的工具由 [protoc/compat/cpp](https://github.com/TarsCloud/protoc/tree/main/compat/cpp/) 维护。TarsCpp 源码包携带经 SHA-256 校验的源码归档，CMake 在构建目录中解压。命令、选项和安装位置保持原样。单独安装 Go 版 tarsc 不会安装这些 C++ 工具。原生构建的旧命令仍使用原来的运行库。

使用已安装的 TarsCpp SDK 独立构建时，指定 SDK 前缀和原版本号。版本号会写入生成文件的注释。可用 `-DTARSC_REGENERATE_PARSER=OFF` 使用随包解析器。编译插件时增加 `-DTARS_PROTOBUF=ON` 并提供 Protobuf 和 libprotoc。

```bash
cmake -S compat/cpp -B build/compat -DCMAKE_PREFIX_PATH=/path/to/TarsCpp -DTARS_VERSION=3.0.24
cmake --build build/compat --parallel 3
cmake --install build/compat --prefix "$PWD/build/sdk"
bash test/compat/p6/compare.sh /path/to/old/tools build/compat/bin
```

| 旧命令 | 处理方式 |
| --- | --- |
| `tars2c --dir=gen Sample.tars` | Go 版 `tarsc --c_out=gen Sample.tars` 生成 Sample.c 和 Sample.h。使用 Tars_c.h 和 Tars_c.c，支持 --header、--include 和 --check-default=false |
| `tars2android --dir=gen Sample.tars` | 使用 Go 版 tarsc 生成 Android Java 结构体、枚举、常量和 TUP 编解码。默认包为 prx.Demo。[client 模式](tarsc/others.md)支持直连和 Future，依赖旧 Agent 的工程需保留旧 SDK 或迁移 |
| `tars2case --json Sample.tars` 或 `tars2case --web Sample.tars` | 1.1.0-dev 和 1.1.0-dev.2 可用 [case 子命令](tarsc/tools.md)，1.0.0 仍需保留旧工具 |
| `tarsmerge --out=merged.tars Box.tars` | P10 保留命令，内部使用 `tarsc merge --out=merged.tars Box.tars` |
| `tars2cs` 和 `tars2oc` | Go 版 tarsc 按类型生成编解码，分别依赖 Tup.Tars 和 TarsObjectV2.h。均不生成 RPC |
| `tools/tars2php` | 旧 C++ 工具和纯 PHP 运行库已移除。Composer 与普通 CLI 均使用 phptars 的 `TARS_Struct`。普通模式将接口和代理写到同一文件，客户端需配置服务名 |
| `pb2tarscpp` | Protobuf 插件，原 .proto 流程不变 |
| `tars2cpp`、`tars2node` | 统一编译器别名 |
| `tools/tars2python` | 已移除旧 C++ 工具。Python wheel 仍提供 `tars2py` 和 `tars2python`，使用 tars.kernel。依赖 tars.__rpc 或 --base-package 的项目需保留旧版 SDK |

[最小 IDL](https://github.com/TarsCloud/protoc/blob/main/test/compat/p6/Sample.tars) · [复测脚本](https://github.com/TarsCloud/protoc/blob/main/test/compat/p6/run.sh)
