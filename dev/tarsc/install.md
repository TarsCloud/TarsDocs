# 安装与升级

先执行 `tarsc --version`。已有可用版本就可以直接进入[五分钟上手](quickstart.md)。

- **第一次安装**。根据系统选择下方一种方式。安装后执行 `tarsc --list-langs`，确认包含目标语言。
- **已有项目**。如果项目提供 `tarsc.lock` 和安装脚本，使用[项目锁定的版本](#使用项目锁定的版本)。升级前先查[版本差异](versions.md)。

## 选择安装渠道

### macOS 或 Linux 使用 Homebrew

```sh
brew tap tarscloud/tap
brew install tarscloud/tap/tarsc
tarsc --version
```

若提示需要信任，请先检查 [Formula](https://github.com/TarsCloud/homebrew-tap/blob/main/Formula/tarsc.rb)。后续升级使用 `brew upgrade tarscloud/tap/tarsc`，卸载使用 `brew uninstall tarscloud/tap/tarsc`。

### Debian 或 Ubuntu 使用 APT

需要 curl 和 GnuPG。下载并阅读脚本后再执行。它会配置 Tars 专用的 APT 源并安装稳定版。核对脚本中的签名密钥指纹 `AF305210D15678E464353944F8970F70B81937DC`。

```sh
curl -fL https://github.com/TarsCloud/protoc/releases/latest/download/install-apt.sh -o install-apt.sh
less install-apt.sh
sudo sh install-apt.sh
tarsc --version
```

后续使用 `sudo apt update` 和 `sudo apt install --only-upgrade tarsc`。卸载使用 `sudo apt remove tarsc`。

### Windows 使用 WinGet 或 ZIP

先运行 `winget show --id TarsCloud.Tarsc -e`。仅在源中能查到对应包时执行 `winget install --id TarsCloud.Tarsc -e`。若找不到条目，使用发布页的 windows-amd64 或 windows-arm64 ZIP。发布资产中的 winget.zip 是清单，不能当作编译器运行。

### 核对 ZIP

包含 `tarsc.lock` 和 `scripts/install-tarsc.sh` 的项目优先使用随项目提供的安装脚本。新版脚本默认从 CNB Maven 下载并按锁文件校验 ZIP 和可执行文件。离线安装时，按锁文件的 `file` 字段命名 ZIP。例如 v1.1.2 的 Linux x86_64 包应命名为 `tarsc-v1.1.2-linux-amd64.zip`。

在[发行页](https://github.com/TarsCloud/protoc/releases)下载宿主机对应的压缩包和校验清单。以 [v1.0.0](https://github.com/TarsCloud/protoc/releases/tag/v1.0.0) 为例，Linux x86_64 下载 linux-amd64，Apple Silicon 选择 darwin-arm64。在同一发布页取得 SHA256SUMS，对比文件名及完整的 64 位十六进制摘要。任选与系统匹配的一条命令。

```sh
sha256sum tarsc-v1.0.0-linux-amd64.zip
shasum -a 256 tarsc-v1.0.0-darwin-arm64.zip
```

```powershell
Get-FileHash .\tarsc-v1.0.0-windows-amd64.zip -Algorithm SHA256
```

摘要不一致时停止解压并重新核对来源、版本及 CPU 架构。包管理器安装成功后跳到[快速入门](quickstart.md)，手动安装请继续阅读。

## 从源码构建

使用 `case` 或 [C++ 路由状态写入](routing.md)前，先按[版本表](versions.md)确认支持。直接用 Go 构建时会采用源码默认版本字符串，项目锁还需核对摘要。

需要 Go 1.21 或更高版本。在 Tars 总仓库进入 `protoc` 子目录，或单独检出 [编译器源码](https://github.com/TarsCloud/protoc) 中与项目匹配的版本。要复现本指南中的当前源码行为，可在新目录执行 `git clone https://github.com/TarsCloud/protoc.git && git -C protoc checkout --detach 35db950659c4c50cd20b38a0421dc54b7c2c010c`，进入 protoc 后用 `git rev-parse --short HEAD` 确认提交前缀为 35db950。以下命令在含 `cmd/tarsc` 和 `go.mod` 的目录执行。

Linux、macOS：

```sh
go build -o tarsc ./cmd/tarsc
./tarsc --version
```

Windows PowerShell：

```powershell
go build -o tarsc.exe ./cmd/tarsc
.\tarsc.exe --version
```

只想临时试用时，后续命令把 `tarsc` 换成可执行文件的完整路径即可。

## 安装到用户目录

使用预编译程序时，按构建机操作系统和 CPU 架构选择 ZIP，核对可信来源提供的 SHA-256 后解压，进入解压目录。安装预编译程序无需 Go。下面的命令也适用于刚构建的程序。

### Linux 和 macOS

```sh
./tarsc install --prefix "$HOME/.local"
export PATH="$HOME/.local/bin:$PATH"
command -v tarsc
tarsc --version
tarsc --list-langs
```

需要长期使用时将 export 行加入当前 shell 的启动文件。安装目录所在文件系统需支持硬链接。

### Windows PowerShell

```powershell
.\tarsc.exe install --prefix "$HOME\Tars"
$env:Path = "$HOME\Tars\bin;$env:Path"
Get-Command tarsc
tarsc --version
tarsc --list-langs
```

以上 PATH 设置仅在当前终端生效。需要长期使用时，将用户目录下的 `Tars\bin` 加入用户环境变量 Path。

## 使用项目锁定的版本

在带有安装脚本的 SDK 根目录执行 `sh scripts/install-tarsc.sh`，Windows 执行 `.\scripts\install-tarsc.ps1`。离线安装分别追加 `--assets 目录` 或 `-Assets 目录`，目录内放同批次 ZIP。开发预览包可能只在内部镜像或本地提供。

从 v1.1.2 起，命令行会根据系统语言显示中文或英文。使用 `tarsc --lang=zh --help` 可临时指定中文。脚本若依赖英文提示，可设置 `TARSC_LANG=en`。

检查版本输出和语言列表。当前源码直接构建时显示 `2.0.0-dev`，本手册配套 SDK 锁定的程序显示 `1.1.2`，两者均列出 14 种内置语言。若 SDK 报摘要不匹配，按[常见问题](faq.md)核对锁文件和可执行文件。

## 升级与卸载

需要同时保留多个版本、切换或回退时，参见[用户托管版本与离线分发](versions.md)。

以下针对手动安装。先保留原安装包。在独立目录验证新版，再从原解压目录使用旧程序卸载，最后按上文安装新版。无锁安装需使用与已安装程序摘要一致的文件。Windows 请从安装目录外运行。

```sh
./tarsc uninstall --prefix "$HOME/.local"
```

```powershell
.\tarsc.exe uninstall --prefix "$HOME\Tars"
```

锁定版本的项目应一起更新锁文件和配套包，按项目脚本重新安装。接下来运行[第一个示例](quickstart.md)。
