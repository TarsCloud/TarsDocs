# iOS 开发指南

先按数据格式选生成模式。Swift 和 Objective-C 共用 IDL，但生成的类型和依赖不同。这里没有可直接调用远端服务的 RPC 客户端。

| 需要处理的数据 | 推荐入口 | 依赖 |
| --- | --- | --- |
| JSON | [Swift Codable](codable.md) | Foundation |
| Tars 二进制字段 | [Swift Package](swift.md) | 配套 TarsKit，仅标量和字节向量 |
| Objective-C 本地对象 | [模型与 ARC](objc.md) | Foundation |
| 历史 TUP 报文 | [旧工程迁移](migration.md) | 匹配的生成代码、头文件和运行库 |

## 本章目录

- [Xcode 与运行库](install.md)
- [运行第一个模型](quickstart.md)
- [选择生成模式](generator.md)
- [字段和类型映射](types.md)
- [Swift Package 与 TarsKit](swift.md)
- [Codable 与 JSON](codable.md)
- [二进制字段与兼容性](codec.md)
- [按 Target 隔离模型](modules.md)
- [Objective-C 模型与 ARC](objc.md)
- [Objective-C 与旧版 TUP](tup.md)
- [旧工程迁移](migration.md)
- [在应用中展示用户](examples.md)
- [iOS 排错](faq.md)
