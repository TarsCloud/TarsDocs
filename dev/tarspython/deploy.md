# 打包与发布 Python 服务

先在与目标节点兼容的环境中跑通 [Hello World](../../hello-world/tarspython.md)。保持虚拟环境激活，进入示例副本，停止原服务。配置文件另行提供。

## 使用 wheel 附带的脚本

```sh
python -m pip install pyinstaller
create_tar.py HelloServer.py
tar -tzf HelloServer.tgz
```

脚手架工程使用 `create_tar.py main.py --rename HelloServer`。Linux 和 macOS 上，归档应包含 `HelloServer/HelloServer`。在入口文件所在目录可以找到同名可执行文件。重新构建成功后，旧归档会以时间戳备份。

默认排除 PyQt5 和 matplotlib。需要额外排除模块时可重复使用 `--exclude 模块名`，也可使用 `--excludes`。若目录中已有 `HelloServer.spec`，脚本会采用其中的构建配置，排除项应写进该文件。确保它生成名为 `HelloServer` 的单文件程序。

## 旧版 wheel 的手动打包方法

如果旧脚本报 `Namespace` 缺少 `exclude` 属性，安装 PyInstaller 后在示例副本执行以下命令。脚手架工程用 `main.py` 替换 `HelloServer.py`。

```sh
python -m PyInstaller --onefile --name HelloServer HelloServer.py
mkdir -p package/HelloServer
cp dist/HelloServer package/HelloServer/
tar -czf HelloServer.tgz -C package HelloServer
tar -tzf HelloServer.tgz
```

## 验证实际发布包

在示例副本中执行以下命令，将刚生成的归档解压到独立目录。首次启动需要解压，请等待业务端口开始监听。

```sh
work=$(mktemp -d)
tar -xzf HelloServer.tgz -C "$work"
cp local.conf HelloServer.conf "$work/HelloServer/"
cd "$work/HelloServer"
./HelloServer --config=local.conf
```

从原示例目录运行客户端，确认同步结果为 7、异步结果为 300。脚手架默认只运行异步调用。若加载失败，检查动态库、可执行权限和临时目录。单文件模式仍可能依赖系统动态库。

## 在 TarsWeb 中发布

1. 按[平台部署流程](../../hello-world/README.md)创建应用 `Test`、服务 `HelloServer` 和对象 `HelloObj`。在提供 Python 模板的环境中选择 `tars_python`。
2. 配置业务文件 `HelloServer.conf`，确认框架配置、节点地址及启动参数由平台提供。请勿直接上传本地调试的 `local.conf` 作为平台配置。
3. 上传 `HelloServer.tgz`，先发布到测试节点。检查初始化日志、对象注册和实际 RPC 结果。
4. 记录本次版本及配置。若出现导入失败或调用异常，恢复上一可用版本及其配套配置，再检查[构建环境](install.md)。
