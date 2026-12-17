package main

import (
	"example.com/hello/gen/go/demo"
	"example.com/hello/gen/go/testapp"
	"github.com/TarsCloud/TarsGo/tars"
)

type service struct{}

func (service) Hello(no int32, name string) (string, error) {
	return "Hello, " + name, nil
}

func (service) GetUser(id int64, user *demo.UserInfo) (int32, error) {
	*user = demo.UserInfo{Id: id, Name: "Tars", Status: demo.UserStatus_NORMAL,
		Tags: []string{"developer"}, Attrs: map[string]string{"lang": "go"}}
	return 0, nil
}

func (s service) GetUsers(ids []int64, users *[]demo.UserInfo) (int32, error) {
	for _, id := range ids {
		var user demo.UserInfo
		if code, err := s.GetUser(id, &user); err != nil || code != 0 {
			return code, err
		}
		*users = append(*users, user)
	}
	return 0, nil
}

// 仅演示入参校验，不写入数据库。
func (service) UpdateUser(user *demo.UserInfo) (int32, error) {
	if user.Name == "" {
		return -1, nil
	}
	return 0, nil
}

func main() {
	if cfg := tars.GetServerConfig(); cfg == nil || cfg.App != "TestApp" {
		panic("pass --config=server.conf")
	}
	testapp.NewHello().AddServant(service{}, "TestApp.HelloServer.HelloObj")
	demo.NewUserService().AddServant(service{}, "TestApp.HelloServer.UserObj")
	tars.Run()
}
