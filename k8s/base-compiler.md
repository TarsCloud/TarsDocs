
## 说明

为了方便业务制作tars服务的docker镜像, 特制作了基础编译镜像, 在编译镜像内部, 可以完成tars服务的编译以及制作docker.

制作编译镜像的docker如下:

Dockerfile:
- base-compiler.Dockerfile

```
docker build . -f base-compiler.Dockerfile -t tarscloud/base-compiler:master --build-arg master
docker push tarscloud/base-compiler:master
```

构建前记录基础镜像摘要和镜像内的 SDK 版本。使用 .tars 接口时，在实际运行生成任务的容器里按[项目锁](../dev/tarsc/versions.md)核对 tarsc。交叉编译时，生成器要匹配运行它的容器架构，业务二进制则匹配部署节点。不要把开发机上的 macOS 程序直接复制进 Linux 镜像。

## 单独运行 IDL 编译器

只需把 .tars 转成源码时，可使用 TarsDocker 源码中的 compiler/build-tarsc.py。先运行 `python3 compiler/build-tarsc.py --help`。用 --lock 指定可信锁文件，--assets 指向包含对应 Linux ZIP 的目录，用 --arch 选择 amd64、arm64 或 armv7。脚本先校验 ZIP 和可执行文件的摘要，再从 compiler/tarsc.Dockerfile 构建镜像。

该镜像以 tarsc 为入口，工作目录是 /work。将包含 IDL 的目录挂载到 /work，传入[生成参数](../dev/tarsc/README.md)，让输出留在挂载目录。镜像不含语言 SDK，生成后的编译和链接在业务构建环境完成。多团队交付可将[描述文件和版本清单](../dev/tarsc/multi-team.md)作为构建输入。

## 工具

镜像内部说明:
- 内置了java, nodejs, php, cpp, go的编译环境
- 内置了发布/部署工具, ```kubectl``` 以及 ```helm``` 工具, 以便操作K8S完成部署.
- 内置了官方的helm包模板
- 内置了exec-build.sh脚本, 方便你部署生成tars服务的docker

**编译镜像内部其实涵盖了部署镜像, 但是有时候编译和部署在两个镜像中完成, 这样单独制作了部署镜像, 方便部署**

[exec-deploy.sh的说明请参考](./exec-deploy.md)
