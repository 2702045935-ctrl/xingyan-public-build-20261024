import SwiftUI
import UIKit
import MapKit

struct TrueMapEarthOrb: View {
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mapImage: UIImage?
    @State private var floating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0x1A5E91),
                            Color(hex: 0x0B3356),
                            Color(hex: 0x041725)
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: 54
                    )
                )

            if let mapImage {
                Image(uiImage: mapImage)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFill()
                    .clipShape(Circle())
            } else {
                Image(systemName: "globe.americas.fill")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x8AD8FF),
                                Color(hex: 0x17628F)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            AvatarSphereFinish(
                shape: AnyShape(Circle()),
                intensity: 1.20
            )

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.74),
                            Color.white.opacity(0.10),
                            Color.black.opacity(0.36)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        }
        .frame(width: 92, height: 92)
        .shadow(color: Color.black.opacity(0.24), radius: 12, y: 6)
        .offset(y: floating ? -1.4 : 1.4)
        .animation(
            reduceMotion || !surfaceMotionActive
                ? nil
                : .easeInOut(duration: 2.8)
                    .repeatForever(autoreverses: true),
            value: floating
        )
        .task(id: 240) {
            mapImage = await WorldMapSnapshotCache.shared.image(
                pixelSide: 240
            )
        }
        .onAppear {
            floating = surfaceMotionActive && !reduceMotion
        }
        .onChange(of: surfaceMotionActive) { active in
            floating = active && !reduceMotion
        }
        .onChange(of: reduceMotion) { reduced in
            floating = surfaceMotionActive && !reduced
        }
        .accessibilityLabel(Tr("真实世界地图地球"))
    }
}

@MainActor
private final class WorldMapSnapshotCache {
    static let shared = WorldMapSnapshotCache()

    private var cached: UIImage?
    private var inFlight: Task<UIImage?, Never>?

    func image(pixelSide: CGFloat) async -> UIImage? {
        if let cached { return cached }
        if let inFlight { return await inFlight.value }
        let task = Task<UIImage?, Never> {
            let side = max(120, pixelSide)
            let options = MKMapSnapshotter.Options()
            options.mapType = .mutedStandard
            options.size = CGSize(width: side, height: side)
            options.scale = 1
            options.showsBuildings = false
            options.pointOfInterestFilter = .excludingAll
            options.region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(
                    latitude: 18,
                    longitude: 0
                ),
                span: MKCoordinateSpan(
                    latitudeDelta: 135,
                    longitudeDelta: 355
                )
            )
            let snapshotter = MKMapSnapshotter(options: options)
            return await withCheckedContinuation { continuation in
                snapshotter.start(with: .global(qos: .utility)) {
                    snapshot, _ in
                    continuation.resume(returning: snapshot?.image)
                }
            }
        }
        inFlight = task
        let image = await task.value
        cached = image
        inFlight = nil
        return image
    }
}
