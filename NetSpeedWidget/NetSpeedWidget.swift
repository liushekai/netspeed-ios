import ActivityKit
import SwiftUI
import WidgetKit

@main
struct NetSpeedWidgetBundle: WidgetBundle {
    var body: some Widget { NetSpeedLiveActivity() }
}

struct NetSpeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NetSpeedAttributes.self) { context in
            HStack {
                Label(formatSpeed(context.state.downloadBytesPerSec), systemImage: "arrow.down")
                    .foregroundStyle(.green)
                Spacer()
                Text(":\(Calendar.current.component(.second, from: context.state.updatedAt))")
                    .font(.caption).monospacedDigit().foregroundStyle(.secondary)
                Spacer()
                Label(formatSpeed(context.state.uploadBytesPerSec), systemImage: "arrow.up")
                    .foregroundStyle(.blue)
            }
            .padding()
            .activityBackgroundTint(.black.opacity(0.6))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(formatSpeed(context.state.downloadBytesPerSec), systemImage: "arrow.down")
                        .foregroundStyle(.green)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Label(formatSpeed(context.state.uploadBytesPerSec), systemImage: "arrow.up")
                        .foregroundStyle(.blue)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("更新 \(context.state.updatedAt.formatted(date: .omitted, time: .standard)) #\(context.state.seq)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "arrow.down").foregroundStyle(.green)
            } compactTrailing: {
                Text("\(formatSpeedShort(context.state.downloadBytesPerSec))·\(Calendar.current.component(.second, from: context.state.updatedAt))")
                    .font(.caption2).monospacedDigit()
            } minimal: {
                Image(systemName: "speedometer")
            }
        }
    }
}
