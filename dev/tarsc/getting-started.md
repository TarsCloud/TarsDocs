# 获取示例与接入独立项目

## 已有业务工程，只需要生成代码

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 保存到项目根目录，然后从[语言速查表](README.md)选择一条命令。仅生成代码无需下载 Tars 总仓库。先写入独立目录，避免覆盖手写文件。

```sh
tarsc --cpp_out=gen/cpp Hello.tars
```

如果项目有 tarsc.lock 或已有构建任务，先查看[项目版本选择](versions.md)，再决定是否替换原有命令。

## 从哪份最小工程开始

| 目标 | 保存到新目录的文件 | 首次验证 |
| --- | --- | --- |
| [Go](go.md) | 两个 IDL、server.conf、server.go、client.go | 按下节分别编译服务端和客户端 |
| [Java](java.md) | Hello.tars 和 [pom.xml](demo/maven/pom.xml) | 执行 Maven 生成与编译步骤，检查 HelloPrx.class |
| [TypeScript](typescript.md) | 两个 IDL、[client.ts](demo/client.ts)、[tsconfig.json](demo/tsconfig.json) | 先编译，再连接 Go 双接口服务 |
| [Rust](rust.md) | 两个 IDL、[Cargo 模板](demo/Cargo.toml.in)、[客户端](demo/client.rs)、[服务端](demo/server.rs) | 按 Rust 页调整路径后执行 `cargo check --bins` |

表中的两个 IDL 是 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)。其他语言可从[示例入口](demo/README.md)复制对应文件，生成目录和编译选项见[运行脚本](demo/run.sh)。

## 从独立 Go 项目开始

只需要已安装的 tarsc、Go 1.21+ 和一份 TarsGo 源码。下面以本次验证使用的 TarsGo 提交为例。已有兼容的 TarsGo 时直接将 TARSGO_DIR 指向其 go.mod 所在目录。

```sh
git clone https://github.com/TarsCloud/TarsGo.git TarsGo
git -C TarsGo checkout --detach 03fd9f416567a321df57c6a7930cf56964412ef9
export TARSGO_DIR="$PWD/TarsGo"
mkdir hello-project
cd hello-project
go mod init example.com/hello
go mod edit -replace "github.com/TarsCloud/TarsGo=$TARSGO_DIR"
```

在 hello-project 下保存 [Hello.tars](Hello.tars)、[UserService.tars](UserService.tars) 和 [server.conf](demo/server.conf)。创建两个子目录，分别将 [server.go](demo/server.go) 和 [client.go](demo/client.go) 保存为 `cmd/server/main.go` 和 `cmd/client/main.go`。最终目录如下：

```text
hello-project/
├── go.mod
├── Hello.tars
├── UserService.tars
├── server.conf
└── cmd/
    ├── server/main.go
    └── client/main.go
```

在项目根目录执行，首次构建需要取得 Go 依赖。

```sh
tarsc --go_out=gen/go Hello.tars UserService.tars
go build -mod=mod -o hello-server ./cmd/server
go build -mod=mod -o hello-client ./cmd/client
./hello-server --config=server.conf
```

在另一个终端进入同一目录执行 `./hello-client`，预期打印 `Hello, Tars 42`。按 Ctrl+C 停止服务。若使用自己的 go.mod 模块名，请同步调整两个入口中的 import 路径。Java 用户参见 [Maven 独立工程](java.md)，另有 [TypeScript](typescript.md) 和 [Rust](rust.md) 的独立项目步骤。

## 从 Tars 总仓库直接运行

已有工作区时跳过 clone，在总仓库根目录初始化所需子模块。以下命令适用于新检出且已包含本手册的版本。若当前版本还没有 demo 目录，请使用包含本手册的 docs 检出，并设置 TARS_ROOT。

```sh
git clone https://github.com/TarsCloud/Tars.git
cd Tars
git submodule update --init docs go protoc
```

已有编译器可以省去 protoc。根据目标执行下表中对应的命令。使用 Go 服务或 Go 客户端联调时还需要 go 子模块。只运行 C、C#、Swift 和 Objective-C 的本机检查无需 Go 服务。

| 目标 | 在总仓库根目录增加的准备工作 |
| --- | --- |
| C++ | `git submodule update --init --recursive cpp`，按 [TarsCpp 指南](../tarscpp/tarsc.md)编译，其他构建目录用 TARSCPP_BUILD_DIR，已安装的 SDK 用 TARSCPP_INSTALL |
| Java、Kotlin、Android | `git submodule update --init java`，然后[构建 JAR](versions.md) |
| Rust | `git submodule update --init rust`，准备 Cargo |
| PHP | `git submodule update --init php`，再执行 `git -C php submodule update --init tars-client tars-server tars-extension`，为 PHP CLI 安装扩展 |
| C | `git submodule update --init tup`，使用 tup-c |
| Node.js、TypeScript | 按[运行环境](demo/README.md)安装 npm 依赖 |
| Python | 安装 [TarsPython wheel](../tarspython/install.md)，不要求本地构建全部 Python 源码 |
| C#、Swift、Objective-C | 按[运行环境](demo/README.md)准备对应编译器和运行时 |

## 只检出了 docs

在 docs 仓库根目录操作。TARS_ROOT 指向外部 Tars 总仓库，与 docs 无需相邻。仅生成代码时无需设置 TARS_ROOT。单独的 Go 或 Rust 源码可分别设置 TARSGO_DIR 或 TARSRUST_DIR，值均为绝对路径。

```sh
cd dev/tarsc
bash demo/run.sh server
```

在另一终端进入同一个 dev/tarsc 目录，设置相同的环境变量，执行 `bash demo/run.sh go`，应看到 `Hello, Tars 42`。按 Ctrl+C 停止服务。

若提示 Missing .../go/go.mod，检查 TARSGO_DIR 或 TARS_ROOT。手动运行两个终端的方式见[运行完整示例](demo/README.md)。
