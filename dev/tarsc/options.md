# 语言专属参数速查

在 [Hello.tars](Hello.tars) 所在目录执行。选项可写在 `--LANG_out=选项:目录` 中，或单独写为 `--LANG_opt=键=值`。多个选项用英文逗号分隔。下表按当前仓库代码整理。更换编译器版本后，先在空目录检查文件、导入路径和方法签名。部分后端会忽略不认识的键。

## C++、Go、Python

| 目标与参数 | 默认值 | 设置后的效果 |
| --- | --- | --- |
| cpp / os | false | true 只生成类型，省去接口代理和服务基类 |
| cpp / unjson | false | true 关闭 JSON 辅助代码，使用二进制流读写 |
| cpp / header | 空 | 引用头文件时加前缀，例如 servant |
| cpp、c / check-default | true | false 时也写出值等于缺省值的可选字段 |
| c / enum_prefix | false | true 只导出带模块和枚举前缀的成员，如 Orders_State_READY。默认还兼容首个短名，详见[多模块示例](multi-file.md) |
| go / module 或 import_prefix | 空 | 指定跨模块 import 的公共前缀，包含相对输出目录 |
| python / layout | 按 IDL 模块分目录 | flat 直接写到输出包目录 |
| python / import_prefix | 空 | 在 tars.core 和 tars.kernel 前加包名前缀，例如 vendor，运行时必须确实安装在该位置 |

```sh
tarsc --cpp_out=os=true,unjson=true:gen/models Hello.tars
tarsc --go_opt=module=example.com/hello/gen/go --go_out=gen/go Hello.tars
tarsc --python_out=layout=flat:gen/pkg Hello.tars
```

第一条可检查 Hello.h 中仍有 User，没有 HelloProxy。第三条直接生成 `gen/pkg/Hello.py`。跨文件 Go 示例见[多模块指南](multi-file.md)。

## Java、Kotlin、Android

| 参数 | 默认值和使用方法 |
| --- | --- |
| Java、Kotlin / package | 默认按模块生成。指定完整包名后替换推导结果 |
| Java、Kotlin / package_prefix | 默认空。`com.example.` 与模块包名拼接 |
| Java、Kotlin / mode | all 同时生成两端，client 只要代理，servant 只要服务端。类型文件随所选模式输出 |
| Kotlin / coroutines | true，设为 false 去掉 suspend 扩展 |
| Android / client | false，设为 true 增加直连代理 |
| Android / base-package 或 package_prefix | 默认 prx，两个选项二选一 |
| Android / not-force-array | false，true 使用列表，字节向量仍为 byte[] |
| Android / check-default、with-JavaBeanRule | 前者默认 true，后者默认 false，分别控制默认值检查和 JavaBean 命名规则 |
| Android / runtime | 默认使用 com.tars 的编解码类。tarsjava 使用 TarsJava 的流类型。不要与 extends-package 同时传入 |

```sh
tarsc --java_out=mode=client,package=com.demo:gen/jclient Hello.tars
tarsc --kotlin_out=mode=client,package=com.demo,coroutines=false:gen/kclient Hello.tars
tarsc --android_out=client=true,base-package=org.example,not-force-array=true:gen/mobile UserService.tars
```

检查 Java 和 Kotlin 的 com/demo 目录，均有 HelloPrx，没有 HelloServant。Android 生成的 UserInfo.tags 使用列表。

## Node.js 与 TypeScript

| 参数 | 默认值和使用方法 |
| --- | --- |
| runtime | 默认生成依赖 @aspect 的代码。下面各项用于 runtime=tars 或 tars2node 模式 |
| client、server | 默认均为 false，此时生成类型模块。client 和 server 不能同时开启。分别执行并分目录输出 |
| ts、dts | Node 模式默认 false。ts 选择 TypeScript 源码，dts 用于声明文件。TypeScript 目标自动启用 ts。ts 与 dts 不能同时开启 |
| long_type | number，string 让结构体直接包含的 long 字段使用十进制字符串 |
| rpc-path、stream-path | 默认 @tars/rpc 和 @tars/stream，可替换模块导入名 |

```sh
tarsc --node_out=runtime=tars,client=true,dts=true:gen/js Hello.tars
tarsc --typescript_out=runtime=tars,client=true,long_type=string:gen/ts UserService.tars
```

结构体字段和函数参数的精度边界见[类型映射](types.md)。重新生成服务端时若已有实现模板，工具会保留它。新增方法要手工合入原实现，或在空目录生成新模板后比较。

## PHP、Rust、C# 与 Apple 平台

- PHP 原生按模块输出。`compat=composer` 使用旧工程布局，由 Composer 入口传递 appName、serverName、objName、namespacePrefix 等信息。普通 IDL 不需要传这些参数。
- Rust 通过输出目录和输入文件名控制模块路径。当前示例让 Cargo 管理运行时依赖，见 [Rust 工程](rust.md)。
- C# 默认生成独立类型、编解码和代理。`--compat=tars2cs` 使用 Tup.Tars，`--base-package` 默认 Com.QQ。
- Swift 和 Objective-C 的 `models_only` 默认关闭。当前源码的 Swift `models_only,namespaced` 为类型加模块前缀，适用于[多文件工程](multi-file.md)。Swift 的 `codec_only` 需 TarsKit，与模型模式分开生成。Objective-C 的旧兼容模式接受 `--arc`、`--nonamespace` 和 `--with-namespace`。

```sh
tarsc --compat=tars2cs --base-package=Example --dir=gen/legacy-cs Hello.tars
tarsc --swift_out=models_only:gen/models-swift --objc_out=models_only:gen/models-oc Hello.tars
```

[返回通用命令行参数](command.md) · [查看兼容模式对照](migration.md)
