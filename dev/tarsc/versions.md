# 版本管理与回退

只想运行 Hello，按[安装与升级](install.md)准备独立编译器即可。接入已有 SDK 时，以项目的 `tarsc.lock` 和配套安装脚本为准。需要 Android、Swift、C 或 Objective-C 运行库时，见[平台源码与依赖](#从空目录准备移动端和-c-运行库)。

## 我应该使用哪个 tarsc？

| 用途 | 选择方式 | 如何确认 |
| --- | --- | --- |
| 手动把 IDL 转为代码 | 从 PATH 调用 tarsc，或直接执行二进制 | `command -v tarsc` 和 `tarsc --version` |
| 运行本手册的例子 | 用 TARSC_DEMO 指向要测试的程序 | 供 demo/run.sh 使用 |
| 编译已有 SDK 或使用其生成任务 | 先执行项目提供的安装脚本，服从项目的 tarsc.lock | 见下表的本地检查命令 |
| 调试编译器源码 | 在临时位置 go build，单独指定 TARSC_DEMO | 对比实际生成的文件、编译结果与调用结果 |

**版本号相同也可能校验失败。** SDK 校验当前平台程序的 SHA-256。锁文件中的 sha256 用于 ZIP，binary_sha256 用于解压后的程序。项目锁定的版本、源码默认版本字符串和语言运行时版本是三个独立的值。请以实际检出的锁文件为准。下面列出本地验证过的组合，不能据此推断其他版本的兼容性。

| TarsJava 提交 | tarsc.lock 版本 | JAR 版本 | 验证内容 |
| --- | --- | --- | --- |
| d7a0f23 | 1.0.0 | 2.0.0 | Gradle 与独立 Maven 编译 |
| 4bc5b09 | 1.1.0-dev | 2.0.0 | Gradle、摘要校验与独立 Maven 编译 |
| 947bfac | 1.1.0-dev.2 | 2.0.0 | Gradle、摘要校验、独立 Maven 编译和订单 RPC |
| fd90621 | 1.1.0 | 2.0.0 | Android 离线包、Maven Local 与客户端测试 |

开发版 ZIP 可能只在团队内部提供。若默认下载渠道没有该版本，请向维护者取得与锁文件同批的 ZIP，按下节离线安装。源码直接 go build 显示的 2.0.0-dev 不能替代这些锁定程序。

对于本手册中直接以 `tarsc` 开头的命令，若希望复用已经构建的 TARSC_DEMO，可在当前终端运行 `export PATH="$(dirname "$TARSC_DEMO"):$PATH"`（文件名需为 tarsc），再用 `command -v tarsc` 确认路径。这个操作会影响后续普通命令。只想切换单条命令时，把开头的 `tarsc` 换成 `"$TARSC_DEMO"` 即可。

## 手册使用的版本

基础 Hello 可以使用 `1.0.0`。SDK 示例以 `1.1.1`（b17887d）为基准。相比 dev.2，正式版增加了字段编号、RPC 参数上限和 JVM 参数槽位检查，旧版可能在目标语言编译时才报告错误。

**先判断手里的工程属于哪一种。** 普通 SDK 发布包或公开分支可能仍带旧生成器。先在下表对应目录检查 tarsc.lock 和 scripts/install-tarsc.sh，两者齐全才执行锁定流程。两者都没有时保留该 SDK 自带的构建任务，新 IDL 可用[独立 CLI](getting-started.md)在空目录生成并对照运行库编译。只有一个时先恢复同一提交的完整文件。独立安装编译器不会补齐 SDK 的构建插件或运行库。

较早的构建可能缺少以下两处修复。005a573 起 Windows 输入和输出可跨盘，ef70e09 起 C++ 内置协议复用旧头保护宏。需要这些行为时从包含相应提交的源码构建，不能只看 --version。

**先区分源码标签、发布包和项目锁。** 本手册的当前源码基线为 [v1.1.1](https://github.com/TarsCloud/protoc/tree/b17887df64cc099bf1d87799897a19c047545cf5)（b17887d）。下载二进制前到[发行页](https://github.com/TarsCloud/protoc/releases)确认宿主机 ZIP 与摘要均已提供。已锁定的项目只接受匹配的构建，同名版本或相同的语言列表都不能替代摘要校验。

## 换版本前要重新验证什么

- 编译前搜索整数默认值和常量链。当前源码会拒绝目标类型越界、无效八进制和未声明的枚举数字。以前写的 `010` 会按 8 生成，详见[默认值速查](defaults.md)。

以下行为对应本仓库当前源码。使用锁定版时，建议保留这些兼容措施。

- 按 tag 升序声明结构体字段。当前源码修正了包括 JS 和 TS 在内的多个生成器的二进制读写顺序。升级编译器后要重新生成，旧数据请先[离线互读](debug.md)。
- [常量与默认值](defaults.md)支持在当前示例中使用常量链和转义文本。JS 和 TS 的 string 模式会将导出的 long 常量从 number 改为 string，重新生成后需检查调用方的数值运算。
- JS 和 TS 对直接 long 字段的二进制写入增加[十进制与范围检查](types.md)。调用方应在输入处校验，避免依赖旧版的截断行为。
- [Java 超大结构体](java.md)在全参构造超限时保留无参构造。[Kotlin 超大结构体](kotlin.md)可能改用普通类。升级后检查构造、copy 和解构用法，实际加载生成类。

## 在哪里查 SDK 的锁

下表以 Tars 总仓库根目录为起点。本次检出的七处 SDK 工具链均锁定 `1.1.1`，其编译器提交为 `b17887d`。其他检出请打开对应锁文件确认。SDK 安装脚本会下载或复用匹配的缓存，附加 `--resolve` 只打印本地匹配程序的路径。

| SDK | 锁文件 | 本地检查 |
| --- | --- | --- |
| C++ | `cpp/tarsc.lock` | `sh cpp/scripts/install-tarsc.sh --resolve` |
| Java、Kotlin、Android | `java/tarsc.lock` | `sh java/scripts/install-tarsc.sh --resolve` |
| Go 的 tars2go 启动器 | `go/tars/tools/tars2go/tarsc.lock` | `sh go/tars/tools/tars2go/scripts/install-tarsc.sh --resolve` |
| Rust | `rust/tarsc.lock` | `sh rust/scripts/install-tarsc.sh --resolve` |
| Node.js、TypeScript 脚手架 | `nodejs/nodetools-cli/tarsc.lock` | `sh nodejs/nodetools-cli/scripts/install-tarsc.sh --resolve` |
| PHP Composer 生成器 | `php/tars2php/tarsc.lock` | `sh php/tars2php/scripts/install-tarsc.sh --resolve` |
| Python 源码入口 | `python/tarscpp/tarsc.lock` | `sh python/tarscpp/scripts/install-tarsc.sh --resolve` |

上表是源码工作区路径。已安装的 npm 包、Composer 包和 wheel 请使用包内的脚本和锁，不能假定全局 PATH 上的程序符合要求。先运行对应脚本安装，再加 --resolve 确认本地路径。缓存为空且发布页没有锁定版本时，请从维护者取得与锁匹配的宿主机 ZIP，给安装脚本传 --assets 和 ZIP 所在目录。

团队发布时请同时记录二进制摘要和提交。`1.0.0` 可用于 Hello 示例，但没有本手册演示的 [case 子命令](tools.md)。对 C++ 染色有要求时请核对[代理生成结果](routing.md)。同样的 IDL 能编译通过，也可能有不同的运行时行为。

## 选择版本前先看这几个差异

| 功能 | 1.0.0 | 1.1.1-dev.2 | v1.1.1 源码（b17887d） |
| --- | --- | --- | --- |
| Hello 生成 | 支持 | 支持 | 支持 |
| case 与 tars2case | 不支持 | 支持 | 支持 |
| C++ 代理写入 STATUS_GRID_KEY | 不写入 | 四种调用路径均写入 | 同左 |
| JVM 生成方法超过 255 个参数槽位 | 可能到编译时才失败 | 同左 | 含 JVM 检查的版本在生成前报告超限，见[参数槽位](idl.md) |
| RPC 方法超过 255 个参数 | 可能生成不可用的代码 | 同左 | 含参数检查的版本在生成前报错 |
| struct 字段编号 256 | 可以生成，后续可能失败 | 同左 | 在语义检查时报错 |
| 结构体只使用 255 时的 free 输出 | 可能包含 256-max | 包含 256-max | 只列出 0-254 |

升级到 v1.1.0 源码时，在空目录重新生成全部入口。重点检查[传递依赖的文件主名、跨批次来源](multi-file.md)、[字段名与生成方法冲突](naming.md)和[多团队描述合并](multi-team.md)。先用业务代码编译和解码旧数据，再切换发布目录。回退时一起恢复锁文件、SDK 和生成物。

字段范围见[编号上限](idl.md)。源码包可能沿用相同的默认版本号，请同时记录编译器提交和程序摘要。检查字段修复是否生效时可用只含 `255 require int id;` 的结构体观察空闲范围。升级过程中不要把新编译器直接覆盖到旧版本缓存。

## 安装 Java 项目要求的版本

在 Tars 总仓库根目录操作。在子 shell 中移除手动覆盖，仅影响本次构建。第一次使用需要下载安装包或指定已下载的 ZIP 目录。

```sh
(
  cd java || exit 1
  set -e
  unset TARSC_EXECUTABLE TARSC_BIN
  sh scripts/install-tarsc.sh
  compiler=$(sh scripts/install-tarsc.sh --resolve)
  "$compiler" --version
  ./gradlew :examples:tars-native-server:installDist :tars-android:jar :tars-codec:jar
)
```

离线安装时把安装行换成 `TARSC_OFFLINE=1 sh scripts/install-tarsc.sh --assets "$HOME/tars-assets"`。目录中放置锁文件指定的平台 ZIP，保留原文件名。Gradle 本身也需要缓存齐全。`--resolve` 只检查本地，不执行下载。

Windows PowerShell 在 java 目录中运行：

```powershell
Remove-Item Env:TARSC_EXECUTABLE, Env:TARSC_BIN -ErrorAction SilentlyContinue
.\scripts\install-tarsc.ps1
$compiler = .\scripts\install-tarsc.ps1 -Resolve
& $compiler --version
```

## 只切换示例使用的编译器

从总仓库根目录执行。每个终端独立设置变量。直接运行命令行时使用 `"$TARSC_DEMO"`，普通 `tarsc` 命令仍按 PATH 寻找。

```sh
export TARSC_DEMO="$(mktemp -d)/tarsc"
(cd protoc && go build -o "$TARSC_DEMO" ./cmd/tarsc)
"$TARSC_DEMO" --version
"$TARSC_DEMO" --list-langs
```

demo/run.sh 和[默认值示例](defaults.md)中的编译器选择表达式优先使用 TARSC_DEMO，然后是 TARSC_EXECUTABLE，最后才是 PATH。结束试用后执行 `unset TARSC_DEMO`。不要把临时编译器写到 SDK 锁文件中。

## 遇到 SHA256 mismatch

1. 检查 `env | grep '^TARSC_'`，特别是 TARSC_EXECUTABLE 和 TARSC_BIN。显式覆盖指向不匹配的二进制会直接失败。
2. 去掉两个覆盖后再次执行 --resolve。PATH 中不匹配的程序可以被跳过，匹配的共享缓存仍可使用。
3. 若提示 Missing tarsc，检查锁文件的版本、宿主机架构和文件名，再用项目脚本安装。只有来自同一批构建的包和锁才能通过校验。
4. 保留原锁与安装包，升级时一起更新。不要靠改摘要绕过版本检查。

## 同一台机器上切换版本

下面以支持版本管理的当前源码和 macOS、Linux 为例。先运行 `tarsc --help` 确认支持这些子命令。请在独立的工具目录操作，确保 PATH 上已有要登记的 tarsc。固定前缀安装使用 --prefix，以下不带前缀的命令管理用户目录下的另一套入口。团队工程仍以锁文件为准。

```bash
tarsc install
export PATH="$HOME/.tars/bin:$PATH"
tarsc list
tarsc --version
```

不传版本时，install 将正在执行的程序加入版本缓存并激活。list 显示当前平台的版本和二进制摘要，星号标识当前选择。默认缓存是 ~/.tars/versions，可以用 TARSC_CACHE_DIR 改到其他目录，切换前后应保持一致。需要目录链接和硬链接支持。

假设已有另一个缓存版本 1.0.0，以下步骤会切换后再恢复。若未缓存，可先在允许联网的环境执行 `tarsc install --version 1.0.0` 安装有签名的发布版，再切回原版本。若同一版本有多个构建，给 use 传 list 输出中完整的 VERSION@SHA256。

```bash
tarsc use 1.0.0
command -v tarsc
tarsc --version
tarsc list
tarsc rollback
command -v tarsc
tarsc --version
tarsc list
```

rollback 需要之前激活过另一个版本。切换后用 `command -v tarsc` 核对路径。如果仍指向 ~/.local/bin，调整 PATH 顺序并检查 TARSC_DEMO 等显式覆盖。`tarsc uninstall` 只移除托管入口，保留缓存。固定前缀安装的卸载步骤见[安装指南](install.md)。

## 团队离线分发和更新

准备可信的 tarsc.lock 和 assets 目录，保留 ZIP 的原始文件名。以下操作需要锁中所有平台的 ZIP 和全新的 stage/tarsc-sdk 目标目录。只需要当前构建机时使用[离线 CI 示例](examples.md)中的 resolve 即可。

```bash
tarsc share --lock tarsc.lock
tarsc bundle --lock tarsc.lock --assets assets --prefix stage
```

share 需要当前程序与锁匹配，或缓存中已有匹配程序。它打印可用路径，不负责下载。bundle 校验各平台 ZIP 和解压后的二进制摘要，生成包含平台目录和解析脚本的 stage/tarsc-sdk，可交给离线构建机。请勿手改摘要来绕过不匹配。

指定版本安装、检查更新和更新锁文件都需要可信的发布签名公钥。直接从源码构建的程序可能没有内置发布公钥。若出现 `configure a trusted Ed25519 TARSC_PUBLIC_KEY`，请向发布维护者核对公钥，按要求将 32 字节公钥的十六进制表示设置到 TARSC_PUBLIC_KEY，或使用项目提供的可信安装包。

联网维护时，先用 `tarsc check-update` 查看当前版本和最新稳定版。`tarsc upgrade` 更新用户托管版本。`tarsc update-lock --lock tarsc.lock` 修改项目锁文件，执行前保留旧锁，执行后对比提交、平台清单和摘要，验证生成结果再随工程提交。升级用户工具与更新项目锁是两项独立操作。离线构建设置 TARSC_OFFLINE=1，缺少资源时补齐缓存或指定 --assets。

## 如何回退

1. 升级前保存编译器包、项目锁、SDK 版本、生成参数和上次通过验证的 IDL。
2. 若生成结果、编译或调用异常，恢复同一批锁和工具，检查 PATH 及 `TARSC_EXECUTABLE`、`TARSC_BIN` 是否仍指向新程序。
3. 在空目录重新生成并编译，复测失败用例和新旧两端互调。旧工具的恢复步骤见[迁移指南](migration.md#回退)。

## 从空目录准备移动端和 C 运行库

先按[获取示例](getting-started.md)准备 docs、go、protoc。在同一父目录执行 `export TARS_ROOT="$PWD"` 和 `export PATH="$TARS_ROOT/protoc:$PATH"`。编译器能生成文件并不代表对应 SDK 已安装。

| 用途 | 已核对的公开源码 | 本手册工程用到的运行库 |
| --- | --- | --- |
| Android TCP 客户端 | [TarsJava 6792788](https://github.com/TarsCloud/TarsJava/tree/6792788f1b955aa57d2ca4ab3452988fd89e5d00) 缺少 tars-android、tars-codec | TarsJava fd90621 的两个 2.0.0 JAR，可由[离线 ZIP 或 Maven Local](../tarsandroid/install.md)取得 |
| Swift | [TarsTup 0ee48ea](https://github.com/TarsCloud/TarsTup/tree/0ee48eae9ca7321e81991a8222e57d6e7c07906d) 缺少 tup-swift | [Codable](others.md) 仅需 Foundation。二进制需要 TarsTup 29c605b 的 tup-swift |
| C、Objective-C | 同一公开 TarsTup 提供 tup-c 和 JceObjectV2.h | C 旧版需[显式设置 char 符号](../tarsc-runtime/c.md)。[Objective-C](../tarsios/migration.md) 的 TarsObjectV2.h 来自 29c605b |

**仅有公开源码时**，可在空的 tup 路径检出以下版本，先运行 C、Swift 模型和 Objective-C 模型。此组合无法运行 Android TCP 或 TarsKit 二进制示例。

```sh
git clone https://github.com/TarsCloud/TarsTup.git tup
git -C tup checkout --detach 0ee48eae9ca7321e81991a8222e57d6e7c07906d
```

**有配套源码时**，从 SDK 提供方取得包含以下提交的 Git 仓库或导出的源码包。这里的两个开发提交尚未在上述公开分支提供，不能直接对公开检出执行 checkout。将 JAVA_SOURCE 和 TUP_SOURCE 设为有这些提交的本地仓库绝对路径。在另一个空目录执行以下命令，可避免带入已有构建产物。已拿到带目录前缀的配套源码包时，可在空目录依次执行 `tar -xzf TarsJava-fd90621.tar.gz` 和 `tar -xzf TarsTup-29c605b.tar.gz`，设置 TARS_ROOT 为该目录，跳过以下导出命令。只需要一种 SDK 时只准备对应目录。

```sh
export TARS_ROOT="$PWD"
mkdir java tup
git -C "$JAVA_SOURCE" archive fd90621fcb0191913b26a4f251701c676a115bb9 | tar -xf - -C java
git -C "$TUP_SOURCE" archive 29c605b36229c91c90cbd3cd6f1a6fb13799a55b | tar -xf - -C tup
test -f java/tars-android/build.gradle.kts
test -f tup/tup-swift/Package.swift
```

若把 SDK 放在单独的目录，运行 Go 服务时还需将 TARSGO_DIR 指向 TarsGo 根目录，TARSC_DEMO 指向宿主机编译器绝对路径。
