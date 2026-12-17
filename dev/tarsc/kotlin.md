# Kotlin 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 Kotlin JVM 工程和 TarsJava。避免在同一源码集中同时生成同名的 Java 类。

## 在已有项目中生成代码

```sh
tarsc --kotlin_out=gen/kotlin Hello.tars
```

仅生成 Hello.tars 时的文件清单如下。

```text
gen/kotlin/testapp/HelloPrx.kt
gen/kotlin/testapp/HelloPrxCallback.kt
gen/kotlin/testapp/HelloPrxProxy.kt
gen/kotlin/testapp/HelloServant.kt
gen/kotlin/testapp/HelloServantDispatcher.kt
gen/kotlin/testapp/User.kt
```

将 `gen/kotlin` 加入 Kotlin 主源码集。User 定义数据结构。HelloPrx 是客户端接口，HelloPrxProxy 实现代理，HelloPrxCallback 接收异步结果。服务端实现 HelloServant，由 HelloServantDispatcher 分发请求。

## 服务端

```kotlin
class HelloImpl : testapp.HelloServant {
    override fun hello(no: Int, name: String): String = "Hello, $name"
}
```

将实现注册到 TarsJava 服务容器。配置对象名和监听端口后启动，参考 [JVM 工程示例](../tarsc-jvm-rust.md)。

## 客户端

```kotlin
import com.qq.tars.client.Communicator
import testapp.HelloPrx
import testapp.User
import testapp.helloAsync

suspend fun request(comm: Communicator): String {
    val user = User(no = 1, name = "Tars")
    val proxy = comm.stringToProxy(HelloPrx.PROXY,
        "TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000")
    return proxy.helloAsync(user.no, user.name)
}
```

[完整调用入口](demo/Client.kt)使用 suspend main 等待结果，并通过 finally 释放通信器。业务协程捕获 Exception 时应先把 CancellationException 原样抛出，避免吞掉上层取消请求。在协程中调用 request，预期返回 `Hello, Tars`。同步调用用 `proxy.hello(1, "Tars")`，需要 CompletableFuture 时用 `proxy.promise_hello(1, "Tars")`。

不使用协程时执行下面的命令，并去掉上面的 helloAsync 导入，改为同步调用。

```sh
tarsc --kotlin_opt=coroutines=false --kotlin_out=gen/kotlin-sync Hello.tars
```

## 直接运行完整示例

先按[环境准备](demo/README.md)配置运行时。以下命令在 `docs/dev/tarsc` 执行。两组测试分别运行，切换前请停止之前的服务。

| 目标 | 终端一 | 终端二 | 预期结果 |
| --- | --- | --- | --- |
| 验证[客户端](demo/Client.kt) | `bash demo/run.sh server` | `bash demo/run.sh kotlin` | Hello, Tars 42 |
| 验证[服务端](demo/HelloServer.kt) | `bash demo/run.sh kotlin-server` | `bash demo/run.sh go` | Hello, Tars 42 |

脚本同时处理 [Hello.tars](Hello.tars) 和 [UserService.tars](UserService.tars)，验证字符串返回值和[结构体输出参数](types.md)。

## 实现 UserService

[完整服务端](demo/HelloServer.kt)在 10000 提供 HelloObj，在 10001 提供 UserObj。getUsers 使用 Holder 包装 MutableList，调用 ids.map 后先转为可变列表，再赋给 users.value。两个服务共用一个进程，use 负责释放各自监听器。

批量查询和更新的预期结果见[Go 客户端检查项](demo/README.md#换用其他语言实现服务端)。

## 自定义包名和生成范围

```sh
tarsc --kotlin_out=mode=client,package=com.demo:gen/client-kt Hello.tars
tarsc --kotlin_out=mode=servant,package_prefix=com.demo.:gen/server-kt Hello.tars
```

第一条覆盖包名，导入 `com.demo.HelloPrx`。第二条为默认包加前缀，导入 `com.demo.testapp.HelloServant`。默认模式 all 同时生成两端。若两端放在同一个工程，请使用统一包名和单一的类型定义。

使用 Kotlin JVM Gradle 插件时可用 `kotlin.sourceSets.getByName("main").kotlin.srcDir("gen/kotlin")` 注册源目录，并加入[与 Java 相同的运行时依赖](java.md)。协程扩展需要导入 helloAsync。只需要 Java 兼容的 Future 时选择 promise_hello。

挂起调用失败时从调用点处理异常。使用 kotlinx.coroutines 的项目若统一捕获 Exception，需先重新抛出 CancellationException，避免把取消当作普通业务失败。通信器放在 finally 中释放，长期运行的服务由应用生命周期统一管理。不要在失败路径中读取 Holder。

## 服务端拒绝请求时

[完整客户端](demo/Client.kt)捕获 helloAsync 恢复执行时抛出的异常。CancellationException 原样抛出，其他错误记录方法名后继续向上传递。通信器在 finally 中释放。更多排查步骤见[调用异常](faq.md)。

## 大结构体在 JVM 加载时报错

若出现 `ClassFormatError: Too many arguments`，先定位报错的是结构体构造函数还是代理方法。Kotlin 编译通过后仍需在目标 JVM 上创建对象、读写数据。JVM 限制的是参数槽位，非空 Long 和 Double 各占两个槽位，默认参数还会引入掩码和标记。

当前源码在默认构造参数超限时生成普通类。例如 128 个必填 long 字段会使用无参构造和可写属性。先创建对象再逐项赋值。字段注解、readFrom 和 writeTo 仍可用，不能依赖 data class 的 copy、解构或带字段参数的构造函数。小型非空结构体仍可使用数据类。旧锁定版建议拆分新设计的超大结构体。已上线的结构体要保留字段协议，优先升级生成器并重新编译调用方。

若报错出在代理方法，改用请求和响应结构体减少参数数量，已发布接口通过新增方法迁移。参见[版本差异](versions.md)。

## long 最小值编译报错

在 IDL 中写 `const long MINIMUM = -9223372036854775808;`，同模块字段可写 `0 require long id = MINIMUM;`。当前生成器将常量和字段初始化表达式输出为 `kotlin.Long.MIN_VALUE`。旧生成文件如果包含 `-9223372036854775808L`，可能报 `value out of range`。确认[编译器版本](versions.md)，重新生成常量文件和结构体，再运行 Kotlin 编译。验证无参构造的 id 和二进制往返后的 id 都等于 `Long.MIN_VALUE`。只给对象手工赋值会漏掉 IDL 初始化问题。

## 多文件共用模块常量

同一个 module 的常量会写到一个文件中。把所有声明常量的 IDL 放进同一条生成命令，修改任一文件后整批重建。见[Store 的拆分和常量访问示例](multi-file.md)。

Store 模块的常量文件名为 `StoreConsts.kt`。同包模型请避开这个名字和接口生成的 Prx、Servant 等辅助类名。遇到 `conflicting outputs` 时先检查类名与包映射，再检查是否混用了不同来源或拆分、合并两套产物。

## 接入共享 IDL

核对 Java 运行时、包前缀和协程依赖。从[多文件构建](multi-file.md)核对输入和生成目录，再按[命名规则](naming.md)检查冲突。团队独立发版时参考[订单与支付工程](commerce.md)和[版本锁定与回滚](multi-team.md)。

[生成选项](options.md) · [工程构建](build.md) · [常见问题](faq.md)
