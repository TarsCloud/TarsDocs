# C#、Swift、Objective-C 和独立工具

在 [protoc v1.1.0](https://github.com/TarsCloud/protoc/tree/v1.1.0) 源码根目录运行。先按[安装指南](tarsc/install.md)构建 tarsc。将路径换成已校验的宿主机程序。不同模式使用单独的空目录，避免上次生成的代理文件参与编译。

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
| Swift | Demo/DemoTypes.swift 使用 Foundation 和 Codable。Apple Swift 6.2.4 通过 JSON 往返 | 没有对应的旧 C++ 命令。去掉 models_only 会生成依赖 TarsKit 的客户端、服务端和序列化代码，[TarsKit](tarsios/swift.md) 可用于 codec_only 的标量和字节向量，不能据此推断默认 RPC 可用 |
| Objective-C | DemoSample.h 和 DemoSample.m 使用 NSObject，Apple Clang 17、ARC 和 Foundation 通过对象初始化及属性读写 | 默认代理仍为占位实现。ARC 工程使用 `--compat=tars2oc --arc --dir=gen`，非 ARC 去掉 --arc，见[迁移步骤](tarsios/migration.md)。兼容模式 按类型生成 DemoMsg.h 和 DemoMsg.m，依赖 TarsObjectV2.h。支持 --arc、--nonamespace、--with-namespace=ZZ |

Apple 的 models_only 只生成数据模型。以下示例使用兼容模式生成类型和编解码。需要 C# 本地代理和分发时，请使用上面的原生模式，参见[进程内调用](tarsc/others.md)。安装别名后也可以直接执行同名命令。

```bash
for tool in tars2c tars2cs tars2oc tars2android; do
  "$TARSC_EXECUTABLE" --compat="$tool" --dir="gen/$tool" "$idl"
done
```

## 复测

在 protoc 根目录分别执行 `bash test/compat/p6/run.sh cs` 或 `bash test/compat/p6/run.sh apple`。C# 测试需要 mono 和 Roslyn csc，也可以设置 CSC_EXE 为 csc.exe 绝对路径。Apple 测试需要 swiftc、clang 和 macOS SDK。脚本在临时目录中编译运行 Sample.tars，并检查 test/example.tars。

运行 `bash test/compat/p6/run.sh all` 对照 Msg 样例的编码字节。需要同级 cpp、tup 仓库及 C 编译器。需要对照旧实现时用 LEGACY_BIN 指定旧工具所在目录。设置 ANDROID_TEST_CP 可通过 TarsJava 适配器验证 Android 编解码。

## Android 编解码

`tarsc --android_out=gen Sample.tars` 与 `tarsc --compat=tars2android --dir=gen Sample.tars` 等价。安装别名后也可直接用 `tars2android`。即使 IDL 含 interface，也只生成数据类型和编解码，不生成 Agent、回调或服务端。默认保留模块大小写并使用 com.tars.tup.tars。依赖其他 IDL 时请同时将这些文件列为输入。请使用空输出目录，旧 Agent 文件不会自动删除。

兼容参数包括 `--base-package=org.example`、`--extends-package=com.tars`、`--not-force-array`、`--check-default=true`、`--with-JavaBeanRule` 和 `--include`。默认 vector 使用数组，启用列表模式后 vector<byte> 仍为 byte[]。新命令通过 `--android_opt=base-package=org.example,not-force-array=true` 传入选项。字符集由运行时流设置。旧版生成的对象比较、克隆和哈希辅助方法未移植。

## TarsCpp

在 [TarsCpp 构建指南](tarscpp/tarsc.md) 中安装锁定的宿主机 `tarsc` 并设置 PATH。在包含 `Hello.tars` 的目录运行以下命令。

```bash
tarsc --cpp_out=gen --manifest_out=gen/files.json Hello.tars
tarsc --cpp_out=os=true:models Hello.tars
tarsc --descriptor_set_out=hello.json --include_imports Hello.tars
```

第一条命令生成 `gen/Hello.h` 和输出清单。第二条只生成数据类型，适合只需编解码的项目。第三条导出含引用的 JSON 描述文件。

用 `tarsc case --json Hello.tars` 或 `tarsc case --web Hello.tars` 生成接口测试数据。用 `tarsc merge --out=merged.tars Hello.tars` 合并引用。运行 `tarsc --list-langs` 查看其他语言目标，例如 C 使用 `--c_out`，Node.js 使用 `--node_out`。

处理 `.proto` 文件时，在 TarsCpp 构建中启用 `-DTARS_PROTOBUF=ON`，由 Google `protoc` 调用 `pb2tarscpp`。

[Protobuf 构建步骤](tarscpp/tars-protobuf.md)
