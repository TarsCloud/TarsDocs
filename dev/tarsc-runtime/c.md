# C99 工程接入 TUP C

先按[源码选择](../tarsc/versions.md)准备 TarsTup。公开提交 0ee48ea 的 Tars_c.c 在 char 默认为无符号的平台可能把压缩为单字节的 -1 读成 255。下面为 GCC 和 Clang 显式启用 -fsigned-char，选项必须覆盖运行库本身。若链接预编译库，需重新编译该库。MSVC 避免 /J。配套提交 29c605b 已修复该问题，支持两种 char 符号配置。

联调时至少检查 -128、-1、0、127、128、Int32 最小值和最大值。示例读写 1。测试负数时，将示例中的输入和预期编号同时改为 -1。no 为 -1 时，字段流应为 `00ff160454617273`，按有符号 int 读取。旧运行库可能额外输出 len 日志。

安装 CMake 3.16+ 和 C 编译器，设置 TARS_ROOT 指向包含 tup/tup-c 的目录。在空目录准备 [Hello.tars](../tarsc/Hello.tars)、[check.c](../tarsc/demo/check.c) 和以下 CMakeLists.txt。

```cmake
cmake_minimum_required(VERSION 3.16)
project(UserProbe C)
set(CMAKE_C_STANDARD 99)
set(TUP "$ENV{TARS_ROOT}/tup/tup-c")
add_executable(probe check.c gen/c/Hello.c "${TUP}/Tars_c.c")
target_include_directories(probe PRIVATE gen/c "${TUP}")
if(CMAKE_C_COMPILER_ID MATCHES "GNU|Clang" AND NOT MSVC)
    target_compile_options(probe PRIVATE -fsigned-char)
endif()
enable_testing()
add_test(NAME roundtrip COMMAND probe)
set_tests_properties(roundtrip PROPERTIES PASS_REGULAR_EXPRESSION "1 Tars")
```

```sh
tarsc --c_out=gen/c Hello.tars
cmake -S . -B build
cmake --build build --config Debug
(cd build && ctest -C Debug -V)
```

预期看到 `1 Tars` 和 1 个测试通过。找不到 Tars_c.h 时核对 TARS_ROOT，未定义符号时核对 Tars_c.c 是否参加链接。多个 IDL 共用一份运行库。拆分文件时同时生成依赖，详见 [C 生成器](../tarsc/c.md)。

## 生命周期和联调

用 TestApp_User_new 分配对象，检查返回值，通过 JString_assign 指定实际字节数。检查 writeTo、setBuffer 和 readFrom 的返回码，读取期间保留输出流。使用完先释放输入流，再释放输出流，最后 TestApp_User_del 释放两个对象。生产代码在错误路径也要释放已分配的资源。

示例中 no=1、name=Tars 的字段流为 `0001160454617273`，可与 [Swift](../tarsios/swift.md) 逐字节比对。需要远程调用时另配传输层。排查越界或泄漏时可用支持 AddressSanitizer 的 Clang 在新构建目录加 -DCMAKE_C_FLAGS=-fsanitize=address，泄漏检测还取决于平台。
