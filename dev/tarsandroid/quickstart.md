# 从 JVM 到 Android 模拟器

只需本地读写模型时可跳过网络配置，直接做[离线编解码](codec.md)。

没有现成工程时，请先按[配套版本](../tarsc/versions.md)取得 SDK，再从[空目录构建 APK](app.md)。公开的 TarsJava 6792788 不含这两个运行库。

先按[运行环境](../tarsc/demo/README.md)准备 Go 和两个 JAR。在 docs/dev/tarsc 运行 `bash demo/run.sh server`，在另一个终端同目录执行 `bash demo/run.sh android`。预期输出 `Hello, Tars 42`。这一步运行的是 JVM [AndroidClient.java](../tarsc/demo/AndroidClient.java)。

## 在应用中调用

完成[运行库配置](install.md)，将 [Hello.tars](../tarsc/Hello.tars) 和 [UserService.tars](../tarsc/UserService.tars) 放到应用工程根目录。下面假设 app/src/main/java/prx 为生成器独占，已有同名代码时先隔离。Android Studio 工程需自带 Gradle Wrapper。示例构建使用 JDK 21、Gradle 8.14.9、Android Gradle Plugin 8.7.3、compileSdk 34 和 minSdk 26。

```sh
tarsc --android_out=client:app/src/main/java Hello.tars UserService.tars
./gradlew :app:assembleDebug
```

将下面的 HelloCall.java 放到 app/src/main/java/demo，使用现有应用的后台执行器调用 HelloCall.run("10.0.2.2")，将返回字符串切回 UI 线程显示。添加文件后重新运行应用，保持 Go 服务运行。

```java
package demo;

import com.qq.tars.android.TarsClient;
import prx.TestApp.HelloPrx;
import java.util.concurrent.TimeUnit;

public final class HelloCall {
    public static String run(String host) throws Exception {
        try (TarsClient client = new TarsClient(host, 10000, "TestApp.HelloServer.HelloObj", 5000)) {
            return new HelloPrx(client).async_hello(1, "Tars").get(5, TimeUnit.SECONDS);
        }
    }
}
```

预期显示 `Hello, Tars`。该调用已在 Android 14（API 34）模拟器上通过，真机需另外验证网络和应用生命周期。标准 Android 模拟器的 10.0.2.2 指向宿主机回环地址。USB 调试设备可执行 `adb reverse tcp:10000 tcp:10000` 后用 127.0.0.1，结束后 `adb reverse --remove tcp:10000`。若同时调用 UserObj，再转发 10001。遇到失败先看[排错](faq.md)。
