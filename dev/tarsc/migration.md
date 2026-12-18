# 从 tars2xxx 迁移到 tarsc

先记录旧命令、输出路径、SDK 和锁文件版本，保留可回退的构建包。多个团队共享模型时先核对[文件归属与版本组合](multi-team.md)。

在空目录使用 [Hello.tars](Hello.tars) 试运行。将旧命令名改成 `tarsc --compat=旧命令名`，把输出改到独立目录。`--compat` 必须是第一个参数。兼容入口只转换已支持的参数，迁移时还要检查生成的 API、包路径和运行时版本。

首先检查[历史数组和指针写法](idl.md)，依赖染色的 C++ 客户端还要核对 [routekey 版本差异](routing.md)。tars2case 和 tarsmerge 的分版本替代命令见[辅助工具](tools.md)。

## 新旧命令对照

| 原命令 | 可试运行的替换命令 |
| --- | --- |
| tars2cpp | `tarsc --compat=tars2cpp --dir=legacy/cpp Hello.tars` |
| tars2go | `tarsc --compat=tars2go -outdir=legacy/go -module=example.com/hello Hello.tars` |
| tars2java | `tarsc --compat=tars2java --dir=legacy/java Hello.tars` |
| tars2node | `tarsc --compat=tars2node --client --dir=legacy/js Hello.tars` |
| tars2node --ts | `tarsc --compat=tars2node --ts --client --dir=legacy/ts Hello.tars` |
| tars2py、tars2python | `tarsc --compat=tars2py --dir=legacy/TestApp Hello.tars` |
| tars2php | `tarsc --compat=tars2php --dir=legacy/php Hello.tars` |
| tars2android | `tarsc --compat=tars2android --client --dir=legacy/android Hello.tars` |
| tars2c | `tarsc --compat=tars2c --dir=legacy/c Hello.tars` |
| tars2cs | `tarsc --compat=tars2cs --dir=legacy/cs Hello.tars` |
| tars2oc | `tarsc --compat=tars2oc --dir=legacy/oc Hello.tars` |

## 保持现有工程布局

- C++ 保留 `--include=idl` 和 `--header=servant` 时，分别检查 IDL 搜索路径和生成头文件引用。
- Go 的 `-module` 填 go.mod 的模块路径，`-outdir` 参与生成导入路径。`-include` 查找 IDL，`-I` 映射 Go 导入。
- Python 的 `--dir` 直接指向包目录。Node.js 切换服务端时将 `--client` 改为 `--server`。
- PHP 表中的命令直接处理 IDL。已有 Composer 配置的工程请继续使用[配置入口](../tarsphp/Framework/tars2php.md)。
- C# 兼容入口按类型拆分，依赖 Tup.Tars。Objective-C 兼容入口依赖 TarsObjectV2。详见[兼容限制](../tarsc-other-tools.md)。

## 修改构建脚本并验证

例如原来在 Makefile 中直接调用 tars2cpp，可将命令改为可覆盖的变量。下面的规则用新的空目录生成代码。

```makefile
IDL_COMPILER ?= tarsc --compat=tars2cpp
gen/Hello.h: Hello.tars
	$(IDL_COMPILER) --dir=gen $<
```

1. 保留旧工具、SDK、锁文件和构建产物。在独立目录生成新代码，比较文件名、命名空间、方法签名和字段编号。
2. 编译现有业务代码。用旧代码编码、新代码解码，再反向检查；重点覆盖缺省字段、容器、long 和 out 参数。
3. 分别运行新客户端调用旧服务、旧客户端调用新服务。检查返回值、错误码和回调。先切换一个项目，再扩大范围。

## 先验证一个项目

1. 按[版本选择](versions.md)准备程序，或在 Tars 工作区使用同一批可信的宿主机包和锁文件。下面的离线示例需预先准备同一批次的 protoc/dist/tarsc、tarsc.lock 和宿主机 ZIP，从总仓库根目录执行。只有独立程序时直接用它的绝对路径替换 compiler 变量，跳过 resolve。
2. 在项目副本的空输出目录运行原构建，核对公开接口、目录和序列化。用新旧工具分别生成客户端和服务端，交叉调用通过后再迁移其他服务。

