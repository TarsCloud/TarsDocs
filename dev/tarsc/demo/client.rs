#[path = "generated/Hello.rs"]
mod hello;
#[path = "generated/UserService.rs"]
mod users;

use hello::test_app::HelloProxy;
use tars_core::Context;
use tars_rpc::Communicator;
use users::demo::UserServiceProxy;

#[tokio::main]
async fn main() -> tars_core::Result<()> {
    let comm = Communicator::new();
    let hello = HelloProxy::new(
        comm.string_to_proxy("TestApp.HelloServer.HelloObj@tcp -h 127.0.0.1 -p 10000")?,
    );
    let users = UserServiceProxy::new(
        comm.string_to_proxy("TestApp.HelloServer.UserObj@tcp -h 127.0.0.1 -p 10001")?,
    );
    let ctx = Context::with_timeout(std::time::Duration::from_secs(5));
    let msg = hello.hello(ctx, 1, "Tars".into()).await.map_err(|err| {
        eprintln!("Hello RPC failed: {err}");
        err
    })?;
    let (code, user) = users.get_user(Context::new(), 42).await?;
    assert_eq!(msg, "Hello, Tars");
    assert_eq!(code, 0, "getUser failed");
    assert_eq!((user.id, user.name.as_str()), (42, "Tars"));
    println!("{} {}", msg, user.id);
    Ok(())
}
