import com.qq.tars.client.Communicator;
import com.qq.tars.client.CommunicatorConfig;
import com.qq.tars.client.CommunicatorFactory;
import com.qq.tars.common.support.Holder;
import orders.OrderServicePrx;
import shop.OrderInfo;

public class OrderClient {
    public static void main(String[] args) throws Exception {
        Communicator comm = CommunicatorFactory.getInstance().getCommunicator(new CommunicatorConfig());
        try {
            OrderServicePrx proxy = comm.stringToProxy(OrderServicePrx.PROXY,
                "Store.ShopServer.OrderObj@tcp -h 127.0.0.1 -p 10000");
            Holder<OrderInfo> out = new Holder<>();
            int ret = proxy.getOrder(42, out);
            if (ret != 0) throw new IllegalStateException("getOrder returned " + ret);
            OrderInfo order = out.value;
            System.out.println(order.id + " " + order.buyer.name + " " + order.amountCents);
            int missing = proxy.getOrder(999, new Holder<OrderInfo>());
            if (missing != -2) throw new IllegalStateException("unexpected code " + missing);
            System.out.println("missing " + missing);
        } finally {
            comm.shutdown();
        }
    }
}
