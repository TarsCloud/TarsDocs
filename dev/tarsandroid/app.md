# 从空目录构建 Android 应用

本例使用 JDK 21、Android SDK 34、Build Tools 34.0.0、Gradle 8.14.9 和 Android Gradle Plugin 8.7.3。设置 JAVA_HOME 和 ANDROID_HOME，安装 adb、unzip，启动 API 34 模拟器。先按[配套版本](../tarsc/versions.md)准备 TarsJava，设置 TARS_ROOT，确保 tarsc 在 PATH。以下命令在 Bash 执行。首次构建需要下载 Gradle 和插件依赖。

## 1. 选择依赖

在空目录准备 [Hello.tars](../tarsc/Hello.tars) 和 [UserService.tars](../tarsc/UserService.tars)，复制配套 Wrapper。下面将源码放在 app/src/main/java，生成器独占 prx 子目录。

```sh
mkdir -p gradle/wrapper app/src/main/java/demo
cp "$TARS_ROOT/java/gradlew" .
cp "$TARS_ROOT/java/gradle/wrapper/"gradle-wrapper.* gradle/wrapper/
chmod +x gradlew
```

使用 ZIP 时执行以下命令。已有同版离线包可直接解压，确认两个 JAR 都在 app/libs。

```sh
(cd "$TARS_ROOT/java" && ./gradlew :tars-android:offlineZip)
unzip -q "$TARS_ROOT/java/tars-android/build/distributions/tars-android-2.0.0.zip" 'libs/*.jar' -d app
```

也可跳过 ZIP，改为发布到独立的 Maven 本地目录。以下命令及后续构建在同一个终端执行，保留 TARS_M2。切回 ZIP 时执行 `unset TARS_M2`。

```sh
export TARS_M2="$PWD/m2"
(cd "$TARS_ROOT/java" && ./gradlew -Dmaven.repo.local="$TARS_M2" :tars-codec:publishToMavenLocal :tars-android:publishToMavenLocal)
```

## 2. 配置工程

保存为根目录的 settings.gradle.kts。

```kotlin
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement {
    repositories {
        System.getenv("TARS_M2")?.let { path -> maven { url = uri(path) } }
        google()
        mavenCentral()
    }
}
rootProject.name = "Handbook"
include(":app")
```

保存为 app/build.gradle.kts。Maven 模式通过 POM 引入 codec，不要再添加本地 JAR。

```kotlin
plugins { id("com.android.application") version "8.7.3" }
android {
    namespace = "demo.handbook"
    compileSdk = 34
    defaultConfig { minSdk = 26; targetSdk = 34 }
}
dependencies {
    if (System.getenv("TARS_M2") == null) {
        implementation(files("libs/tars-android-2.0.0.jar", "libs/tars-codec-2.0.0.jar"))
    } else {
        implementation("com.tencent.tars:tars-android:2.0.0")
    }
}
```

保存为 app/src/main/AndroidManifest.xml。

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET" />
    <application>
        <activity android:name="demo.Probe" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
```

## 3. 调用与显示

把[快速入门中的 HelloCall.java](quickstart.md) 和下面的 Probe.java 放在 app/src/main/java/demo。应用退出时中断等待，避免在已销毁的页面更新 UI。实际业务请按[客户端生命周期](client.md)管理复用连接。

```java
package demo;
public class Probe extends android.app.Activity {
    private Thread worker;
    protected void onCreate(android.os.Bundle state) {
        super.onCreate(state);
        android.widget.TextView label = new android.widget.TextView(this);
        setContentView(label);
        worker = new Thread(() -> {
            try {
                String reply = HelloCall.run("10.0.2.2");
                runOnUiThread(() -> {
                    if (!isFinishing() && !isDestroyed()) label.setText(reply);
                });
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            } catch (Exception e) {
                android.util.Log.e("TarsProbe", "RPC failed", e);
                runOnUiThread(() -> {
                    if (!isFinishing() && !isDestroyed()) label.setText("RPC failed");
                });
            }
        });
        worker.start();
    }
    protected void onDestroy() {
        worker.interrupt();
        super.onDestroy();
    }
}
```

## 4. 运行

在另一终端进入 docs/dev/tarsc，按[环境准备](../tarsc/demo/README.md)启动 `bash demo/run.sh server`。应用目录执行[快速入门](quickstart.md)中的生成与 assembleDebug 两行命令，然后在专用模拟器上运行以下命令。多台设备时先设置 ANDROID_SERIAL。

```sh
adb install app/build/outputs/apk/debug/app-debug.apk
adb shell am start -W -n demo.handbook/demo.Probe
```

应在屏幕上看到 `Hello, Tars`。未启动服务时显示 `RPC failed`，通过 `adb logcat -s TarsProbe` 查看原因。要显示多条结果，可继续做[用户列表查询](examples.md)。仅在专用模拟器上卸载本例 `adb uninstall demo.handbook`。切换依赖后重新构建并安装。
