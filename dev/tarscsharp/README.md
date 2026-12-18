# C# 编解码与协议开发指南

新建 .NET 工程可直接使用生成的模型和字段编解码器。已有 Tup.Tars 项目从[旧版迁移](migration.md)开始。两套代码的基类、属性名和报文格式不同。

当前没有配套的 C# 网络 RPC 客户端或服务端运行库。[控制台示例](quickstart.md)把代理绑定到同一进程内的 Dispatch，不建立连接。[传输适配说明](transport.md)仅供已有网络层的项目参考。

## 本章目录

- [准备 .NET 环境](install.md)
- [运行本地示例](quickstart.md)
- [生成代码与目录布局](generator.md)
- [类型与默认值](types.md)
- [结构体编解码](codec.md)
- [旧版 TUP 数据包](tup.md)
- [共享类库与本地分发](projects.md)
- [跨语言字节校验](compatibility.md)
- [从 tars2cs 迁移](migration.md)
- [用户列表与字典往返](examples.md)
- [C# 排错](faq.md)
- [附录：自定义传输的边界](transport.md)
