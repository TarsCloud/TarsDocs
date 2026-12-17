#[path = "generated/Hello.rs"]
mod hello;
#[path = "generated/UserService.rs"]
mod users;

use hello::test_app::{Hello, HelloServant};
use tars_core::{Context, Result};
use tars_rpc::Application;
use users::demo::{UserInfo, UserService, UserServiceServant};

struct Service;

#[async_trait::async_trait]
impl Hello for Service {
    async fn hello(&self, _: &Context, _: i32, name: String) -> Result<String> {
        Ok(format!("Hello, {name}"))
    }
}

fn user(id: i64) -> UserInfo {
    UserInfo {
        id,
        name: "Tars".into(),
        tags: vec!["developer".into()],
        attrs: [("lang".into(), "rust".into())].into(),
        ..Default::default()
    }
}

#[async_trait::async_trait]
impl UserService for Service {
    async fn get_user(&self, _: &Context, id: i64) -> Result<(i32, UserInfo)> {
        Ok((0, user(id)))
    }
    async fn get_users(&self, _: &Context, ids: Vec<i64>) -> Result<(i32, Vec<UserInfo>)> {
        Ok((0, ids.into_iter().map(user).collect()))
    }
    async fn update_user(&self, _: &Context, value: UserInfo) -> Result<i32> {
        Ok(if value.name.is_empty() { -1 } else { 0 })
    }
}

#[tokio::main]
async fn main() -> Result<()> {
    let app = Application::new();
    app.add_servant(
        "TestApp.HelloServer.HelloObj",
        HelloServant::new(Service),
        "127.0.0.1:10000",
    )?;
    app.add_servant(
        "TestApp.HelloServer.UserObj",
        UserServiceServant::new(Service),
        "127.0.0.1:10001",
    )?;
    app.run().await
}
