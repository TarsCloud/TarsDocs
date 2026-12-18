# 集成到现有工程

把 IDL 看作需要版本管理的输入。构建应先取得项目锁定的 tarsc 和对应 SDK，再生成、编译，最后运行应用。先在独立目录验证一次，再接入已有任务。

## 生成哪些文件

- 只需要模型时，把公共类型放在单独的 IDL 中。只部署客户端或服务端时，先查[按端生成](examples.md#只要类型客户端或服务端)。
- 有 `#include` 时，搜索目录负责找到引用。若还要生成被引用的文件，请把它们也列为输入，见[公共类型示例](examples.md#引用公共类型)。
- 多个语言共用一批输入时，可以[一次输出到不同目录](examples.md#批量生成并指定目录)。在 CI 里[核对生成清单](examples.md#在-ci-中生成并核对文件)，防止漏交付。

## 选择入口

| 工程 | 何时生成 | 怎样接入 |
| --- | --- | --- |
| CMake | 编译依赖该头文件的目标之前 | [add_custom_command](cpp.md)，把头文件加入 target_sources，依赖编译器和全部 IDL |
| GNU Make | 输入变化或输出缺失时 | [两文件规则](examples.md#用-make-跟踪引用变化)，记录并载入传递依赖 |
| Go | 显式运行 go generate 或构建脚本 | [导入前缀](go.md)由 go.mod 模块名和生成目录组成。go build 不会自动执行 go generate |
| Gradle | Java 或 Kotlin 编译前 | 使用 [SDK 的生成任务](../tarsc-jvm-rust.md)或把输出注册成源码目录并声明编译任务依赖。不要同时生成同包同名的 Java 和 Kotlin 类 |
| Maven | clean 后、compile 前 | [完整 POM](java.md)只负责注册源码目录。必须单独调用编译器，mvn clean compile 会删除上次产物 |
| Cargo | 构建脚本运行时 | [build.rs](rust.md)生成到 OUT_DIR，通过 cargo:rerun-if-changed 跟踪全部传递引用。手工生成时保持模块路径与文件名一致 |
| npm | 编译或启动之前 | 合并 [scripts](nodejs.md)，显式执行 npm run generate。TypeScript 先生成公共类型，再编译[代理和调用方](orders.md) |
| Python、PHP | 构建 wheel 或发布包之前 | 检查 [Python 的包根路径](python.md)和 [PHP 的加载器](php.md)，在与部署环境一致的运行时加载生成物 |

## 最小 CMake 工程

以下工程只检查生成的头文件能否随业务代码编译。准备 CMake 3.18+、C++17、[Hello.tars](Hello.tars) 和已安装的 TarsCpp。将 [CMakeLists.txt](demo/cmake/CMakeLists.txt) 和 [model.cpp](demo/cmake/model.cpp) 与 Hello.tars 放在新目录。TARSCPP_INSTALL 指向包含 include 的安装前缀。

```sh
cmake -S . -B build -DTARSCPP_INSTALL="$TARSCPP_INSTALL"
cmake --build build
```

检查 build/gen/Hello.h。再次构建应复用产物，修改 IDL 后会重新生成和编译。示例用 OBJECT 库，不链接客户端。真正发起 RPC 时还要链接对应架构的 TarsCpp 库，见[订单客户端](orders.md)。

## 团队协作和 CI

1. IDL 放入 idl/，手写实现放在 src/。优先写入 build/gen、target/generated-sources 或其他可清理的专用目录。不要把业务源码放入生成目录。
2. 若团队提交生成代码，在新目录重建，核对新增、修改和删除的文件，并把生成命令、锁文件与 IDL 一起评审。若只提交 IDL，构建机必须有匹配的编译器。
3. 增量构建的输入包括主 IDL、全部传递引用、语言选项、编译器摘要。变更包名或生成模式前清理旧的专用输出目录。不同任务写入不同目录。
4. 在宿主机运行 tarsc，再用目标平台工具链编译产物。不要把目标架构的 tarsc 当宿主机程序运行。离线安装和版本选择见[锁文件说明](versions.md)。
5. 用[生成清单](advanced.md)检查交付物并编译业务代码。升级时保留旧 IDL、编译器和运行时，按[接口演进](evolution.md)做互通验证。

## 一次修改后要重建哪些文件

| 改动 | 如何验证 |
| --- | --- |
| 只改公共 Base.tars | 重新生成 Base 及所有传递引用它的目标。Make 检查 .d，CMake 把完整输入集放在 DEPENDS，Cargo 为每个文件输出 `cargo:rerun-if-changed` |
| 删除或重命名接口文件 | 在空输出目录重新生成，对比新旧 manifest，移除旧包的导入、构建注册和过期产物。只清理归生成器独占的目录 |
| 切换语言参数或升级编译器 | 将参数文件和锁文件也声明为构建输入。Gradle 把选项注册为任务输入。若只跟踪 IDL 时间戳，先重建生成目录再编译 |
| 多模块共享公共类型 | 固定一份公共 IDL 版本，各消费者使用相同的引用根。相同包内的类型只生成一次。若多个任务共享输出目录，先拆分任务的写入路径 |

最小 CMake 项目中第二次执行 `cmake --build build` 应不再生成。给 User 增加 `2 optional int revision;` 后再次构建，在 build/gen/Hello.h 中查找 revision。删除这个头文件再构建，应能自动恢复。修改编译器路径时重新运行配置命令并指定 `-DTARSC_EXECUTABLE=/绝对路径/tarsc`，避免 CMakeCache 继续引用旧路径。
