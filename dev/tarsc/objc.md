# Objective-C 使用指南

工程接入、示例与排错见[开发指南](../tarsios/README.md)。

## 环境准备

[安装 tarsc](install.md)，将 [Hello.tars](Hello.tars) 放在项目根目录。编译或运行示例还需要 macOS、Xcode Command Line Tools 和 Foundation。这里仅生成模型。

## 在已有项目中生成代码

```sh
tarsc --objc_out=models_only:gen/objc Hello.tars
```

将 TestAppHello.h 和 TestAppHello.m 加入 ARC 工程，使用 TestAppUser。检查模块名与类型拼接后的全局类名，避免不同团队生成相同符号。默认代理是占位实现，旧 TarsObjectV2 工程走兼容入口。

## 直接运行完整示例

在 Tars 工作区的 `docs/dev/tarsc` 目录按[运行环境](demo/README.md)准备依赖。执行 `bash demo/run.sh objc`，预期输出 `1 Tars`。[main.m](demo/main.m) 验证对象属性。独立编译见 [ARC 工程](../tarsios/objc.md)，已有 TUP 项目先查[迁移说明](../tarsios/migration.md)。

## 接入共享 IDL

按[多文件构建](multi-file.md)列出输入，按[命名规则](naming.md)检查冲突。多个团队分别发布时请[锁定依赖版本](multi-team.md)。

[生成选项](options.md) · [输出清单与代码示例](others.md) · [常见问题](faq.md)
