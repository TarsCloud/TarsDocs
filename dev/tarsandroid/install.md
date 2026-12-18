# 给 Android Studio 工程添加运行库

没有现成工程时，请先按[配套版本](../tarsc/versions.md)取得 SDK，再从[空目录构建 APK](app.md)。公开的 TarsJava 6792788 不含这两个运行库。

先检查 TarsJava 检出中是否有 tars-android、tars-codec 和 gradlew。没有这些模块的版本不能执行下列任务。使用 JDK 21，在包含这两个模块的 TarsJava 根目录执行。若涉及编译器锁，先按[版本选择](../tarsc/versions.md)准备工具。

```sh
./gradlew :tars-android:test :tars-android:offlineZip
```

解压 tars-android/build/distributions 下的 ZIP，将同版两个 JAR 放进应用模块 app/libs。以下以 2.0.0 为例，在 app/build.gradle.kts 使用实际文件名。

```kotlin
dependencies {
    implementation(files("libs/tars-android-2.0.0.jar", "libs/tars-codec-2.0.0.jar"))
}
```

两个 JAR 使用 Java 8 字节码。不要同时引入完整 TarsJava RPC、tars-common-api 或旧 TUP 包。若使用 Maven 本地仓库，可改为在 TarsJava 下运行 `./gradlew :tars-codec:publishToMavenLocal :tars-android:publishToMavenLocal`，消费工程启用 mavenLocal() 后只声明 `implementation("com.tencent.tars:tars-android:2.0.0")`。

在 app/src/main/AndroidManifest.xml 的 manifest 内、application 外声明权限。

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

然后按[快速入门](quickstart.md)生成代码和构建 APK。
