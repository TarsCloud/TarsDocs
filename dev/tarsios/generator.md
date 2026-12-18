# 根据数据格式选择生成模式

在 [Hello.tars](../tarsc/Hello.tars) 所在目录运行需要的命令。不同模式输出到各自的目录，避免同一 Target 编译两份 User。

```sh
tarsc --swift_out=models_only:gen/json Hello.tars
tarsc --swift_out=codec_only:gen/binary Hello.tars
tarsc --objc_out=models_only:gen/objc Hello.tars
tarsc --compat=tars2oc --arc --dir=gen/legacy Hello.tars
```

| 输出目录 | 应加入工程的代码 | 适用范围 |
| --- | --- | --- |
| gen/json | TestApp/TestAppTypes.swift | Foundation Codable |
| gen/binary | TestApp/HelloTypes.swift | 链接 TarsKit，读写字段流 |
| gen/objc | TestAppHello.h 和 .m | NSObject 属性模型 |
| gen/legacy | TestAppUser.h 和 .m | 旧 TarsObjectV2 运行库，示例启用 ARC |

Swift 的 models_only 和 codec_only 互斥。多个模块定义了同名 User 时，JSON 可选择 namespaced，二进制按 [Target 隔离](modules.md)。Objective-C 的模型与兼容对象还可能共享同一个全局类名。

[Swift](../tarsc/swift.md) 默认模式生成的调用代码要求额外运行时，当前 TarsKit 只实现字段编解码。[Objective-C](../tarsc/objc.md) 默认代理为占位实现。接入模型时显式指定模式，避免把未使用的代理加入构建。
