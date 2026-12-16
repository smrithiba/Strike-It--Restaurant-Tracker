/// The no-connection message's state (place-lookup "No connection").
struct NoConnectionModel {
    let lookups: PlaceLookups

    /// Which showing is up; nil while the message is closed. A new number is a new message.
    var showing: Int? {
        lookups.showsNoConnection ? lookups.noConnectionShowings : nil
    }

    func retry() {
        lookups.retry()
    }

    func notNow() {
        lookups.dismissNoConnection()
    }
}
