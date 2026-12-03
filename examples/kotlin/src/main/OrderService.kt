package example.orders

class OrderService {
    val orderList: List<Order> = emptyList()
    var enabled: Boolean = true
    val isNotShipped: Boolean = false
    val useCache: Boolean = true
    val sdkInt: Int = 0
    val displayOrder: Int = 0

    fun removeOrder(orderId: Int, msg: String) {}

    fun displayList(count: Int) {}

    fun total(x: Int, y: Int): Int = x + y
}

interface OrderRepositoryInterface

class XmlExporter

class XMLImporter

class Order
