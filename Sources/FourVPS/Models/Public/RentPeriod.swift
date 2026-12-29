import Foundation

/// Server rent period; the raw value is in hours.
public enum RentPeriod: Int, CaseIterable, Sendable {
    case month = 720
    case threeMonths = 2160
    case sixMonths = 4320
    case year = 8640
}
