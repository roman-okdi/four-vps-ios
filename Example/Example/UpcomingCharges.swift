import Foundation
import FourVPS

/// What the rents ending within the next 30 days will take from the balance.
///
/// The horizon equals the prolongation period (a month), so every server is charged at most once.
struct UpcomingCharges {

    static let horizonDays = 30

    struct Charge: Identifiable {
        let server: Server
        let date: Date
        /// `false` when the balance runs out by this charge; `nil` when that is unknown.
        let isCovered: Bool?

        var id: Int { server.id }
    }

    /// Servers with autoprolong, in the order they will be charged.
    private(set) var charges: [Charge] = []
    /// Servers without autoprolong: nothing is charged, the rent just ends.
    private(set) var expiring: [Server] = []
    private(set) var total: Double = 0
    /// Some price is missing, so `total` is only a lower bound.
    private(set) var hasUnknownPrices = false
    /// Money to add for all charges to go through.
    private(set) var shortfall: Double?

    init(servers: [Server], balance: Double?, now: Date = .now) {
        let end = now.addingTimeInterval(TimeInterval(Self.horizonDays) * 24 * 60 * 60)
        let ending = servers
            .compactMap { server in server.expiresAt.map { (server: server, date: $0) } }
            .filter { $0.date <= end }
            .sorted { ($0.date, $0.server.id) < ($1.date, $1.server.id) }

        expiring = ending.map(\.server).filter { !$0.isAutoprolongEnabled }
        for (server, date) in ending where server.isAutoprolongEnabled {
            if let price = server.price {
                total += price
            } else {
                hasUnknownPrices = true
            }
            let isCovered: Bool? = if let balance, balance < total {
                false
            } else if balance == nil || hasUnknownPrices {
                nil
            } else {
                true
            }
            charges.append(Charge(server: server, date: date, isCovered: isCovered))
        }
        shortfall = balance.map { max(0, total - $0) }
    }
}
