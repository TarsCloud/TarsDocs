# Android 客户端

没有现成工程时，请先按[配套版本](../tarsc/versions.md)取得 SDK，再从[空目录构建 APK](app.md)。公开的 TarsJava 6792788 不含这两个运行库。

应用通过 TarsClient 直连 Tars v1 TCP 服务。先[构建运行库](install.md)，用[同一份 IDL](../tarsc/android.md)生成 Java 类，再[运行 Hello](quickstart.md)。Java 和 Kotlin 都可以调用这些类。客户端没有服务端监听或注册中心发现逻辑。

需要接入业务时查看[异步请求及生命周期](client.md)和[排错](faq.md)。已有旧 Agent 的工程需迁移调用点，不要混用两套代理。
