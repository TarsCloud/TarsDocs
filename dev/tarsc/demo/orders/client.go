package main

import (
	"fmt"

	"example.com/shop/gen/go/accounts"
	"example.com/shop/gen/go/common"
	code "example.com/shop/gen/go/errors"
	"example.com/shop/gen/go/orders"
	"example.com/shop/gen/go/shop"
	"github.com/TarsCloud/TarsGo/tars"
)

func main() {
	proxy := orders.NewOrderServiceClient("Store.ShopServer.OrderObj@tcp -h 127.0.0.1 -p 10000", tars.NewCommunicator())
	for _, id := range []int64{42, 43} {
		o := shop.OrderInfo{Id: id, Buyer: accounts.Buyer{Id: 7, Name: "小林"}, AmountCents: 1990, Attrs: map[string]string{"channel": "app"}}
		ret, err := proxy.CreateOrder(&o)
		if err != nil {
			panic(err)
		}
		if ret != code.OK && ret != code.ALREADY_EXISTS {
			panic(ret)
		}
	}
	var order shop.OrderInfo
	ret, err := proxy.GetOrder(42, &order)
	if err != nil {
		panic(err)
	}
	if ret != code.OK {
		panic(ret)
	}
	fmt.Println(order.Id, order.Buyer.Name, order.AmountCents, order.Attrs["channel"])

	var rows []shop.OrderInfo
	ret, err = proxy.GetOrders([]int64{42, 43}, &common.Page{Offset: 1, Limit: 1}, &rows)
	if err != nil {
		panic(err)
	}
	if ret != code.OK || len(rows) != 1 {
		panic("expected one order")
	}
	fmt.Println("page", rows[0].Id)

	var missing shop.OrderInfo
	ret, err = proxy.GetOrder(999, &missing)
	if err != nil {
		panic(err)
	}
	if ret != code.NOT_FOUND {
		panic("expected NOT_FOUND")
	}
	fmt.Println("missing", ret)
}
