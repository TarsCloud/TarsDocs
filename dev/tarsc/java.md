# Java 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 JDK 和 TarsJava。若运行库用 JDK 21 构建，请使用 JDK 21 或更高版本。

## 在已有项目中生成代码

```sh
tarsc --java_out=gen/java Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/java/testapp/HelloPrx.java
gen/java/testapp/HelloPrxCallback.java
gen/java/testapp/HelloPrxProxy.java
gen/java/testapp/HelloServant.java
gen/java/testapp/HelloServantDispatcher.java
gen/java/testapp/User.java
```

将 `gen/java` 加入 Java 源码根目录，例如 Gradle Kotlin DSL 中使用 `sourceSets["main"].java.srcDir("gen/java")`。User 定义数据结构。HelloPrx 是客户端接口，HelloPrxProxy 实现代理，HelloPrxCallback 接收异步结果。服务端实现 HelloServant，由 HelloServantDispatcher 分发请求。

## 按项目选择生成范围

```sh
tarsc --java-mode=client --java-package=com.example.api --java_out=gen/java-client Hello.tars
tarsc --java-mode=servant --java_out=gen/java-server Hello.tars
```

第一条在 `com/example/api` 下生成 User 和三个代理相关文件。第二条在 `testapp` 下生成 User、服务接口和分发器。默认 `all` 同时生成两端。只想在模块名前追加包名时用 `--java-package-prefix=com.example.`。切换包名后同步修改 import。一个源集只引入一种输出。

## 实现服务

使用默认包生成的代码，注册下面的实现类到 TarsJava 服务容器，对象名设为 `TestApp.HelloServer.HelloObj`。

```java
public class HelloImpl implements testapp.HelloServant {
    @Override
    public String hello(int no, String name) {
        return "Hello, " + name;
    }
}
```

## 调用服务

在已初始化 `com.qq.tars.client.Communicator communicator` 的方法中执行，并处理配置和调用异常。

```java
testapp.User user = new testapp.User();
user.no = 1;
user.name = "Tars";
testapp.HelloPrx proxy = communicator.stringToProxy(
    testapp.HelloPrx.PROXY, "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000");
System.out.println(proxy.hello(user.no, user.name));
```

预期输出 `Hello, Tars`。若找不到 `TarsProxyDescriptor`，检查运行时和生成源码版本。参见 [Java 服务配置](../../hello-world/tarsjava.md) 和 [Gradle 生成任务](../tarsc-jvm-rust.md)。

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/Client.java) | `bash demo/run.sh server` | `bash demo/run.sh java` | Hello, Tars 42 |
| 验证[服务端](demo/HelloServer.java) | `bash demo/run.sh java-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 实现 UserService

[完整服务端](demo/HelloServer.java)在 10000 提供 HelloObj，在 10001 提供 UserObj。把单个对象或完整列表赋给 Holder.value 后再返回业务码。示例在同一进程分别启动两个 TarsNativeServer，用 try-with-resources 管理生命周期。客户端收到非零业务码后不要读取 Holder。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## Gradle 与 Maven 接入

在 TarsJava 源码工程内可依赖 `project(":tars-core")` 和 `project(":tars-netty")`。独立工程先确认依赖仓库已经发布或本地安装了与生成器匹配的运行时。以下坐标取自工作区的 2.0.0 构建，版本随项目锁定。Gradle Kotlin DSL 示例：

```kotlin
dependencies {
    implementation("com.tencent.tars:tars-core:2.0.0")
    implementation("com.tencent.tars:tars-netty:2.0.0")
}
sourceSets["main"].java.srcDir("gen/java")
```

### Maven 独立工程

把 [Hello.tars](Hello.tars) 和 [pom.xml](demo/maven/pom.xml) 放在新目录。示例要求 JDK 21、Maven 3 和可解析的 TarsJava 2.0.0 依赖。已有项目只需合并 dependencies 和 build/plugins 中的配置。编译器会覆盖同路径文件，所以把生成物放在 target 下，并由 build-helper-maven-plugin 在 generate-sources 阶段注册。

```sh
mvn clean
tarsc --java_out=target/generated-sources/tars Hello.tars
mvn compile
```

检查 `target/classes/testapp/HelloPrx.class`。每次执行 clean 都会删除生成物，必须重新生成。已有同包同名手写类时，请先通过 `--java-package` 选用独立包名，并更新业务代码的 import，否则会出现 duplicate class。

若私有仓库还没有配套依赖，在 TarsJava 根目录按[锁定版本说明](versions.md)准备 tarsc 后执行：

```sh
(
  unset TARSC_EXECUTABLE TARSC_BIN
  ./gradlew :tars-common-api:publishToMavenLocal :tars-netty:publishToMavenLocal :tars-core:publishToMavenLocal
)
```

发布完成后，回到 Maven 工程目录，按上面的步骤重新生成并编译。

异步结果可用 `proxy.promise_hello(1, "Tars")` 取得 CompletableFuture，再调用 thenAccept，或像[完整客户端](demo/Client.java)一样在命令行入口调用 `get(5, java.util.concurrent.TimeUnit.SECONDS)`。等待超时不代表服务端未执行，写请求不要盲目重试。完整示例在 finally 中关闭通信器，长期运行的应用应在退出时再关闭。

## 服务端拒绝请求时

[完整客户端](demo/Client.java)等待 promise_hello 最多 5 秒。ExecutionException 的 cause 保留远端或通信错误，InterruptedException 需要恢复线程中断状态后继续抛出。等待超时时不再读取结果，finally 中关闭一次性客户端的通信器。更多排查步骤见[调用异常](faq.md)。

## 大结构体出现“参数过多”

JVM 实例方法的 255 个参数槽位包含对象自身，long 和 double 各占两个。127 个 long 可以生成全参构造，128 个会超限。当前源码会省略超限的全参构造。用无参构造创建对象，再逐项调用 setter，字段编号和编码方式不变。旧版若在 javac 阶段报错，需要用修复版重新生成并编译。若报错来自 RPC 代理，请按[方法参数限制](idl.md)拆分新接口。

## 多文件共用模块常量

同一个 module 的常量会写到一个文件中。把所有声明常量的 IDL 放进同一条生成命令，修改任一文件后整批重建。见[Store 的拆分和常量访问示例](multi-file.md)。

Store 模块的常量文件名为 `StoreConst.java`。同包模型请避开这个名字和接口生成的 Prx、Servant 等辅助类名。遇到 `conflicting outputs` 时先检查类名与包映射，再检查是否混用了不同来源或拆分、合并两套产物。

## 接入共享 IDL

按目标包检查重复类和生成方法的参数槽位。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
