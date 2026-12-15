import ActivityKit
import Foundation

struct NetSpeedAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var downloadBytesPerSec: Double
        var uploadBytesPerSec: Double
        var seq: Int
        var updatedAt: Date
    }
    var title: String
}

func formatSpeed(_ bytesPerSec: Double) -> String {
    if bytesPerSec < 1024 { return String(format: "%.0f B/s", bytesPerSec) }
    if bytesPerSec < 1024 * 1024 { return String(format: "%.1f KB/s", bytesPerSec / 1024) }
    if bytesPerSec < 1024 * 1024 * 1024 { return String(format: "%.2f MB/s", bytesPerSec / 1024 / 1024) }
    return String(format: "%.2f GB/s", bytesPerSec / 1024 / 1024 / 1024)
}

func formatSpeedShort(_ bytesPerSec: Double) -> String {
    if bytesPerSec < 1024 { return String(format: "%.0fB", bytesPerSec) }
    if bytesPerSec < 1024 * 1024 { return String(format: "%.0fK", bytesPerSec / 1024) }
    if bytesPerSec < 1024 * 1024 * 1024 { return String(format: "%.1fM", bytesPerSec / 1024 / 1024) }
    return String(format: "%.1fG", bytesPerSec / 1024 / 1024 / 1024)
}
