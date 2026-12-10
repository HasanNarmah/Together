import Foundation

extension Date {
    /// Compact elapsed time such as "now", "5m", "3h", "22d" or "6w", as used in the message list.
    func shortElapsedDescription(relativeTo now: Date = .now) -> String {
        let seconds = max(0, now.timeIntervalSince(self))
        switch seconds {
        case ..<60: return "now"
        case ..<3_600: return "\(Int(seconds / 60))m"
        case ..<86_400: return "\(Int(seconds / 3_600))h"
        case ..<(86_400 * 7 * 5): return "\(Int(seconds / 86_400))d"
        default: return "\(Int(seconds / (86_400 * 7)))w"
        }
    }
}
