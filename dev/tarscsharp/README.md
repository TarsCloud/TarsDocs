# C# 开发指南

新项目按[控制台工程](quickstart.md)运行 Hello，再看[字段编解码](codec.md)和[传输适配](transport.md)。生成选项见 [C# 生成器](../tarsc/csharp.md)。

原生模式在同一命名空间提供模型、编解码、代理和分发基类。旧 Tup.Tars 项目先用 [tars2cs 兼容模式](../tarsc-other-tools.md)核对属性名称和运行库。使用旧包时不要混入原生 TarsCodec.cs。需要 Unity 或其他裁剪运行时时先在目标框架验证编译、反射及异步行为。

进阶示例见[.NET 独立类库、out 参数与批量调用](projects.md)。
