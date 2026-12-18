# 用 Kotlin 协程调用 Java 代理

已有 Kotlin 工程可直接使用[生成的 Java 代理](generator.md)。下面示例需要 kotlinx-coroutines-core、kotlinx-coroutines-android 和提供 `viewModelScope` 的 AndroidX Lifecycle 依赖。只使用 Kotlin 标准库的项目可沿用[工作线程示例](client.md)。

```kotlin
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.qq.tars.android.TarsClient
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import prx.TestApp.HelloPrx
import java.util.concurrent.TimeUnit

class HelloModel : ViewModel() {
    private val client = TarsClient("10.0.2.2", 10000, "TestApp.HelloServer.HelloObj", 5000)
    private val text = MutableStateFlow("")
    val message = text.asStateFlow()
    private var job: Job? = null

    fun refresh() {
        job?.cancel()
        job = viewModelScope.launch {
            text.value = "查询中"
            try {
                val future = HelloPrx(client).async_hello(1, "Tars")
                try {
                    text.value = runInterruptible(Dispatchers.IO) {
                        future.get(5, TimeUnit.SECONDS)
                    }
                } finally {
                    if (!future.isDone) future.cancel(true)
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                ensureActive()
                text.value = "查询失败"
            }
        }
    }

    override fun onCleared() {
        client.close()
    }
}
```

在主线程调用 `refresh()`，页面在可见期间收集 `message`。启动[测试服务](integration.md)后应显示 `Hello, Tars`。切换页面或重复刷新时，取消的是本地等待，服务端可能已经执行。若连接属于整个应用，应由共享连接的所有者关闭，避免一个页面退出影响其他请求。
