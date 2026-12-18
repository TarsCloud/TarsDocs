# 生成 Java 模型和客户端代理

把 [Hello.tars](../tarsc/Hello.tars) 和 [UserService.tars](../tarsc/UserService.tars) 放到工程根目录。先在空目录试生成，再决定应用需要哪组文件。

```sh
tarsc --android_out=gen/model Hello.tars
tarsc --android_out=client:gen/client Hello.tars UserService.tars
```

| 入口 | 生成结果 | 运行依赖 |
| --- | --- | --- |
| 默认 | `prx/TestApp/User.java`，含字段、读写和访问方法 | tars-codec |
| `client:` | 上述模型、`TestApp` 下的 HelloPrx，以及 `Demo` 下的 UserStatus、UserInfo、UserServicePrx | tars-android 和 tars-codec |

源码根指向 `gen/client`，保留 `prx` 包层级和模块名大小写。两组输出都有 User，只能选一组参加编译。Kotlin 可以直接导入 `prx.TestApp.HelloPrx`。模块名只决定代码包，网络对象名由服务配置决定。

在[示例应用](app.md)里把输出目录换成 `app/src/main/java`。升级时在空目录重新生成并比对文件列表，单独移除已废弃的生成文件，保留手写代码。旧工具参数见[迁移](migration.md)。
