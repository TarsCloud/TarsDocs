package main

import (
	"example.com/hello/gen/rpc/app"
	"github.com/TarsCloud/TarsGo/tars"
)

type service struct{}

func (service) Next(state app.State, job *app.Job) (app.State, error) {
	if state != app.State_OPEN {
		return state, nil
	}
	*job = app.Job{Id: 42, State: app.State_CLOSED}
	return job.State, nil
}

func main() {
	if tars.GetServerConfig() == nil {
		panic("missing --config")
	}
	app.NewService().AddServant(service{}, "TestApp.HelloServer.JobObj")
	tars.Run()
}
