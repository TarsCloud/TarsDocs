# TarsPython 开发指南

TarsPython 通过原生扩展 `tars.kernel` 调用 TarsCpp。Python 负责业务逻辑，生成的代理和服务接口负责参数编解码，底层运行时负责网络通信。部署前要确认运行环境能加载对应的原生库。

| 目标 | 从这里开始 |
| --- | --- |
| 在本机验证一次 RPC | [安装 wheel](install.md) → [运行 HelloServer](../../hello-world/tarspython.md) |
| 开发新服务 | [创建工程](tarspython.md) → [生成代码](tarsc.md) → [服务端](server.md) → [客户端](client.md) |
| 接入平台 | [配置、日志与上报](config.md) → [打包发布](deploy.md) |
| 查找实现或排错 | [示例索引](../../demo/tarspython/README.md) · [常见问题](faq.md) |

本文档使用 [TarsPython 源码](https://github.com/TarsCloud/TarsPython) 中的 `example/HelloServer`。命令以 Unix shell 为例。单独克隆 TarsPython 时，直接从该仓库根目录开始。使用 Tars 总仓库时先进入 `python/`。

Python 绑定暴露的接口以所用 wheel 为准。涉及并发的业务要单独保护共享状态，不能依赖解释器全局锁保证多步操作的原子性。
