# TarsPython 使用说明

Python 的开发说明已整理到 [TarsPython 开发指南](../dev/tarspython/README.md)。本页保留原有入口，方便已有项目查找对应步骤。

### 源码编译

参考[构建 TarsCpp 和 Python 扩展](../dev/tarspython/install.md)。建议使用与项目配套的 TarsCpp，构建时开启 `TARS_STD_SHARED_PTR`。

### 安装whl包

按[环境安装说明](../dev/tarspython/install.md)选择与解释器、操作系统和架构匹配的 wheel，先验证 `tars.kernel` 可以加载。

### 创建自己的服务

参考[脚手架入门](../dev/tarspython/tarspython.md)。脚手架生成的入口为 `main.py`，服务名和打包后的可执行文件名需要一致。

### 启动服务端

先运行[本地示例](../hello-world/tarspython.md)，确认同步调用返回 7，异步回调返回 300。接入平台时改用[平台下发的配置](../dev/tarspython/config.md)。

### 发布服务

在提供 `tars_python` 模板的环境中，选择该模板并检查应用、服务、对象和业务配置文件。按[打包与发布](../dev/tarspython/deploy.md)生成并验证归档，上传后先在测试节点检查启动日志、对象注册和客户端调用结果。

### 其他说明

原生扩展的依赖、打包问题及常见错误见[常见问题](../dev/tarspython/faq.md)。并发处理与延迟应答见[服务端开发](../dev/tarspython/server.md)。
