# 生成代码与目录布局

把 [Hello.tars](../tarsc/Hello.tars) 和 [UserService.tars](../tarsc/UserService.tars) 保存到同一空目录，执行以下命令。

```sh
tarsc --csharp_out=Generated Hello.tars UserService.tars
```

每个模块对应一个命名空间。本例生成 TestApp 和 Demo 两个目录。以 TestApp 为例：

| 文件 | 用途 |
| --- | --- |
| Hello.cs | User 的属性和字段读写方法，接口签名 |
| TarsCodec.cs | 该模块的输入输出流、属性标记及辅助类型 |
| HelloPrx.cs | 将方法参数编码并交给用户绑定的委托 |
| HelloServant.cs | 根据方法名分发到本地实现，编码返回值 |

同一模块的文件一起编译。保留两个模块各自的 TarsCodec.cs，引用时使用 `TestApp.TarsOutputStream` 或 `Demo.TarsOutputStream`。不要在两个项目中重复编译同一套类型再互相引用。

代理的同步和异步委托需分别设置。生成文件不包含可直接连接服务器的传输实现，也不会启动监听。只需要数据交换时可直接调用[模型读写方法](codec.md)。需要旧版 Tup.Tars 基类时另见[兼容生成](migration.md)。
