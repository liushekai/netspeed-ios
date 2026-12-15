import SwiftUI
import Charts

struct ContentView: View {
    @StateObject private var engine = Engine()
    @StateObject private var keepAlive = KeepAlive()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text("实时网速 v2").font(.title2.bold())
                VStack(spacing: 8) {
                    Label(formatSpeed(engine.download), systemImage: "arrow.down.circle.fill")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.green)
                    Label(formatSpeed(engine.upload), systemImage: "arrow.up.circle.fill")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(.blue)
                }
                Chart(Array(engine.history.enumerated()), id: \.offset) { item in
                    LineMark(x: .value("t", item.offset), y: .value("MB/s", item.element / 1024 / 1024))
                }
                .frame(height: 120)
                Button(engine.running ? "停止" : "开始灵动岛") {
                    if engine.running {
                        engine.stop(); keepAlive.stop()
                    } else {
                        keepAlive.start(); engine.start()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Text(keepAlive.statusText + "  " + engine.statusText)
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text("开始后切到桌面：灵动岛显示下载速度·秒数，秒数每秒跳动即正常。不占 VPN，可与代理同时用；后台近静音保活会多耗一点电，上滑杀掉后岛会变灰。")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
}
