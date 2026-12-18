# Objective-C 模型接入

在空目录准备 [Hello.tars](../tarsc/Hello.tars) 和 [main.m](../tarsc/demo/main.m)。安装 Xcode Command Line Tools，在 macOS 执行以下命令。

```sh
tarsc --objc_out=models_only:gen/objc Hello.tars
clang -fobjc-arc -framework Foundation -Igen/objc gen/objc/*.m main.m -o app
./app
```

预期输出 `1 Tars`。在 Xcode 将 TestAppHello.h 和 .m 加到工程，确认 .m 的 Target Membership 包含应用、Compile Sources 中只编译一次，开启 ARC 并链接 Foundation。应用已有 main 时只复制对象操作部分。引入 TestAppHello.h 后用 [TestAppUser](../tarsc/objc.md) 的 no 和 name 读写数据。

若链接报找不到 OBJC_CLASS，先检查 .m 是否参与当前目标编译。若多个静态库重复定义同一模型，让公共库统一编译，业务库只引用头文件。models_only 不提供 TUP 编解码，默认代理仍为占位实现。处理命名参数见[旧版 TUP](tup.md)，已有网络层请参见[旧工程迁移](migration.md)。使用 ARC 生成兼容类时必须加 --arc，不能把默认的手动内存管理实现直接放进 ARC 目标。
