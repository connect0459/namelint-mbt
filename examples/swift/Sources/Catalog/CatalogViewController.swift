protocol CatalogLoadingProtocol {}

class CatalogViewController {
    var imageUrl: String = ""
    var linkURL: String = ""
    var customerID: Int = 0
    var customerId: Int = 0
    var itemList: [String] = []
    var itemsLoaded: Bool = false
    var showsBanner: Bool = false
    var isNotEmpty: Bool = false

    func show(animated: Bool) {}

    func removeItem(item: String) {}

    func kycStatus(kycID: Int) {}
}

class KycReport {}

class KYCForm {}
