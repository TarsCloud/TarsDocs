# 迁移已有 Apple 工程

## 先判断工程模式

普通 [Foundation 模型](objc.md) 用 models_only 和 ARC，不需要 TUP。旧协议对象需要配套运行库，先核对[源码版本](../tarsc/versions.md)。公开的 0ee48ea 使用 JceObjectV2.h，不能直接满足生成代码的 TarsObjectV2.h 依赖。继续使用旧运行库时保留配套旧生成代码。以下用 29c605b，在含 [Hello.tars](../tarsc/Hello.tars) 的目录验证两种构建。TARS_ROOT 指向 tup 的父目录。

```sh
headers="$TARS_ROOT/tup/tup-oc/tup/tup/Serializable"
tarsc --compat=tars2oc --arc --dir=legacy Hello.tars
clang -fsyntax-only -fobjc-arc -I"$headers" legacy/TestAppUser.m
tarsc --compat=tars2oc --dir=manual Hello.tars
clang -fsyntax-only -fno-objc-arc -I"$headers" manual/TestAppUser.m
```

两条编译命令都应成功。Xcode 只加入与目标匹配的一组 .h 和 .m，配置 Header Search Paths 并链接原运行库。默认兼容输出包含 [super dealloc]，只能用于手动内存管理。ARC 工程若出现 explicit message send of dealloc，重新生成时加 --arc。以上只检查生成文件的语法，仍需对照历史报文验证业务数据。

## 切换步骤

1. 保存现有 IDL、生成参数、运行库版本及真实对端的脱敏请求和响应。先区分 JSON、结构体字段流和完整 TUP 数据包。
2. 使用 TarsObjectV2.h 的工程先在独立目录执行 `tarsc --compat=tars2oc --arc --dir=legacy Hello.tars`，按[兼容参数](../tarsc-other-tools.md)核对 ARC、前缀和命名空间，继续链接原运行库。不要把 NSObject 模型直接交给旧序列化器。
3. 迁移到 [Swift](swift.md) 时逐个检查字段，保留 tag、必填性和默认值。TarsKit 字段流不处理旧 TUP 包头。含枚举、嵌套结构的旧报文先保留已有解码路径。
4. 用新旧两端交叉读写，验证空值、非 ASCII 字符及未知字段，最后再替换生成目录。失败时回退整套生成文件及其运行库。
