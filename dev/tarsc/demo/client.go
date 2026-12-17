package main

import (
	"context"
	"example.com/hello/gen/go/demo"
	"example.com/hello/gen/go/testapp"
	"fmt"
	"github.com/TarsCloud/TarsGo/tars"
	"os"
	"time"
)

func check(code int32, err error) {
	if err != nil {
		panic(err)
	}
	if code != 0 {
		panic(code)
	}
}

func main() {
	comm := tars.NewCommunicator()
	hello := testapp.NewHelloClient("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000", comm)
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	msg, err := hello.HelloWithContext(ctx, 1, "Tars")
	if err != nil {
		panic(err)
	}
	if msg != "Hello, Tars" {
		panic(msg)
	}
	proxy := demo.NewUserServiceClient("TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001", comm)
	var user demo.UserInfo
	check(proxy.GetUser(42, &user))
	for _, id := range []int64{1, 999, 9007199254740991} {
		var one demo.UserInfo
		check(proxy.GetUser(id, &one))
		verify(one, id)
	}
	for _, ids := range [][]int64{{42, 43}, {43, 42}, {42, 42, 43}, {}, {999}} {
		var users []demo.UserInfo
		check(proxy.GetUsers(ids, &users))
		if len(users) != len(ids) {
			panic(fmt.Sprintf("getUsers(%v): %v", ids, users))
		}
		for i, id := range ids {
			verify(users[i], id)
		}
	}
	verify(user, 42)
	check(proxy.UpdateUser(&user))
	user.Name = "小林 🌏\n\""
	user.Tags = []string{}
	user.Attrs = map[string]string{"one": "一", "two": "二"}
	check(proxy.UpdateUser(&user))
	user.Name = ""
	if code, err := proxy.UpdateUser(&user); err != nil || code != -1 {
		panic("expected business code -1")
	}
	fmt.Println(msg, user.Id)
}

func verify(user demo.UserInfo, id int64) {
	want := os.Getenv("TARS_EXPECT_LANG")
	if want != "" && user.Attrs["lang"] != want {
		panic(fmt.Sprintf("expected lang %s, got %s", want, user.Attrs["lang"]))
	}
	if user.Id != id || user.Name != "Tars" || user.Status != demo.UserStatus_NORMAL || user.Attrs["lang"] == "" || len(user.Tags) != 1 || user.Tags[0] != "developer" {
		panic(fmt.Sprintf("expected id %d, got %+v", id, user))
	}
}
