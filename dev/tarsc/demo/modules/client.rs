#[path = "generated/App.rs"] mod app;
#[path = "generated/Service.rs"] mod service;

use app::app::State;
use service::app::ServiceProxy;
use tars_core::Context;
use tars_rpc::Communicator;

#[tokio::main]
async fn main() -> tars_core::Result<()> {
    let comm = Communicator::new();
    let proxy = ServiceProxy::new(
        comm.string_to_proxy("TestApp.HelloServer.JobObj@tcp -h 127.0.0.1 -p 10000")?,
    );
    let ctx = Context::with_timeout(std::time::Duration::from_secs(5));
    let (state, job) = proxy.next(ctx, State::OPEN).await?;
    println!("{} {} {}", state.0, job.id, job.state.0);
    Ok(())
}
