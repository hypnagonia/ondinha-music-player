import Foundation

public enum TimeFormat {
    /// `0:07`, `3:45`, `1:02:05`. Negative or non-finite times show as `0:00`.
    public static func string(from time: TimeInterval) -> String {
        guard time.isFinite, time > 0 else { return "0:00" }
        let total = Int(time)
        let (hours, minutes, seconds) = (total / 3600, total / 60 % 60, total % 60)
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}
