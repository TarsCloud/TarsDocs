# 工程实践

先确定要验证的结果。只需生成文件时，直接使用[各语言命令](README.md)，无需下载 Tars 总仓库。

## 运行第一次 RPC

- **已有 Tars 工作区**。用两个终端[运行 Go 服务端与客户端](demo/README.md)。看到 `Hello, Tars 42` 后，保留服务端，换一个语言的客户端复测。
- **只有空目录或独立仓库**。按[最小工程](getting-started.md)准备 IDL、配置和运行库。Go 可以独立运行两端，Java、TypeScript 和 Rust 可以先验证编译。

`Hello, Tars` 来自 [Hello.tars](Hello.tars) 的字符串返回值。`42` 来自 [UserService.tars](UserService.tars) 的输出参数。只生成 Hello 无法运行双接口示例。

## 接入现有工程

在独立目录生成一次，确认包名与导入路径，再把生成步骤放到编译之前。按[构建工具](build.md)选择 CMake、Make、Gradle、Maven、Cargo 或 npm。替换旧命令前先做[新旧版本互调](migration.md)。

## 把 Hello 扩展为订单服务

1. 读 [Order.tars](idl/orders/Order.tars) 的订单字段和 [OrderService.tars](idl/orders/OrderService.tars) 的创建、查询与分页方法。先约定[金额单位、错误码和重试条件](design.md)。
2. 在[订单实战](orders.md)中用 Go 写入订单，再用 C++、Java 或 TypeScript 查询，核对编号、姓名和金额。读到不同结果时按[编解码排查](debug.md)对比两端数据。
3. 接口上线后，先验证[新旧数据互读](evolution.md)。多团队共享接口时，按[统一发布或独立发版](commerce.md)选择交付方式。
