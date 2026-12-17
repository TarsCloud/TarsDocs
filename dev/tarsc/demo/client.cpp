#include "Hello.h"
#include "UserService.h"
#include "servant/Communicator.h"
#include <iostream>

int run() {
    tars::Communicator comm;
    TestApp::HelloPrx hello;
    Demo::UserServicePrx users;
    comm.stringToProxy("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000", hello);
    comm.stringToProxy("TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001", users);
    hello->tars_timeout(5000);
    hello->tars_async_timeout(5000);
    users->tars_timeout(5000);
    // 两种调用分别发送一次请求。只对可重复读取的 hello 这样演示。
    const auto msg = hello->hello(1, "Tars");
    auto future = hello->promise_async_hello(1, "Tars");
    if (future.get()->_ret != msg) return 1;
    Demo::UserInfo user;
    if (msg != "Hello, Tars" || users->getUser(42, user) != 0 ||
        user.id != 42 || user.name != "Tars") return 1;
    std::cout << msg << " " << user.id << std::endl;
    return 0;
}

int main() {
    try {
        return run();
    } catch (const std::exception& error) {
        std::cerr << "Hello RPC failed: " << error.what() << std::endl;
        return 1;
    }
}
