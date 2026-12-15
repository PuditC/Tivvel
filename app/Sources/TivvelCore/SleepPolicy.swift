import Foundation

public enum ThermalLevel: Int, Comparable {
    case nominal, fair, serious, critical

    public static func < (lhs: ThermalLevel, rhs: ThermalLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct PowerReading {
    public let onBattery: Bool
    public let batteryPercent: Int?
    public let thermal: ThermalLevel

    public init(onBattery: Bool, batteryPercent: Int?, thermal: ThermalLevel) {
        self.onBattery = onBattery
        self.batteryPercent = batteryPercent
        self.thermal = thermal
    }
}

public enum SleepPolicy {
    public static func shouldPreventSleep(enabled: Bool, isBusy: Bool, lastBusyAt: Date?, now: Date, grace: TimeInterval, power: PowerReading) -> Bool {
        guard enabled, power.thermal < .serious else { return false }
        if power.onBattery, let percent = power.batteryPercent, percent < 20 { return false }
        if isBusy { return true }
        guard let lastBusyAt = lastBusyAt else { return false }
        return now.timeIntervalSince(lastBusyAt) <= grace
    }
}
