package main

import (
	"example.com/hello/gen/go/testapp"
	"fmt"
	"github.com/TarsCloud/TarsGo/tars"
)

func main() {
	hello := testapp.NewHelloClient("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000", tars.NewCommunicator())
	msg, err := hello.Hello(1, "Tars")
	if err != nil {
		panic(err)
	}
	if msg != "Hello, Tars" {
		panic(msg)
	}
	fmt.Println(msg)
}
