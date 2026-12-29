import Foundation

public enum BackupPeriod: Int, CaseIterable, Sendable {
    case daily = 1
    case weekly = 2
    case monthly = 3
}
