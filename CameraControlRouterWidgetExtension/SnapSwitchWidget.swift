import SwiftUI
import WidgetKit

struct CameraControlRouterEntry: TimelineEntry {
    let date: Date
}

struct CameraControlRouterProvider: TimelineProvider {
    func placeholder(in context: Context) -> CameraControlRouterEntry {
        CameraControlRouterEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (CameraControlRouterEntry) -> Void) {
        completion(CameraControlRouterEntry(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CameraControlRouterEntry>) -> Void) {
        let entry = CameraControlRouterEntry(date: Date())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct CameraControlRouterWidgetEntryView: View {
    var entry: CameraControlRouterProvider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Quick Switch")
                .font(.headline)
            Text("Use Camera Control to launch")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct CameraControlRouterWidget: Widget {
    let kind: String = "com.example.CameraControlRouter.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CameraControlRouterProvider()) { entry in
            CameraControlRouterWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Quick Switch")
        .description("Shows Quick Switch status.")
        .supportedFamilies([.systemSmall])
    }
}
