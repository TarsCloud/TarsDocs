# 在 TarsCpp 中使用 Protobuf

处理 `.tars` 文件时使用 [tarsc](tarsc.md)。本页介绍如何用 Google `protoc` 和 TarsCpp 插件 `pb2tarscpp` 从 `.proto` 生成消息和 RPC 接口。

## 构建插件

先按 [SDK 构建指南](tars-compiler.md) 安装宿主机 tarsc。插件默认关闭，在 TarsCpp 源码根目录执行以下命令。

```bash
cmake -S . -B build-pb -DTARS_PROTOBUF=ON -DTARS_MYSQL=OFF
cmake --build build-pb --config Release --parallel 4
cmake --install build-pb --config Release
```

## Hello.proto

```protobuf
syntax = "proto2";

option cc_generic_services=false;

package TestApp;

message PbRequest {
    required int32 a = 1;
    required int32 b = 2;
}

message PbResponse {
    required int32 c = 1;
}

service Hello {
    rpc add(PbRequest) returns (PbResponse) {
    }
}
```

将上述内容保存为 `Hello.proto`。`cc_generic_services=false` 让插件负责生成服务接口。确保 PATH 中的 `protoc` 与 Protobuf 库匹配，按实际 SDK 安装路径修改插件位置。

```bash
mkdir -p gen
protoc -I . --plugin=protoc-gen-custom=/usr/local/tars/cpp/tools/pb2tarscpp --custom_out=gen --cpp_out=gen Hello.proto
```

将 `gen` 加入头文件搜索路径，编译 `Hello.pb.cc` 并链接 Protobuf 和 TarsCpp。消息定义在 `Hello.pb.h`，RPC 接口在 `Hello.tars.h`。使用 SDK 的 `makefile.tars` 时，确认插件路径和 `protoc` 后可直接运行 `make`。
