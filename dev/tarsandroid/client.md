# 连接、Future 和 out 参数

每个 TarsClient 对应主机、端口和完整对象名。演示中 HelloObj 用 10000，UserObj 用 10001。真实应用由服务访问层复用连接，在生命周期结束后关闭，避免页面持有已失效的回调。网络调用和 Future.get 都放在后台线程。

[调用示例](../tarsc/demo/AndroidClient.java)中 async_hello 返回 Future<String>。get 的等待期限和客户端请求超时各自生效。遇到 TimeoutException 时停止使用该次结果，ExecutionException 检查 cause，InterruptedException 恢复线程中断标记。超时不能证明服务端未执行，写操作重试前核对幂等性。

同步 getUser 传入新的 Holder<UserInfo>，先检查业务码为 0，再读取 out.value。并发请求各自使用 Holder。切换到 [多模块](../tarsc/multi-file.md)时将全部入口和依赖一起生成，避免不同团队的类落到相同包。

## 从 Kotlin 调用同一份 Java 代理

使用 ViewModel 的项目可参考[协程与页面状态](kotlin.md)。已启用 Kotlin 的工程可以把下面的 KotlinCall.kt 与 [HelloCall.java](quickstart.md) 放在同一个包。示例仍从工作线程调用，使用相同的两个 JAR，不需要再生成一份 Kotlin 类型。命令行联调时直接运行 KotlinCallKt 的 main，模拟器运行时向 greet 传入 10.0.2.2。

```kotlin
package demo
import com.qq.tars.android.TarsClient
import prx.TestApp.HelloPrx
import java.util.concurrent.TimeUnit

fun greet(host: String): String =
    TarsClient(host, 10000, "TestApp.HelloServer.HelloObj", 5000).use {
        HelloPrx(it).async_hello(1, "Tars").get(5, TimeUnit.SECONDS)
    }

fun main() {
    println(greet("127.0.0.1"))
}
```
