import { Orders } from "./gen/ts/OrderServiceProxy";
const { client } = require("@tars/rpc");

async function main() {
    const proxy: Orders.OrderServiceProxy = client.stringToProxy(
        Orders.OrderServiceProxy, "Store.ShopServer.OrderObj@tcp -h 127.0.0.1 -p 10000");
    const { response } = await proxy.getOrder(42);
    if (response.return !== 0) throw new Error("getOrder returned " + response.return);
    const order = response.arguments.order;
    console.log(order.id, order.buyer.name, order.amountCents);
    const missing = (await proxy.getOrder(999)).response.return;
    if (missing !== -2) throw new Error("unexpected code " + missing);
    console.log("missing", missing);
}

main().then(() => process.exit(0), error => { console.error(error); process.exit(1); });
