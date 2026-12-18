# C 使用指南

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 C99 编译器和 TUP C 运行库。示例验证二进制编解码。

## 在已有项目中生成代码

```sh
tarsc --c_out=gen/c Hello.tars
```

将 Hello.h 加入头文件路径，编译 Hello.c 并链接 Tars_c.c。TestApp_User 是模块前缀加类型名，使用配套的 new 和 del 函数。C 目标不生成 RPC 代理。多个目录同名 IDL 应先改主名，避免同名头和源文件覆盖。

## 直接运行完整示例

在 Tars 工作区的 `docs/dev/tarsc` 目录按[运行环境](demo/README.md)准备依赖。执行 `bash demo/run.sh c`，用 [check.c](demo/check.c) 写入并读回 User，预期输出 `1 Tars`。在自己的项目里按 [CMake 工程](../tarsc-runtime/c.md)编译并验证负数边界。

## 接入共享 IDL

按[多文件构建](multi-file.md)列出输入，按[命名规则](naming.md)检查冲突。多个团队分别发布时请[锁定依赖版本](multi-team.md)。

[生成选项](options.md) · [输出清单与代码示例](others.md) · [常见问题](faq.md)
