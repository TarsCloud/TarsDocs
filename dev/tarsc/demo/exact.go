package main

import (
	"example.com/hello/gen/go/exact"
	"fmt"
	"github.com/TarsCloud/TarsGo/tars"
	"math"
)

func main() {
	proxy := exact.NewLookupClient("TestApp.HelloServer.ExactObj@tcp -h 127.0.0.1 -p 10000", tars.NewCommunicator())
	for _, id := range []int64{0, -1, 42, 9007199254740991, 9007199254740993, -9007199254740993, math.MinInt64, math.MaxInt64} {
		var result exact.Key
		code, err := proxy.EchoKey(&exact.Key{Id: id}, &result)
		if err != nil || code != 0 || result.Id != id {
			panic(fmt.Sprintf("id=%d got=%d code=%d err=%v", id, result.Id, code, err))
		}
		fmt.Println(result.Id)
	}
}
