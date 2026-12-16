# Rust Hello World

> TarsRust 目前为实验版本。此示例使用本机直连，无需注册中心。

完成[环境准备](../dev/tarsrust/install.md)后，在两个终端进入同一 TarsRust 根目录。确认本机 10987 端口空闲。

## 终端一：启动服务端

```sh
cargo run --locked -p hello-rs --bin hello-server
```

看到以下输出后保持进程运行。

```text
hello-server: Test.HelloServer.HelloObj listening at tcp://127.0.0.1:10987
```

## 终端二：发起调用

```sh
cargo run --locked -p hello-rs --bin hello-client
```

预期结果如下，省略了每行末尾的地址和状态信息。

```text
hello(1, "alice") -> "hello#1 alice"
hello(2, "bob") -> "hello#2 bob"
hello(42, "world") -> "hello#42 world"
```

检查 `status` 中是否带有 `"x-server": "hello-rs"`。客户端最后还会执行一次单向调用，无需等待第四条回复。用 Ctrl+C 停止服务。

## 更换端口

服务端接收 `主机:端口`，客户端接收一整段 Tars 端点字符串。以下两条命令仍需分别在两个终端运行。

```sh
cargo run --locked -p hello-rs --bin hello-server -- 127.0.0.1:11087
cargo run --locked -p hello-rs --bin hello-client -- "tcp -h 127.0.0.1 -p 11087"
```

下一步：[创建自己的工程](../dev/tarsrust/tarsrust.md)或[改用配置文件启动](../dev/tarsrust/config.md)。
