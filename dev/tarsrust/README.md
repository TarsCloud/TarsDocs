# TarsRust 开发指南

> TarsRust 处于早期实验阶段，API 可能发生不兼容变更，请勿用于生产环境。

[TarsRust](https://github.com/TarsCloud/TarsRust) 基于 Tokio 提供异步 RPC。先运行[本地 Hello World](../../hello-world/tarsrust.md)，再用[独立工程](tarsrust.md)修改业务逻辑。需要从自己的 IDL 生成接口时，参考 [Cargo 与 tarsc](tarsc.md)。

## 代码结构

| Crate | 何时需要阅读 |
| --- | --- |
| `tars` | 查看对外导出的 API |
| `tars-core` | 查找请求上下文、错误类型、基础编解码 |
| `tars-protocol` | 理解 RPC 请求包和响应包 |
| `tars-transport` | 排查连接、收发及过滤器问题 |
| `tars-rpc` | 查找 Application、Communicator 和服务代理 |
| `tars-registry` | 查看地址解析与注册中心相关实现 |
| `tars-util` | 查找配置等辅助工具 |

`hello-rs` 直接使用工作区内的多个 crate，适合跟踪一次请求。客户端从[代理](client.md)发起调用，服务端由[适配器和服务实现](server.md)处理请求。跨语言场景请使用 [interop](interop.md) 中同一份 IDL，避免仅凭对象名判断接口兼容。

更多内容：[安装](install.md) · [配置](config.md) · [测试部署](deploy.md) · [示例](../../demo/tarsrust/README.md) · [常见问题](faq.md)。
