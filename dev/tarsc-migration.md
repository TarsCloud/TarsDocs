# 统一编译器迁移与回退（预览）

已迁移的 SDK 使用 tarsc.lock 锁定编译器，具体版本以项目中的锁文件为准。请保留历史工具、项目锁文件、SDK、wheel 和原文档链接。编译器同版本源码中的 docs/migration.zh.md、CHANGELOG.zh.md 和 docs/release-notes.zh.md 列出命令对照、变更和测试边界。

## 先验证一个项目

1. 按[编译器预览](tarsc.md)准备程序，或在 Tars 工作区使用同一批可信的宿主机包和锁文件。以下命令在离线环境中验证包并生成一个头文件。
2. 在项目副本的空输出目录运行原构建，核对公开接口、目录和序列化。原工具和候选工具分别生成客户端和服务端，交叉调用后再扩大试用范围。

```bash
set -e
unset TARSC_EXECUTABLE TARSC_BIN
compiler=$(TARSC_OFFLINE=1 protoc/dist/tarsc resolve --lock protoc/dist/tarsc.lock --assets protoc/dist)
export TARSC_EXECUTABLE="$compiler"
out=$(mktemp -d)
"$compiler" --compat=tars2cpp --with-tars --dir="$out" protoc/hello.tars
test -s "$out/hello.h"
```

| 接入入口 | 本地验证及限制 |
| --- | --- |
| [C++](tarscpp/tarsc.md)、[Go](tarsgo/tarsc.md)、[Java 和 Rust](tarsc-jvm-rust.md) | 四语言 16 组 RPC 和各自新旧双向调用通过。C++ ABI、Kotlin 独立双向调用待验 |
| [Python](../hello-world/tarspython.md)、[Node 与 TypeScript](tars.js/tars2node.md)、[PHP](tarsphp/Framework/tars2php.md) | 新旧双向调用及各自与 Go 的双向 Echo 通过。PHP 测试使用 TCP 和 TARSProtocol，未启动 Swoole |
| [其他工具](tarsc-other-tools.md) | 仅按已验证能力试用，保留原工具 |

## 回退

校验、离线构建、接口或 RPC 异常时停止切换并保存输入和日志。执行 `unset TARSC_EXECUTABLE TARSC_BIN`，撤销 CI 和构建参数。使用上一份已验证锁和包，或恢复原工具及 PATH。用原 SDK 新建 CMake 构建目录。若 wheel 内置候选工具，重装旧 wheel。在空目录重新生成，编译业务代码，复测失败用例和最小双向调用。确认通过后恢复稳定配置。
