# Rust 服务配置与治理

[hello-rs](../../demo/tarsrust/README.md) 使用 `Application::from_args()`。传入 `--config` 后，程序从配置查找对象对应的适配器。以下内容保存为 TarsRust 根目录下的 `hello.conf`，先停止占用 10987 端口的进程。

```text
<tars>
  <application>
    <server>
      app=Test
      server=HelloServer
      localip=127.0.0.1
      local=tcp -h 127.0.0.1 -p 16009 -t 3000
      logLevel=INFO
      gracedowntimeout=3000
      <Test.HelloServer.HelloObjAdapter>
        endpoint=tcp -h 127.0.0.1 -p 10987 -t 60000
        servant=Test.HelloServer.HelloObj
        protocol=tars
        maxconns=100
        queuecap=1000
      </Test.HelloServer.HelloObjAdapter>
    </server>
  </application>
</tars>
```

```sh
RUST_LOG=info cargo run --locked -p hello-rs --bin hello-server -- --config=hello.conf
```

看到 `started from --config` 后，在另一个终端运行[客户端](../../hello-world/tarsrust.md)。`local` 是管理地址，`endpoint` 才是业务地址。更改业务端口时要同步修改直连客户端。`maxconns` 和 `queuecap` 分别限制连接数和队列容量，示例值仅供本机调试。

## 从直连到服务发现

直连时对象名包含 `@tcp ...`。使用服务发现时，先在通信器上通过 `set_registrar` 设置地址解析实现，再用逻辑对象名创建代理。`hello-rs` 的回归测试用 `DirectRegistrar` 提供固定端点，并通过 `set_filters` 添加客户端中间件。运行以下测试可独立验证这条调用路径。

```sh
cargo test --locked -p hello-rs --test runtime_regression p1_registry_discovery_and_client_filter_middleware_work
```

该测试不访问真实的 Tars 注册中心。接入实际环境时还需确认注册中心可达、对象已注册且返回的地址能从客户端访问。示例使用 `tracing_subscriber` 输出日志，平台日志采集和统计上报需要在目标环境分别验证。
