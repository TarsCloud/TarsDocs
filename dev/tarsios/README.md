# iOS 接入选择

| 需求 | 入口 | 可以验证的结果 |
| --- | --- | --- |
| JSON 或本地模型 | [Swift 模型](../tarsc/swift.md) | Codable 往返及枚举异常 |
| Tars 字段二进制 | [Swift Package 与 TarsKit](swift.md) | 标量和字节向量 |
| Objective-C 工程 | [Foundation 与 ARC](objc.md) | 模型初始化与属性访问 |
| 已经使用 TUP | [迁移](migration.md) | 核对运行库、类名和历史报文 |

先在 macOS 命令行验证，再在应用目标检查签名、架构、网络和生命周期。命令行结果不能证明真机 RPC 已接通。

进阶示例见[Swift 同名模型与二进制互通](modules.md)。
