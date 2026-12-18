# Android 客户端

Java 和 Kotlin 应用可通过 TarsClient 直连 Tars v1 TCP 服务。客户端按对象名连接指定地址，不提供注册中心发现或服务端监听。

首次接入请先核对[配套版本](../tarsc/versions.md)。TarsJava 6792788 缺少两个运行库。已有工程从[安装运行库](install.md)开始，新工程可直接[构建 APK](app.md)。只需要数据交换时先跑[离线编解码](codec.md)。

## 本章目录

- [安装运行库](install.md)
- [运行 Hello](quickstart.md)
- [从空目录构建 APK](app.md)
- [生成模型和代理](generator.md)
- [离线编解码](codec.md)
- [异步请求与输出参数](client.md)
- [Kotlin 协程与页面状态](kotlin.md)
- [连接与生命周期](connection.md)
- [超时、取消与异常](exception.md)
- [跨语言联调](integration.md)
- [发布前检查](best-practices.md)
- [从旧 Agent 迁移](migration.md)
- [用户列表查询](examples.md)
- [Android 排错](faq.md)
