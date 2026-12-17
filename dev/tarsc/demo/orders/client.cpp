#include "OrderService.h"
#include "servant/Communicator.h"
#include <iostream>

int main() {
    tars::Communicator comm;
    Orders::OrderServicePrx proxy;
    comm.stringToProxy("Store.ShopServer.OrderObj@tcp -h 127.0.0.1 -p 10000", proxy);
    Shop::OrderInfo order;
    const auto ret = proxy->getOrder(42, order);
    if (ret != 0) {
        std::cerr << "getOrder returned " << ret << std::endl;
        return 1;
    }
    std::cout << order.id << " " << order.buyer.name << " " << order.amountCents << std::endl;
    Shop::OrderInfo missing;
    const auto code = proxy->getOrder(999, missing);
    if (code != -2) return 1;
    std::cout << "missing " << code << std::endl;
}
