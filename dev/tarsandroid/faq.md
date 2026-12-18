# Android 排错

| 现象 | 先检查 |
| --- | --- |
| 找不到 HelloPrx | [生成命令](../tarsc/android.md)是否带 client，源码根是否位于 prx 上一层 |
| 找不到 Holder 或 TarsClient | 检查两个 JAR 及版本，不要只引入 codec |
| Duplicate class | 查依赖树，移除旧 TUP、重复源码或同时添加的本地与 Maven 依赖 |
| JVM 成功，设备连接失败 | 检查 INTERNET、模拟器地址或 adb reverse 以及服务监听端口 |
| 请求超时或断连 | 核对对象名、端口及方法签名，记录异常 cause，按[异步调用](client.md)处理 |
| 旧回调不再生成 | 改用 Future，先在独立目录生成，再移除旧 Agent 引用 |
