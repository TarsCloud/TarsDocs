# Android 使用指南

工程接入、示例与排错见[开发指南](../tarsandroid/README.md)。

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 JDK 21 和 [Android 运行库](../tarsandroid/install.md)。这里生成直连客户端。

## 在已有项目中生成代码

```sh
tarsc --android_out=client:gen/android Hello.tars
```

默认模式只提供 Java 数据类型和编解码。这里加 client 生成 prx/TestApp/HelloPrx.java 和 User.java，依赖 tars-android 与 tars-codec。客户端模式不支持自定义第三方 extends-package。将 gen/android 作为源码根。多模块保留包名大小写，检查生成的 cnst 和代理是否同名。

## 直接运行完整示例

在 Tars 工作区的 `docs/dev/tarsc` 目录按[运行环境](demo/README.md)准备依赖。先启动 `bash demo/run.sh server`，再在另一终端运行 `bash demo/run.sh android`。JVM 客户端应输出 `Hello, Tars 42`。应用接入从[模拟器调用](../tarsandroid/quickstart.md)开始，再接入[异步请求](../tarsandroid/client.md)。

## 接入共享 IDL

按[多文件构建](multi-file.md)列出输入，按[命名规则](naming.md)检查冲突。多个团队分别发布时请[锁定依赖版本](multi-team.md)。

[生成选项](options.md) · [输出清单与代码示例](others.md) · [常见问题](faq.md)
