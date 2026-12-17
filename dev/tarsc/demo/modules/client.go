package main

import (
	"fmt"

	"example.com/hello/gen/rpc/app"
	"github.com/TarsCloud/TarsGo/tars"
)

func main() {
	proxy := app.NewServiceClient("TestApp.HelloServer.JobObj@tcp -h 127.0.0.1 -p 10000", tars.NewCommunicator())
	var job app.Job
	state, err := proxy.Next(app.State_OPEN, &job)
	if err != nil {
		panic(err)
	}
	fmt.Println(int32(state), job.Id, int32(job.State))
}
