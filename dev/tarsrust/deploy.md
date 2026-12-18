# 构建和部署 Rust 测试服务

本节以 `hello-rs` 为例，演示如何构建发布包并在测试节点验证服务。部署到其他环境前，请按目标环境调整监听地址、端口和日志目录。

在 TarsRust 根目录准备[示例配置](config.md)中的 `hello.conf`，先停止已有服务。确认可执行文件的目标架构、操作系统和动态库与测试节点一致。

```sh
cargo build --locked --release -p hello-rs --bins
./target/release/hello-server --config=hello.conf
```

在另一终端执行 `./target/release/hello-client`。确认三条响应及 `x-server` 状态。直连成功后用 Ctrl+C 停止服务。

## 准备测试包

以下命令将二进制文件重命名为与服务名一致的 `HelloServer`，配置文件由目标环境单独提供。

```sh
stage=$(mktemp -d)
mkdir "$stage/HelloServer"
cp target/release/hello-server "$stage/HelloServer/HelloServer"
tar -czf "$stage/HelloServer.tgz" -C "$stage" HelloServer
tar -tzf "$stage/HelloServer.tgz"
echo "$stage"
```

解包后用 `./HelloServer/HelloServer --config=/absolute/path/to/hello.conf` 验证入口。示例配置绑定本机回环地址，远程测试时应改为测试节点实际可达的业务地址，并限制管理端口访问范围。

## 接入平台前检查

- 在测试环境确认平台支持启动该原生可执行文件，启动参数能传入框架配置路径。这里未假设平台已有 Rust 专用模板。
- 核对应用名、服务名和 `Test.HelloServer.HelloObj`。检查平台分配的监听地址，分别验证进程启动、直连调用和注册中心寻址。
- 检查节点心跳、日志、停止及重启。保留上一个可用包和配置。发现注册失败或 RPC 错误时停止扩大发布，回退后重新验证。

本机直连只验证二进制和 RPC 路径，不能据此确认平台接入成功。
