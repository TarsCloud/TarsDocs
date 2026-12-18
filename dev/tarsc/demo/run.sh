#!/usr/bin/env bash
# 每次只构建指定目标，生成文件、日志和二进制都在临时目录中。
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=${TARS_ROOT:-$(cd "$here/../../../.." && pwd)}
[[ -d $root ]] || { echo "Invalid TARS_ROOT: $root" >&2; exit 1; }
root=$(cd "$root" && pwd)
require_sdk() {
    [[ -e $1 ]] || {
        echo "Missing $1. Set TARS_ROOT or initialize the $2 submodule. See demo/README.md." >&2
        exit 1
    }
}
compiler=$(command -v "${TARSC_DEMO:-${TARSC_EXECUTABLE:-tarsc}}") || { echo 'Set TARSC_DEMO or add tarsc to PATH' >&2; exit 1; }
[[ $compiler = /* ]] || compiler="$PWD/$compiler"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
cp "$here"/../{Hello,UserService}.tars .
idl=(Hello.tars UserService.tars)
target=${1:-go}
side=client
case "$target" in
    cpp-server|java-server|kotlin-server|node-server|typescript-server|python-server|cpp-hello|java-hello|kotlin-hello|node-hello|typescript-hello|python-hello)
    target=${target%-*}
    side=hello
    cp "$here/dual.conf" hello.conf ;;
    php-server) target=php; side=users ;;
    go-hello|php-hello)
    target=${target%-hello}
    side=hello
    idl=(Hello.tars)
    cp "$here/hello.conf" . ;;
esac
case "$target" in
    node-exact|typescript-exact)
        ln -s "${NODE_TEST_ROOT:?Set NODE_TEST_ROOT}/node_modules" node_modules
        "$compiler" "--${target%-*}_out=runtime=tars,server=true,long_type=string:gen/exact" "$here/../Exact.tars"
        if [[ $target == typescript-exact ]]; then
            cp "$here/exact.ts" .
            node node_modules/typescript/bin/tsc --strict --skipLibCheck --target ES2020 --module commonjs --types node exact.ts
            node exact.js
        else
            cp "$here/exact.cjs" .
            node exact.cjs
        fi ;;
    server|go|go-exact)
        if [[ $target == go-exact ]]; then idl=("$here/../Exact.tars"); fi
        go_sdk=${TARSGO_DIR:-$root/go}
        require_sdk "$go_sdk/go.mod" go
        export GOWORK=off
        "$compiler" --go_out=gen/go "${idl[@]}"
        go mod init example.com/hello
        go mod edit -replace "github.com/TarsCloud/TarsGo=$go_sdk"

        case "$target-$side" in
            server-client) cp "$here/server.go" main.go ;;
            go-exact-client) cp "$here/exact.go" main.go ;;
            go-hello) cp "$here/hello_only.go" main.go ;;
            *) cp "$here/client.go" main.go ;;
        esac
        go build -mod=mod -o app .
        if [[ $target == server ]]; then
            cp "$here/server.conf" .
            echo 'HelloObj 127.0.0.1:10000 / UserObj 127.0.0.1:10001'
            ./app --config=server.conf
        else
            ./app
        fi ;;
    cpp)
        "$compiler" --cpp_out=gen/cpp "${idl[@]}"
        if [[ -n ${TARSCPP_INSTALL:-} ]]; then
            includes=(-I"$TARSCPP_INSTALL/include")
            lib="$TARSCPP_INSTALL/lib"
        else
            includes=(-I"$root/cpp/util/include" -I"$root/cpp/servant")
            build_dir=${TARSCPP_BUILD_DIR:-$root/cpp/build-tarsc}
            if [[ -z ${TARSCPP_BUILD_DIR:-} && ! -f $build_dir/lib/libtarsservant.a ]]; then
                build_dir="$root/cpp/build"
            fi
            lib="$build_dir/lib"
        fi
        require_sdk "$lib/libtarsservant.a" cpp
        libs=(-ltarsservant -ltarsutil -lpthread -ldl)
        if [[ $(uname) == Darwin ]]; then libs+=(-liconv); fi
        source_cpp=client.cpp
        if [[ $side == hello ]]; then source_cpp=HelloServer.cpp; fi
        "${CXX:-c++}" -std=c++17 -Igen/cpp "${includes[@]}" "$here/$source_cpp" -L"$lib" "${libs[@]}" -o app
        if [[ $side == hello ]]; then ./app --config=hello.conf; else ./app; fi ;;
    java|kotlin|android)
        jbin=${JAVA_HOME:+$JAVA_HOME/bin/}
        if [[ $target == android ]]; then
            "$compiler" --android_out=client:gen/android "${idl[@]}"
            cpj=${TARS_ANDROID_CP:-$root/java/tars-android/build/libs/tars-android-2.0.0.jar:$root/java/tars-codec/build/libs/tars-codec-2.0.0.jar}
            main=AndroidClient
        else
            "$compiler" "--${target}_out=gen/$target" "${idl[@]}"
            jars="$root/java/examples/tars-native-server/build/install/tars-native-server/lib"
            cpj=${TARSJAVA_CP:-}
            if [[ -z $cpj ]]; then
                require_sdk "$jars" java
                cpj=$(find "$jars" -name '*.jar' | paste -sd: -)
            fi
            main=Client
        fi
        if [[ $side == hello ]]; then main=HelloServer; fi
        mkdir classes
        if [[ $target == kotlin ]]; then
            "${KOTLINC:-kotlinc}" -cp "$cpj" -d classes gen/kotlin/*/*.kt "$here/$main.kt"
            main=${main}Kt
        else
            src=gen/java
            if [[ $target == android ]]; then src=gen/android/prx; fi
            "${jbin}javac" -proc:none -cp "$cpj" -d classes "$src"/*/*.java "$here/$main.java"
        fi
        "${jbin}java" -cp "classes:$cpj" "$main" ;;
    node|typescript)
        ln -s "${NODE_TEST_ROOT:?Set NODE_TEST_ROOT to the absolute npm project path}/node_modules" node_modules
        opts=runtime=tars,client=true,long_type=string
        if [[ $side == hello && $target == node ]]; then
            "$compiler" --node_out=runtime=tars,server=true,long_type=string:gen/server "${idl[@]}"
            cp "$here/hello_server.cjs" .
            node hello_server.cjs
        elif [[ $side == hello ]]; then
            "$compiler" --typescript_out=runtime=tars,server=true,long_type=string:gen/ts "${idl[@]}"
            cp "$here/hello_server.ts" .
            node node_modules/typescript/bin/tsc --strict --skipLibCheck --target ES2020 --module commonjs --types node hello_server.ts
            node hello_server.js
        elif [[ $target == node ]]; then
            "$compiler" "--node_out=$opts:gen/node" "${idl[@]}"
            cp "$here/client.cjs" .
            node client.cjs
        else
            "$compiler" "--typescript_out=$opts:gen/ts" "${idl[@]}"
            cp "$here"/{client.ts,tsconfig.json} .
            node node_modules/typescript/bin/tsc
            node dist/client.js
        fi ;;
    python)
        "$compiler" --python_out=gen/python "${idl[@]}"
        source_py=client.py
        if [[ $side == hello ]]; then source_py=hello_server.py; fi
        PYTHONPATH="$work/gen/python${PYTHONPATH:+:$PYTHONPATH}" "${TARSPYTHON_BIN:-python3}" "$here/$source_py" ;;
    php)
        "$compiler" --php_out=gen/php "${idl[@]}"
        php=${TARSPHP_BIN:-php}
        "$php" -r 'exit(PHP_INT_SIZE===8 && extension_loaded("sockets") && class_exists("TUPAPI") ? 0 : 1);' ||
            { echo 'Need 64-bit PHP CLI, sockets and phptars' >&2; exit 1; }
        source_php=client.php
        if [[ $side == hello ]]; then source_php=hello_server.php; fi
        if [[ $side == users ]]; then source_php=user_server.php; fi
        sdk_php=${TARSPHP_DIR:-$root/php}
        if [[ $side != client ]]; then require_sdk "$sdk_php/tars-server/src" php
        else require_sdk "$sdk_php/tars-client/src" php; fi
        TARSPHP_DIR="$sdk_php" "$php" "$here/$source_php" ;;
    rust|rust-server)
        "$compiler" --rust_out=src/generated "${idl[@]}"
        if [[ $target == rust ]]; then cp "$here/client.rs" src/main.rs; else cp "$here/server.rs" src/main.rs; fi
        rust_sdk=${TARSRUST_DIR:-$root/rust}
        require_sdk "$rust_sdk/tars-core/Cargo.toml" rust
        # 固定相对路径，避免把用户路径当成 sed 指令或 TOML 字符串解析。
        ln -s "$rust_sdk" sdk
        sed -e 's|@RUST@|sdk|g'  -e "s/hello-client/hello-$target/" "$here/Cargo.toml.in" > Cargo.toml
        cargo run --quiet ;;
    c)
        "$compiler" --c_out=gen/c Hello.tars
        tup="$root/tup/tup-c"
        require_sdk "$tup/Tars_c.c" tup
        "${CC:-cc}" -fsigned-char -I"$tup" -c "$tup/Tars_c.c" -o runtime.o
        "${CC:-cc}" -std=c99 -fsigned-char -I"$tup" -Igen/c gen/c/Hello.c "$here/check.c" runtime.o -o app
        ./app ;;
    csharp)
        "$compiler" --csharp_out=gen/cs Hello.tars
        compiler_cs=(csc)
        if [[ -n ${CSC_EXE:-} ]]; then compiler_cs=(mono "$CSC_EXE"); fi
        "${compiler_cs[@]}" -nologo -out:app.exe gen/cs/TestApp/*.cs "$here/Check.cs"
        mono app.exe ;;
    swift)
        "$compiler" --swift_out=models_only:gen/swift Hello.tars
        swiftc gen/swift/TestApp/*.swift "$here/main.swift" -o app
        ./app ;;
    objc)
        "$compiler" --objc_out=models_only:gen/objc Hello.tars
        clang -fobjc-arc -framework Foundation -Igen/objc gen/objc/*.m "$here/main.m" -o app
        ./app ;;
    *) echo 'See demo/README.md for client and server targets (e.g. server, go, cpp-server)' >&2; exit 2 ;;
esac
