import SwiftUI
import WidgetKit

public struct MelotunePlayerWidget: Widget {
    public let kind: String = "MelotunePlayerWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MelotuneTimelineProvider()) { entry in
            MelotunePlayerWidgetView(entry: entry)
                .containerBackground(.ultraThinMaterial, for: .widget)
        }
        .configurationDisplayName("Melotune Player")
        .description("Quick playback controls with Liquid Glass design.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

public struct MelotuneCardWidget: Widget {
    public let kind: String = "MelotuneCardWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MelotuneTimelineProvider()) { entry in
            MelotuneCardWidgetView(entry: entry)
                .containerBackground(.ultraThinMaterial, for: .widget)
        }
        .configurationDisplayName("Melotune Card")
        .description("Detailed track artwork, real-time progress, and transport controls.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

public struct MelotuneVinylWidget: Widget {
    public let kind: String = "MelotuneVinylWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MelotuneTimelineProvider()) { entry in
            MelotuneVinylWidgetView(entry: entry)
                .containerBackground(.ultraThinMaterial, for: .widget)
        }
        .configurationDisplayName("Melotune Vinyl")
        .description("Grooved vinyl disc visualization and desktop playback.")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct MelotuneWidgetsBundle: WidgetBundle {
    var body: some Widget {
        MelotunePlayerWidget()
        MelotuneCardWidget()
        MelotuneVinylWidget()
    }
}