```bash
set -e
unset TARSC_EXECUTABLE TARSC_BIN
compiler=$(TARSC_OFFLINE=1 protoc/dist/tarsc resolve --lock protoc/dist/tarsc.lock --assets protoc/dist)
export TARSC_EXECUTABLE="$compiler"
out=$(mktemp -d)
"$compiler" --compat=tars2cpp --with-tars --dir="$out" protoc/hello.tars
test -s "$out/hello.h"
```

下表记录历史迁移测试范围，新增语言的示例与运行条件以[本机联调](demo/README.md)为准。

| 接入入口 | 本地验证及限制 |
| --- | --- |
| [C++](../tarscpp/tarsc.md)、[Go](../tarsgo/tarsc.md)、[Java 和 Rust](../tarsc-jvm-rust.md) | 四语言 16 组 RPC 和各自新旧双向调用通过。C++ ABI、Kotlin 独立双向调用待验 |
| [Python](../../hello-world/tarspython.md)、[Node 与 TypeScript](../tars.js/tars2node.md)、[PHP](../tarsphp/Framework/tars2php.md) | 新旧双向调用及各自与 Go 的双向 Echo 通过。PHP 测试使用 TCP 和 TARSProtocol，未启动 Swoole |
| [其他工具](../tarsc-other-tools.md) | 按[能力表](capabilities.md)区分编解码、本地分发和网络调用，保留回退工具 |

## 回退

在干净目录中恢复历史工具、锁和 SDK。若设置过覆盖变量，执行 `unset TARSC_EXECUTABLE TARSC_BIN` 并还原 CI 配置。上面的规则可用 `make -B IDL_COMPILER=/原工具路径/tars2cpp` 强制重新生成。仅更改 Make 变量不会使已有头文件过期。切换工具或参数后都要使用 -B，或者切换到新的输出目录。SDK 的同名启动器可能仍会调用 tarsc，请核对实际程序。用旧 SDK 新建 CMake 构建目录。若 Python wheel 内置候选工具，重装旧 wheel。复测失败用例及最小双向调用，确认通过后恢复稳定配置。

## 常用旧参数逐项对照

下表中的旧参数放在 `--compat=工具名` 后。右侧使用原生命令的参数，切换模式时应整条命令一起替换。目录相同也可能生成不同的 API。

| 原工具及参数 | 对应写法与区别 |
| --- | --- |
| tars2cpp --include=idl --dir=gen | `-I idl --cpp_out=gen` |
| tars2cpp --header=servant | `--cpp_opt=header=servant`，改变生成头文件中的 include 前缀 |
| tars2cpp --os --unjson | `--cpp_opt=os=true,unjson=true`，仅保留类型并关闭 JSON 辅助代码 |
| tars2cpp --check-default=false | `--cpp_opt=check-default=false`，检查线上报文是否依赖缺省字段 |
| tars2go -include=idl | 原生 `-I idl`，旧入口的 -I 是导入映射 |
| tars2go -module=example.com/app -outdir=gen | 原生 `--go_out=gen --go_opt=module=example.com/app/gen`。包名大小写和文件拆分方式需要另外核对 |
| tars2py --dir=TestApp | `--python_out=layout=flat:TestApp`，不会再追加模块目录 |
| tars2node --client --ts | `--typescript_out=runtime=tars,client=true:gen`，确认布尔字段的默认值 |
| tars2node --server | `--node_out=runtime=tars,server=true:gen`，检查已有实现模板 |
| tars2android --client | `--android_out=client:gen`，不包含旧 Agent |
| tars2c --check-default=false | `--c_opt=check-default=false`，同时指定 --c_out |

旧 tars2node 兼容模式下没有显式缺省值的可选 bool 可能以 true 初始化，原生 runtime=tars 的可选 bool 默认 false。两种入口的无显式默认值的必选 bool 都可能初始化为 true，见[跨语言初始值](types.md)。如果字段有业务含义，请先确认旧行为并在 IDL 中明确指定默认值。兼容模式只能转换支持的参数，遇到不支持的选项时请保留旧构建并逐项核对。
