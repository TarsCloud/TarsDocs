# 编译器版本与 SDK 锁文件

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

预览版 ZIP 可能只在团队内部提供。若默认下载渠道没有该版本，请向维护者取得与锁文件同批的 ZIP，按下节离线安装。源码直接 go build 显示的 2.0.0-dev 不能替代这些锁定程序。

对于本手册中直接以 `tarsc` 开头的命令，若希望复用已经构建的 TARSC_DEMO，可在当前终端运行 `export PATH="$(dirname "$TARSC_DEMO"):$PATH"`（文件名需为 tarsc），再用 `command -v tarsc` 确认路径。这个操作会影响后续普通命令。只想切换单条命令时，把开头的 `tarsc` 换成 `"$TARSC_DEMO"` 即可。

## 换版本前要重新验证什么

- 编译前搜索整数默认值和常量链。当前源码会拒绝目标类型越界、无效八进制和未声明的枚举数字。以前写的 `010` 会按 8 生成，详见[默认值速查](defaults.md)。

以下行为对应本仓库当前源码。使用锁定版时，建议保留这些兼容措施。

- 按 tag 升序声明结构体字段。当前源码修正了包括 JS 和 TS 在内的多个生成器的二进制读写顺序。升级编译器后要重新生成，旧数据请先[离线互读](debug.md)。
- [常量与默认值](defaults.md)支持在当前示例中使用常量链和转义文本。JS 和 TS 的 string 模式会将导出的 long 常量从 number 改为 string，重新生成后需检查调用方的数值运算。
- JS 和 TS 对直接 long 字段的二进制写入增加[十进制与范围检查](types.md)。调用方应在输入处校验，避免依赖旧版的截断行为。
- [Java 超大结构体](java.md)在全参构造超限时保留无参构造。[Kotlin 超大结构体](kotlin.md)可能改用普通类。升级后检查构造、copy 和解构用法，实际加载生成类。

## 在哪里查 SDK 的锁

下表以 Tars 总仓库根目录为起点。本次检出的四个 SDK 均锁定 `1.1.0-dev.2`，其编译器提交为 `f289ab1`。其他检出请打开对应锁文件确认。SDK 安装脚本会下载或复用匹配的缓存，附加 `--resolve` 只打印本地匹配程序的路径。

| SDK | 锁文件 | 本地检查 |
| --- | --- | --- |
| C++ | `cpp/tarsc.lock` | `sh cpp/scripts/install-tarsc.sh --resolve` |
| Java、Kotlin、Android | `java/tarsc.lock` | `sh java/scripts/install-tarsc.sh --resolve` |
| Go 的 tars2go 启动器 | `go/tars/tools/tars2go/tarsc.lock` | `sh go/tars/tools/tars2go/scripts/install-tarsc.sh --resolve` |
| Rust | `rust/tarsc.lock` | `sh rust/scripts/install-tarsc.sh --resolve` |

团队发布时请同时记录二进制摘要和提交。`1.0.0` 可用于 Hello 示例，但没有本手册演示的 [case 子命令](tools.md)。对 C++ 染色有要求时请核对[代理生成结果](routing.md)。同样的 IDL 能编译通过，也可能有不同的运行时行为。

## 选择版本前先看这几个差异

| 功能 | 1.0.0 | 1.1.0-dev.2 | 含字段编号修复的工作区源码 |
| --- | --- | --- | --- |
| Hello 生成 | 支持 | 支持 | 支持 |
| case 与 tars2case | 不支持 | 支持 | 支持 |
| C++ 代理写入 STATUS_GRID_KEY | 不写入 | 四种调用路径均写入 | 同左 |
| JVM 生成方法超过 255 个参数槽位 | 可能到编译时才失败 | 同左 | 含 JVM 检查的版本在生成前报告超限，见[参数槽位](idl.md) |
| RPC 方法超过 255 个参数 | 可能生成不可用的代码 | 同左 | 含参数检查的版本在生成前报错 |
| struct 字段编号 256 | 可以生成，后续可能失败 | 同左 | 在语义检查时报错 |
| 结构体只使用 255 时的 free 输出 | 可能包含 256-max | 包含 256-max | 只列出 0-254 |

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
