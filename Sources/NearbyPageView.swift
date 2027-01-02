import SwiftUI
import CoreLocation
import MapKit
import UIKit
import XingyanNearbyCore

struct RadarWedge: Shape {
    var span: Double = 60
    var lead: Double = 0
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        p.move(to: c)
        p.addArc(center: c, radius: max(rect.width, rect.height) / 2,
                 startAngle: .degrees(-span + lead), endAngle: .degrees(lead),
                 clockwise: false)
        p.closeSubpath()
        return p
    }
}

private struct NearbyGlobeGrid: View {
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                ForEach([CGFloat(0.32), 0.62, 0.88], id: \.self) { ratio in
                    Ellipse()
                        .stroke(Color.white.opacity(0.12),
                                lineWidth: 0.7)
                        .frame(width: size.width * ratio,
                               height: size.height * 0.98)
                }
                ForEach([CGFloat(0.28), 0.50, 0.72], id: \.self) { ratio in
                    Ellipse()
                        .stroke(Color.white.opacity(0.11),
                                lineWidth: 0.7)
                        .frame(width: size.width * 0.98,
                               height: size.height * ratio)
                }
                Rectangle()
                    .fill(Color.white.opacity(0.10))
                    .frame(height: 0.7)
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 0.7)
            }
            .blendMode(.softLight)
            .drawingGroup(opaque: false, colorMode: .linear)
            .allowsHitTesting(false)
        }
    }
}

final class NearbyLocator: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var lat: Double?
    @Published var lng: Double?
    @Published var accuracy: Double?
    @Published var denied = false
    @Published var asking = false
    @Published var failureText = ""

    private let mgr = CLLocationManager()
    private var live = false

    override init() {
        super.init()
        mgr.delegate = self
        mgr.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        mgr.distanceFilter = 20
    }

    func start() {
        live = false
        requestAuthorizationOrLocation()
    }

    func startLive() {
        live = true
        requestAuthorizationOrLocation()
    }

    func stop() {
        live = false
        mgr.stopUpdatingLocation()
    }

    private func requestAuthorizationOrLocation() {
        switch mgr.authorizationStatus {
        case .denied, .restricted:
            denied = true
            asking = false
            failureText = "定位权限未开启"
        case .notDetermined:
            asking = true
            mgr.requestWhenInUseAuthorization()
        default:
            denied = false
            asking = false
            failureText = ""
            if live { mgr.startUpdatingLocation() } else { mgr.requestLocation() }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        Task { @MainActor in
            switch m.authorizationStatus {
            case .denied, .restricted:
                self.denied = true
                self.asking = false
                self.failureText = "定位权限未开启"
            case .notDetermined:
                self.asking = true
            default:
                self.asking = false
                self.denied = false
                self.failureText = ""
                if self.live { m.startUpdatingLocation() } else { m.requestLocation() }
            }
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let loc = locs.last else { return }
        Task { @MainActor in
            self.lat = loc.coordinate.latitude
            self.lng = loc.coordinate.longitude
            self.accuracy = max(0, loc.horizontalAccuracy)
            self.failureText = ""
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            if self.lat == nil {
                self.failureText = "暂时没有拿到定位"
            }
        }
    }
}

private struct NearbyHelloBubbleBurst: View {
    let trigger: Int
    @State private var expanded = false
    @State private var visible = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<7, id: \.self) { index in
                    let angle = Double(index) / 7.0 * .pi * 2
                    let radius = expanded ? CGFloat(48 + (index % 3) * 13) : 2
                    Circle()
                        .stroke(
                            Color(hex: 0x6FE3C4).opacity(
                                expanded ? 0 : 0.68 - Double(index) * 0.045
                            ),
                            lineWidth: 0.9
                        )
                        .frame(width: CGFloat(12 + index % 4 * 3),
                               height: CGFloat(12 + index % 4 * 3))
                        .offset(
                            x: cos(angle) * radius,
                            y: sin(angle) * radius
                        )
                }

                HStack(spacing: 5) {
                    Image(systemName: "hand.wave.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(Tr("打个招呼"))
                        .font(pf(12, .semibold))
                }
                .foregroundColor(Color(hex: 0x2D715E))
                .padding(.horizontal, 11)
                .frame(height: 28)
                .background(Color(hex: 0xDDF6ED), in: Capsule())
                .overlay(Capsule().stroke(Color(hex: 0x6FE3C4).opacity(0.42),
                                            lineWidth: 0.7))
                .offset(y: expanded ? -44 : 0)
                .opacity(visible && !expanded ? 1 : 0)
            }
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .opacity(visible ? 1 : 0)
        .onChange(of: trigger) { value in
            guard value > 0 else { return }
            visible = true
            expanded = false
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.78)) {
                    expanded = true
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
                visible = false
            }
        }
        .accessibilityHidden(true)
    }
}

private enum NearbyInteractionEffect: Equatable {
    case rose
    case lightning
}

private struct NearbyLightningBoltShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let points: [(CGFloat, CGFloat)] = [
            (0.00, 0.54), (0.17, 0.20), (0.34, 0.82),
            (0.50, 0.24), (0.66, 0.78), (0.83, 0.26),
            (1.00, 0.48)
        ]
        for (index, point) in points.enumerated() {
            let location = CGPoint(
                x: rect.minX + rect.width * point.0,
                y: rect.minY + rect.height * point.1
            )
            if index == 0 {
                path.move(to: location)
            } else {
                path.addLine(to: location)
            }
        }
        return path
    }
}

private struct NearbyInteractionEffectOverlay: View {
    let effect: NearbyInteractionEffect
    let token: Int
    @State private var progress: CGFloat = 0
    @State private var visible = false
    @State private var generation = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if visible {
                    effectView
                        .offset(y: geo.size.height * 0.12)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .allowsHitTesting(false)
        .onChange(of: token) { value in
            guard value > 0, !UIAccessibility.isReduceMotionEnabled else {
                return
            }
            generation &+= 1
            let current = generation
            progress = 0
            visible = true
            let duration: TimeInterval =
                effect == .lightning ? 0.36 : 0.64
            withAnimation(.easeOut(duration: duration)) {
                progress = 1
            }
            DispatchQueue.main.asyncAfter(
                deadline: .now() + duration + 0.08
            ) {
                guard generation == current else { return }
                visible = false
                progress = 0
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var effectView: some View {
        switch effect {
        case .rose:
            ZStack {
                ForEach(0..<7, id: \.self) { index in
                    let angle = Double(index) / 7.0 * .pi * 2
                    let distance = 18 + 46 * progress
                    Ellipse()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0xFF8094),
                                    Color(hex: 0xD91E43)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 12, height: 22)
                        .overlay {
                            Ellipse().stroke(
                                Color.white.opacity(0.26),
                                lineWidth: 0.5
                            )
                        }
                        .rotationEffect(
                            .degrees(Double(index) * 360 / 7 + Double(progress) * 22)
                        )
                        .offset(
                            x: CGFloat(cos(angle)) * distance,
                            y: CGFloat(sin(angle)) * distance
                                - 10 * progress
                        )
                        .scaleEffect(0.42 + 0.78 * progress)
                        .opacity(max(0, 1 - progress) * 0.96)
                }
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: 0xFFE9A8),
                                Color(hex: 0xFF5577),
                                Color(hex: 0xA80F32)
                            ],
                            center: .topLeading,
                            startRadius: 1,
                            endRadius: 15
                        )
                    )
                    .frame(width: 18, height: 18)
                    .scaleEffect(0.52 + 0.72 * progress)
                    .opacity(max(0, 1 - progress))
                    .shadow(
                        color: Color(hex: 0xFF617D).opacity(0.32),
                        radius: 8
                    )
            }
        case .lightning:
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    let angle = Double(index) * 120
                    let radians = angle * .pi / 180
                    ZStack {
                        NearbyLightningBoltShape()
                            .stroke(
                                Color(hex: 0xFFE15A).opacity(0.34),
                                style: StrokeStyle(
                                    lineWidth: 5.5,
                                    lineCap: .round,
                                    lineJoin: .round
                                )
                            )
                        NearbyLightningBoltShape()
                            .trim(from: 0, to: max(0.01, progress))
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white,
                                        Color(hex: 0xFFE45A)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                style: StrokeStyle(
                                    lineWidth: 1.8,
                                    lineCap: .round,
                                    lineJoin: .round
                                )
                            )
                    }
                    .frame(width: 66, height: 20)
                    .rotationEffect(.degrees(angle))
                    .offset(
                        x: CGFloat(cos(radians)) * 24 * progress,
                        y: CGFloat(sin(radians)) * 24 * progress
                    )
                    .scaleEffect(0.72 + 0.34 * progress)
                    .opacity(max(0, 1 - progress) * 0.96)
                }
                Circle()
                    .fill(Color(hex: 0xFFF2A8))
                    .frame(width: 8, height: 8)
                    .scaleEffect(0.4 + progress * 0.9)
                    .opacity(max(0, 1 - progress))
            }
        }
    }
}

struct NearbyPageView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab
    @StateObject private var loc = NearbyLocator()

    @State private var people: [NearbyPerson] = []
    @State private var virtualCount = 0
    @State private var loading = false
    @State private var tip = ""

    @State private var filter = "all"
    @State private var showMenu = false

    @State private var maxKm: Double = 5

    @State private var wider = 0

    @State private var helloFor: NearbyPerson?
    @State private var helloText = "你好呀，我是在附近的人里看到你的"
    @State private var helloBubbleToken = 0
    @State private var nearbyEffect: NearbyInteractionEffect = .rose
    @State private var nearbyEffectToken = 0
    @State private var cardUser: User?

    @State private var mode = 0
    @State private var selected: NearbyPerson?
    @State private var sweep: Double = 0
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
        span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
    )
    @State private var heartbeat: Task<Void, Never>?
    @State private var exposureOff = false

    private let radarTick = Timer.publish(every: 0.02, on: .main, in: .common).autoconnect()

    private let radarD: CGFloat = 142

    private let pageBg = Color.dyn(0x111111, 0x141419)
    private let rowBg = Color(hex: 0x191919)
    private let nameInk = Color.white
    private let subInk = Color(hex: 0x929292)

    private var stressMode: Bool { NearbyStressFixture.isActive }
    private var usesLandscapeRailBack: Bool {
        deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    private var featuredPeople: [NearbyPerson] {
        let limit = min(8, displayedPeopleCount)
        if stressMode {
            return (0..<limit).compactMap {
                stressPerson(rank: $0)
            }
        }
        return Array(people.prefix(limit))
    }

    private var featuredCardHeight: CGFloat {
        min(470, max(360, L.width * 1.20)) + 72
    }

    private var displayedPeopleCount: Int {
        stressMode ? virtualCount : people.count
    }

    private func stressPerson(rank: Int) -> NearbyPerson? {
        NearbyStressFixture.person(rank: rank, gender: filter, maxKm: maxKm)
    }

    private var filterTitle: String {
        switch filter {
        case "female": return "只看女生"
        case "male": return "只看男生"
        default: return "全部"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            nearbyHeader

            ScrollView {
                VStack(spacing: 16) {
                    nearbySessionCard
                    nearbyFilterStrip

                    if mode == 0 {
                        nearbyMap
                            .transition(.opacity.combined(with: .scale(scale: 0.985)))
                    }

                    nearbyPeopleSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .background(C.pageBg.ignoresSafeArea())
        .overlay {
            NearbyInteractionEffectOverlay(
                effect: nearbyEffect,
                token: nearbyEffectToken
            )
        }
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .swipeBack { closePage() }
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: usesLandscapeRailBack,
            action: { closePage() }
        )
        .navigationDestination(isPresented: Binding(
            get: { cardUser != nil },
            set: { if !$0 { cardUser = nil } }
        )) {
            if let u = cardUser {
                ContactCardView(user: u, onOpenChat: { _ in cardUser = nil },
                                onOpenMoments: { _ in cardUser = nil })
            }
        }
        .sheet(item: $selected) { person in
            NearbyPersonDetailSheet(person: person) {
                selected = nil
                helloFor = person
            } onProfile: {
                selected = nil
                openCard(person)
            }
            .presentationDetents([.height(500), .large])
            .presentationDragIndicator(.visible)
        }
        .confirmationDialog("", isPresented: $showMenu, titleVisibility: .hidden) {
            Button(Tr("全部")) { setFilter("all") }
            Button(Tr("只看女生")) { setFilter("female") }
            Button(Tr("只看男生")) { setFilter("male") }
            Button(Tr("刷新")) { Task { await reload(force: true) } }
            Button(Tr("清除位置信息并退出"), role: .destructive) { clearLocation() }
            Button(Tr("取消"), role: .cancel) { }
        }
        .alert(Tr("打招呼"), isPresented: Binding(
            get: { helloFor != nil },
            set: { if !$0 { helloFor = nil } }
        )) {
            TextField(Tr("说点什么…"), text: $helloText)
            Button(Tr("发送")) { sendHello() }
            Button(Tr("取消"), role: .cancel) { helloFor = nil }
        } message: {
            Text(Lang.isJapanese
                 ? "\(helloFor?.name ?? "") にメッセージを送信"
                 : (Lang.isEnglish ? "Send a message to \(helloFor?.name ?? "")"
                                   : "给 \(helloFor?.name ?? "") 发一条消息"))
        }
        .task { await enterNearby() }
        .onChange(of: loc.lat) { _ in
            updateMapRegion()
            Task { await reload(force: true) }
        }
        .onChange(of: scenePhase) { phase in
            guard !stressMode else { return }
            switch phase {
            case .active:
                loc.startLive()
                startHeartbeat()
                Task { await reload(force: true) }
            case .background, .inactive:
                loc.stop()
                heartbeat?.cancel()
                heartbeat = nil
                hideExposure()
            @unknown default:
                break
            }
        }
        .onDisappear {
            guard !stressMode else { return }
            loc.stop()
            heartbeat?.cancel()
            heartbeat = nil
            hideExposure()
        }
    }

    private func playNearbyEffect(_ effect: NearbyInteractionEffect) {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        nearbyEffect = effect
        nearbyEffectToken &+= 1
    }

    private var legacyBody: some View {
        VStack(spacing: 0) {

            ZStack {

                Text(Tr(UIConfig.text("nearbyTitle", "遇见附近")))
                    .font(pf(17, .semibold))
                    .foregroundColor(nameInk)
                HStack(spacing: 0) {
                    if !usesLandscapeRailBack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundColor(nameInk)
                                .frame(width: 44, height: L.navH)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)

                    Button { withAnimation(.easeOut(duration: 0.2)) { mode = (mode == 0 ? 1 : 0) } } label: {
                        Image(systemName: mode == 0 ? "list.bullet" : "dot.radiowaves.left.and.right")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundColor(nameInk)
                            .frame(width: 44, height: L.navH)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button { showMenu = true } label: {
                        WeChatDots(color: nameInk)
                            .frame(width: 44, height: L.navH)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: L.navH)
            .background(pageBg)

            if mode == 0 {
                radarArea
            } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    if loc.denied {
                        hint("需要定位权限才能看到附近的人\n去「设置 → CHRIS聊天 → 位置」打开", showSetting: true)
                    } else if loading && displayedPeopleCount == 0 {
                        ProgressView().tint(.white).padding(.top, 70)
                    } else if displayedPeopleCount == 0 {
                        VStack(spacing: 12) {
                            hint(tip.isEmpty
                                 ? "\(Int(maxKm)) 公里内还没有其他人\n（对方也要打开「附近的人」，并且就在你附近）"
                                 : tip, showSetting: false)
                            if tip.isEmpty && maxKm < 20 {
                                if wider > 0 {
                                    Button("扩大到 20 公里（有 \(wider) 人）") {
                                        maxKm = 20
                                        Task { await reload(force: true) }
                                    }
                                    .font(pf(15))
                                    .foregroundColor(C.green)
                                } else {
                                    Text(Tr("20 公里内也没有人"))
                                        .font(pf(13))
                                        .foregroundColor(subInk.opacity(0.7))
                                }
                            }
                        }
                    } else {
                        if stressMode {
                            ForEach(0..<virtualCount, id: \.self) { rank in
                                if let person = stressPerson(rank: rank) {
                                    personRow(person)
                                }
                            }
                        } else {
                            ForEach(people) { person in
                                personRow(person)
                            }
                        }
                    }
                }
                .padding(.bottom, 20)
            }
            .background(pageBg)
            }
        }
        .background(pageBg.ignoresSafeArea(edges: .bottom))
        .background(pageBg.ignoresSafeArea(edges: .top))
        .overlay {
            NearbyInteractionEffectOverlay(
                effect: nearbyEffect,
                token: nearbyEffectToken
            )
        }
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()

        .swipeBack { dismiss() }
        .navigationDestination(isPresented: Binding(
            get: { cardUser != nil },
            set: { if !$0 { cardUser = nil } }
        )) {
            if let u = cardUser {
                ContactCardView(user: u, onOpenChat: { _ in cardUser = nil }, onOpenMoments: { _ in cardUser = nil })
            }
        }
        .confirmationDialog("", isPresented: $showMenu, titleVisibility: .hidden) {
            Button(Tr("全部")) { setFilter("all") }
            Button(Tr("只看女生")) { setFilter("female") }
            Button(Tr("只看男生")) { setFilter("male") }
            Button(Tr("刷新")) { Task { await reload(force: true) } }
            Button(Tr("清除位置信息并退出"), role: .destructive) { clearLocation() }
            Button(Tr("取消"), role: .cancel) { }
        }
        .alert(Tr("打招呼"), isPresented: Binding(
            get: { helloFor != nil },
            set: { if !$0 { helloFor = nil } }
        )) {
            TextField(Tr("说点什么…"), text: $helloText)
            Button(Tr("发送")) { sendHello() }
            Button(Tr("取消"), role: .cancel) { helloFor = nil }
        } message: {
            Text(Lang.isJapanese
                 ? "\(helloFor?.name ?? "") にメッセージを送信"
                 : (Lang.isEnglish ? "Send a message to \(helloFor?.name ?? "")"
                                   : "给 \(helloFor?.name ?? "") 发一条消息"))
        }
        .task {
            loc.start()
            await reload(force: true)
        }
        .onChange(of: loc.lat) { _ in Task { await reload(force: true) } }
        .onReceive(radarTick) { _ in
            guard mode == 0 else { return }
            sweep = (sweep + 0.96).truncatingRemainder(dividingBy: 360)
        }
    }

    private var radarArea: some View {
        VStack(spacing: 0) {
            if loc.denied {
                hint("需要定位权限才能看到附近的人\n去「设置 → CHRIS聊天 → 位置」打开", showSetting: true)
                Spacer(minLength: 0)
            } else {
                ZStack {

                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0x0F1D16), Color(hex: 0x07110C)],
                                             center: UnitPoint(x: 0.5, y: 0.42),
                                             startRadius: 6, endRadius: radarD * 1.02))
                        .frame(width: radarD * 2 + 18, height: radarD * 2 + 18)
                        .overlay(Circle().stroke(Color(hex: 0x2E6B52).opacity(0.55), lineWidth: 1))
                        .shadow(color: .black.opacity(0.35), radius: 16, y: 7)
                        .shadow(color: C.green.opacity(0.10), radius: 22)

                    Rectangle().fill(Color(hex: 0x2E6B52).opacity(0.30))
                        .frame(width: radarD * 2, height: 1)
                    Rectangle().fill(Color(hex: 0x2E6B52).opacity(0.30))
                        .frame(width: 1, height: radarD * 2)
                    ForEach(0..<12, id: \.self) { i in
                        Rectangle()
                            .fill(Color(hex: 0x2E6B52).opacity(0.45))
                            .frame(width: 1, height: i % 3 == 0 ? 9 : 5)
                            .offset(y: -radarD + 5)
                            .rotationEffect(.degrees(Double(i) * 30))
                    }

                    ForEach(1..<4, id: \.self) { i in
                        Circle()
                            .stroke(C.green.opacity(0.30 - Double(i) * 0.07), lineWidth: 1)
                            .frame(width: radarD * 2 * CGFloat(i) / 3,
                                   height: radarD * 2 * CGFloat(i) / 3)
                    }

                    ZStack {
                        RadarWedge(span: 92)
                            .fill(LinearGradient(colors: [C.green.opacity(0.16), .clear],
                                                 startPoint: .leading, endPoint: .trailing))
                        RadarWedge(span: 52)
                            .fill(LinearGradient(colors: [C.green.opacity(0.42), .clear],
                                                 startPoint: .leading, endPoint: .trailing))

                        Rectangle()
                            .fill(LinearGradient(colors: [C.green.opacity(0.95), C.green.opacity(0.25)],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: radarD, height: 1.8)
                            .offset(x: radarD / 2)
                            .shadow(color: C.green.opacity(0.85), radius: 7)
                            .frame(width: radarD * 2, height: radarD * 2)
                    }
                    .frame(width: radarD * 2, height: radarD * 2)
                    .rotationEffect(.degrees(sweep))
                    .clipShape(Circle())
                    .frame(width: radarD * 2, height: radarD * 2)

                    Circle()
                        .stroke(C.green.opacity(0.35), lineWidth: 1.4)
                        .frame(width: 54, height: 54)
                        .scaleEffect(0.9 + 0.5 * CGFloat((sin(sweep * .pi / 90) + 1) / 2))
                        .opacity(0.9 - 0.6 * CGFloat((sin(sweep * .pi / 90) + 1) / 2))
                    Circle()
                        .fill(C.green.opacity(0.18))
                        .frame(width: 44, height: 44)
                        .scaleEffect(1 + 0.22 * CGFloat(sin(sweep * .pi / 180)))
                    Circle().fill(C.green).frame(width: 10, height: 10)
                        .shadow(color: C.green.opacity(0.9), radius: 8)

                    ForEach(Array(people.prefix(14))) { p in blip(p) }
                }
                .frame(height: radarD * 2 + 40)
                .padding(.top, 6)
                if displayedPeopleCount == 0 {
                    Text(loading ? Tr("正在扫描附近的人…")
                                 : (tip.isEmpty
                                    ? Tr("\(Int(maxKm)) 公里内还没有其他人\n（对方也要打开「附近的人」，并且就在你附近）")
                                    : tip))
                        .font(pf(13.5)).foregroundColor(subInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                        .padding(.top, 8)
                } else {
                    Text(Tr("已扫到 ") + String(displayedPeopleCount) + Tr(" 个人 · 点亮着的点看资料"))
                        .font(pf(13)).foregroundColor(subInk)
                        .padding(.top, 8)
                }
                Spacer(minLength: 0)
            }
            bottomCard
        }
    }

    private func blip(_ p: NearbyPerson) -> some View {
        let s = spot(p)
        let lit = isLit(s.ang)
        let picked = selected?.id == p.id
        let d = radarD * s.r
        let size: CGFloat = picked ? 46 : 38
        return Button {
            playNearbyEffect(.lightning)
            withAnimation(.easeOut(duration: 0.18)) { selected = p }
        } label: {
            ZStack {
                Circle().fill(lit || picked ? C.green.opacity(0.9) : Color(hex: 0x2A2A2A))
                    .frame(width: size, height: size)
                Avatar(path: p.avatar ?? "", size: size - 8, radius: (size - 8) / 2)
            }
            .overlay(Circle().stroke(picked ? C.green : Color.white.opacity(lit ? 0.5 : 0.14),
                                     lineWidth: picked ? 2 : 1))
            .shadow(color: lit ? C.green.opacity(0.45) : .clear, radius: 8)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .offset(x: sin(s.ang * .pi / 180) * d, y: -cos(s.ang * .pi / 180) * d)
        .opacity(lit || picked ? 1 : 0.5)
        .animation(.easeOut(duration: 0.25), value: lit)
    }

    private func spot(_ p: NearbyPerson) -> (ang: Double, r: Double) {
        var h = 5381
        for b in p.id.utf8 { h = (h &* 33) &+ Int(b) }
        let ang = Double(abs(h) % 360)
        let km = max(0.05, p.km ?? 1)
        let near = max(0.25, min(1.0, 1 - (km / max(1, maxKm))))
        return (ang, 0.30 + 0.66 * near)
    }

    private func isLit(_ ang: Double) -> Bool {
        let d = abs(((ang - sweep + 540).truncatingRemainder(dividingBy: 360)) - 180)
        return d < 26
    }

    private var bottomCard: some View {
        VStack(spacing: 8) {
            if let p = selected {
                HStack(spacing: 12) {
                    Avatar(path: p.avatar ?? "", size: 44, radius: 22)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(p.name).nicknameStyle(.identity).foregroundColor(nameInk).lineLimit(1)
                        Text(
                            signature(p).isEmpty
                                ? p.approximateRegionText
                                : p.approximateRegionText + " · " + signature(p)
                        )
                            .font(pf(12.5)).foregroundColor(subInk).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Button { openCard(p) } label: {
                        Image(systemName: "person.text.rectangle")
                            .font(.system(size: 16)).foregroundColor(subInk)
                            .frame(width: 36, height: 32).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button {
                        playNearbyEffect(.rose)
                        helloFor = p
                    } label: {
                        Text(Tr("打招呼")).font(pf(13.5, .medium)).foregroundColor(.white)
                            .padding(.horizontal, 12).frame(height: 32)
                            .background(Capsule().fill(C.green))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 14)).foregroundColor(C.green)
                    Text(loading ? Tr("正在扫描…") : Tr("点上面亮着的头看看是谁"))
                        .font(pf(13.5)).foregroundColor(subInk)
                    Spacer(minLength: 0)
                    Button { Task { await reload(force: true) } } label: {
                        Text(Tr("重新扫描")).font(pf(13, .medium)).foregroundColor(C.green)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .background(rowBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 14)
        .padding(.bottom, 18)
    }

    private func personRow(_ p: NearbyPerson) -> some View {
        Button {
            playNearbyEffect(.rose)
            helloFor = p
        } label: {
            HStack(alignment: .top, spacing: 13) {
                Avatar(path: p.avatar ?? "", size: 46, radius: 5)
                    .padding(.leading, 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(p.name)
                        .nicknameStyle(.identity)
                        .foregroundColor(nameInk)
                        .lineLimit(1)
                    Text(p.approximateRegionText)
                        .font(pf(14))
                        .foregroundColor(subInk)
                        .lineLimit(1)
                }
                .padding(.top, 1)

                Spacer(minLength: 8)

                if !signature(p).isEmpty {
                    Text(signature(p))
                        .font(pf(13.5))
                        .foregroundColor(subInk)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(2)
                        .frame(maxWidth: 150, alignment: .trailing)
                        .padding(.top, 3)
                }
            }
            .padding(.trailing, 16)
            .frame(height: 65, alignment: .top)
            .background(rowBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { openCard(p) } label: {
                Label(Tr("查看资料"), systemImage: "person.text.rectangle")
            }
        }
    }

    private func signature(_ p: NearbyPerson) -> String {
        if let m = p.moodText, !m.isEmpty { return m }
        if let b = p.bio, !b.isEmpty { return b }
        if p.friend == true { return "已经是好友" }
        return ""
    }

    private func hint(_ text: String, showSetting: Bool) -> some View {
        VStack(spacing: 10) {
            Text(text)
                .font(pf(14))
                .foregroundColor(subInk)
                .multilineTextAlignment(.center)
            if showSetting {
                Button(Tr("去设置里打开")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(pf(15))
                .foregroundColor(C.green)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    private func setFilter(_ f: String) {
        filter = f
        Task { await reload(force: true) }
    }

    private func reload(force: Bool) async {
        if loading && !force { return }
        loading = true
        defer { loading = false }
        if stressMode {
            _ = NearbyStressFixture.all
            virtualCount = NearbyStressFixture.visibleCount(
                gender: filter,
                maxKm: maxKm
            )
            people = NearbyStressFixture.people(gender: filter, maxKm: maxKm)
            wider = 0
            tip = ""
            region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 31.2304, longitude: 121.4737),
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
            )
            return
        }
        virtualCount = 0
        guard !loc.denied else {
            tip = "打开定位后才能找到附近的人"
            return
        }
        guard let la = loc.lat, let ln = loc.lng else {
            tip = loc.failureText.isEmpty ? "正在确认你的位置…" : loc.failureText
            return
        }
        do {
            try? await API.shared.nearbyReport(lat: la, lng: ln,
                                               accuracy: loc.accuracy ?? 0, visible: true)
            exposureOff = false
            let r = try await API.shared.nearby(lat: la, lng: ln, gender: filter, maxKm: maxKm)
            people = r.people
            wider = r.wider
            tip = ""
            updateMapRegion()
        } catch {
            tip = people.isEmpty ? "网络有点忙，稍后再试" : ""
        }
    }

    private func clearLocation() {
        if stressMode {
            dismiss()
            return
        }
        exposureOff = true
        loc.stop()
        heartbeat?.cancel()
        heartbeat = nil
        Task {
            try? await API.shared.nearbyClear()
            people = []
            app.show(Tr("已清除位置信息"))
            dismiss()
        }
    }

    private func sendHello() {
        guard let p = helloFor else { return }
        let text = helloText.trimmingCharacters(in: .whitespacesAndNewlines)
        let say = text.isEmpty ? "你好呀，我是在附近的人里看到你的" : text
        playNearbyEffect(.rose)
        helloBubbleToken &+= 1
        helloFor = nil
        if stressMode {
            app.show(Tr("已打招呼（压力夹）"))
            return
        }
        Task {
            do {
                _ = try await API.shared.nearbyHello(userId: p.id, text: say)
                app.show(Tr("已打招呼"))
                await app.loadChats()
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("发送失败"))
            }
        }
    }

    private var nearbyHeader: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(Tr(UIConfig.text("nearbyTitle", "附近的人")))
                    .font(pf(17, .semibold))
                    .foregroundColor(C.label)
                Text(Tr("真实距离 · 认识此刻在附近的人"))
                    .font(pf(10.5))
                    .foregroundColor(C.subLabel)
            }

            HStack(spacing: 0) {
                if !usesLandscapeRailBack {
                    Button { closePage() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(C.label)
                            .frame(width: 44, height: L.navH)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                Button {
                    withAnimation(.easeOut(duration: 0.16)) { mode = mode == 0 ? 1 : 0 }
                } label: {
                    Image(systemName: mode == 0 ? "list.bullet" : "map")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(C.label)
                        .frame(width: 42, height: L.navH)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button { showMenu = true } label: {
                    WeChatDots(color: C.label)
                        .frame(width: 44, height: L.navH)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: L.navH)
        .background(C.pageBg)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(C.hairline.opacity(0.55))
                .frame(height: 0.5)
        }
    }

    private var nearbySessionCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((!stressMode && loc.denied) ? Color.orange.opacity(0.14) : C.green.opacity(0.14))
                    .frame(width: 38, height: 38)
                Image(systemName: (!stressMode && loc.denied) ? "location.slash.fill" : "location.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor((!stressMode && loc.denied) ? .orange : C.green)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Circle()
                        .fill((!stressMode && loc.denied) ? Color.orange : C.green)
                        .frame(width: 6, height: 6)
                    Text(stressMode
                         ? Tr("压力夹 · \(NearbyStressFixture.count) 人")
                         : (loc.denied ? Tr("定位未开启") : Tr("正在附近展示")))
                        .font(pf(14.5, .semibold))
                        .foregroundColor(C.label)
                }
                Text(stressMode
                     ? Tr("本地注入 · 不写入服务器")
                     : (loc.denied
                        ? Tr("打开定位后才能看到同城附近的人")
                        : Tr("只展示模糊省市，离开页面立即停止曝光")))
                    .font(pf(11.5))
                    .foregroundColor(C.subLabel)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)

            if !stressMode && loc.denied {
                Button(Tr("去设置")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(pf(12.5, .medium))
                .foregroundColor(C.green)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(C.green.opacity(0.11)))
            } else {
                Menu {
                    ForEach([1.0, 3.0, 5.0, 10.0, 20.0], id: \.self) { km in
                        Button {
                            maxKm = km
                            Task { await reload(force: true) }
                        } label: {
                            if maxKm == km {
                                Label(Tr("\(Int(km)) 公里内"), systemImage: "checkmark")
                            } else {
                                Text(Tr("\(Int(km)) 公里内"))
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(Tr("\(Int(maxKm)) km"))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8, weight: .semibold))
                    }
                    .font(pf(12.5, .medium))
                    .foregroundColor(C.label)
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(Capsule().fill(C.searchBg))
                }
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(C.cardBg)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
        }
    }

    private var nearbyFilterStrip: some View {
        HStack(spacing: 8) {
            filterChip("all", title: Tr("全部"), symbol: "person.2.fill")
            filterChip("female", title: Tr("女生"), symbol: "person.fill")
            filterChip("male", title: Tr("男生"), symbol: "person.fill")
            Spacer(minLength: 0)
            Button { Task { await reload(force: true) } } label: {
                HStack(spacing: 5) {
                    if loading {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(C.subLabel)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    Text(Tr("刷新"))
                        .font(pf(12.5, .medium))
                }
                .foregroundColor(C.subLabel)
                .frame(height: 32)
            }
            .buttonStyle(.plain)
            .disabled(loading)
        }
    }

    private func filterChip(_ value: String, title: String, symbol: String) -> some View {
        Button { setFilter(value) } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 10.5, weight: .semibold))
                Text(title)
                    .font(pf(12.5, .medium))
            }
            .foregroundColor(filter == value ? .white : C.subLabel)
            .padding(.horizontal, 11)
            .frame(height: 32)
            .background {
                Capsule(style: .continuous)
                    .fill(filter == value ? C.green : C.searchBg)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var nearbyMap: some View {
        if !stressMode && loc.denied {
            nearbyStatusCard(
                icon: "location.slash.fill",
                title: Tr("先打开定位"),
                detail: Tr("地图需要定位权限才能显示真实方位")
            )
        } else if !stressMode && loc.lat == nil {
            nearbyStatusCard(
                icon: "location.magnifyingglass",
                title: Tr("正在确认你的位置"),
                detail: loc.failureText.isEmpty ? Tr("通常只需要几秒") : loc.failureText
            )
        } else {
            let globeSide = min(338, max(286, L.width - 32))
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(hex: 0x4AAE92).opacity(0.26),
                                Color(hex: 0x1B5B62).opacity(0.13),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: globeSide * 0.18,
                            endRadius: globeSide * 0.72
                        )
                    )
                    .frame(width: globeSide + 52,
                           height: globeSide + 52)
                    .allowsHitTesting(false)

                Map(coordinateRegion: $region,
                    showsUserLocation: true)
                .frame(width: globeSide, height: globeSide)
                .clipShape(Circle())

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.14),
                                Color.clear,
                                Color.black.opacity(0.08),
                                Color.black.opacity(0.38)
                            ],
                            center: UnitPoint(x: 0.34, y: 0.24),
                            startRadius: 2,
                            endRadius: globeSide * 0.62
                        )
                    )
                    .frame(width: globeSide, height: globeSide)
                    .allowsHitTesting(false)

                NearbyGlobeGrid()
                    .frame(width: globeSide, height: globeSide)
                    .clipShape(Circle())

                nearbyGlobePeopleLayer(side: globeSide)
                    .frame(width: globeSide, height: globeSide)

                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.58),
                                Color(hex: 0x70D9C0).opacity(0.28),
                                Color.white.opacity(0.08),
                                Color.black.opacity(0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.1
                    )
                    .frame(width: globeSide, height: globeSide)
                    .allowsHitTesting(false)

                VStack {
                    HStack {
                        Label(Tr("悬浮附近"), systemImage: "globe.asia.australia.fill")
                            .font(pf(11.5, .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 11)
                            .frame(height: 28)
                            .background(.black.opacity(0.38), in: Capsule())
                        Spacer()
                        Label(Tr("点人选择"), systemImage: "hand.tap.fill")
                            .font(pf(10.5, .semibold))
                            .foregroundColor(.white.opacity(0.92))
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(.black.opacity(0.34), in: Capsule())
                    }
                    Spacer()
                    HStack {
                        Text(Tr("\(Int(maxKm)) 公里内 · \(displayedPeopleCount) 人"))
                            .font(pf(12, .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 11)
                            .frame(height: 30)
                            .background(.black.opacity(0.42), in: Capsule())
                        Spacer()
                        Button {
                            updateMapRegion()
                        } label: {
                            Image(systemName: "location.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(.black.opacity(0.42), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(width: globeSide, height: globeSide)
                .padding(18)
            }
            .frame(maxWidth: .infinity)
            .frame(height: globeSide + 28)
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.38 : 0.16),
                radius: 28,
                y: 16
            )
        }
    }

    private func nearbyGlobePeopleLayer(side: CGFloat) -> some View {
        let visible = Array(people.prefix(12))
        return ZStack {
            ForEach(visible) { person in
                let point = nearbyGlobePoint(for: person, side: side)
                let radial = min(
                    1,
                    hypot(point.x, point.y) / max(1, side * 0.5)
                )
                let baseScale = max(0.78, 1 - radial * 0.20)
                let picked = selected?.id == person.id
                Button {
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                    playNearbyEffect(.lightning)
                    withAnimation(
                        .spring(
                            response: 0.28,
                            dampingFraction: 0.84
                        )
                    ) {
                        selected = person
                    }
                } label: {
                    nearbyGlobeStandee(person, selected: picked)
                }
                .buttonStyle(.plain)
                .scaleEffect(
                    picked ? max(1.0, baseScale * 1.12) : baseScale
                )
                .opacity(picked ? 1 : 0.88 + 0.12 * (1 - radial))
                .position(
                    x: side * 0.5 + point.x,
                    y: side * 0.5 + point.y - 27 * baseScale
                )
                .zIndex(picked ? 500 : 100 + Double(point.y))
            }
        }
        .frame(width: side, height: side)
        .clipShape(Circle())
    }

    private func nearbyGlobePoint(
        for person: NearbyPerson,
        side: CGFloat
    ) -> CGPoint {
        let coordinate = mapCoordinate(person)
        let center = region.center
        let halfLat = max(0.0002, region.span.latitudeDelta * 0.5)
        let halfLng = max(0.0002, region.span.longitudeDelta * 0.5)
        var x = ((coordinate.longitude - center.longitude) / halfLng)
            * side * 0.29
        var y = ((center.latitude - coordinate.latitude) / halfLat)
            * side * 0.29
        guard x.isFinite, y.isFinite else {
            let seed = person.id.utf8.reduce(0) {
                ($0 &* 31 &+ Int($1)) & 0x7fffffff
            }
            let angle = Double(seed % 360) * .pi / 180
            return CGPoint(
                x: CGFloat(cos(angle)) * side * 0.26,
                y: CGFloat(sin(angle)) * side * 0.24
            )
        }
        let limit = side * 0.29
        let length = hypot(x, y)
        if length > limit {
            let scale = limit / max(0.001, length)
            x *= scale
            y *= scale
        }
        return CGPoint(x: x, y: y)
    }

    private func nearbyGlobeStandee(
        _ person: NearbyPerson,
        selected: Bool
    ) -> some View {
        VStack(spacing: 2) {
            Text(person.name)
                .font(pf(9.5, .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 6)
                .frame(maxWidth: 70)
                .frame(height: 18)
                .background(
                    selected ? C.green.opacity(0.88) : Color.black.opacity(0.44),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(
                            Color.white.opacity(selected ? 0.38 : 0.20),
                            lineWidth: 0.5
                        )
                }

            ZStack {
                Ellipse()
                    .fill(Color.black.opacity(0.26))
                    .frame(width: 27, height: 7)
                    .offset(y: 20)

                Avatar(
                    path: person.avatar ?? "",
                    size: selected ? 42 : 36,
                    radius: selected ? 21 : 18,
                    circle: true
                )
                .overlay {
                    Circle().stroke(
                        selected ? C.green : Color.white.opacity(0.92),
                        lineWidth: selected ? 2 : 1.5
                    )
                }
                .overlay(alignment: .bottomTrailing) {
                    if person.online == true {
                        Circle()
                            .fill(C.green)
                            .frame(width: 9, height: 9)
                            .overlay {
                                Circle().stroke(.white, lineWidth: 1.4)
                            }
                    }
                }
                .shadow(
                    color: Color.black.opacity(0.28),
                    radius: 5,
                    y: 2
                )
            }
            .frame(width: 44, height: 44)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            person.name + "，" + person.approximateRegionText
        )
        .accessibilityAddTraits(.isButton)
    }

    private func nearbyStatusCard(icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .foregroundColor(C.subLabel)
            Text(title)
                .font(pf(15, .semibold))
                .foregroundColor(C.label)
            Text(detail)
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 190)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(C.cardBg)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(C.hairline.opacity(0.75), lineWidth: 0.6)
        }
    }

    private var nearbyPeopleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(Tr("为你推荐"))
                    .font(pf(22, .bold))
                    .foregroundColor(C.label)
                Text(displayedPeopleCount == 0
                     ? Tr("正在寻找")
                     : "\(displayedPeopleCount) " + Tr("人"))
                    .font(pf(12.5, .medium))
                    .foregroundColor(C.subLabel)
                Spacer()
                Text(filterTitle)
                    .font(pf(12))
                    .foregroundColor(C.subLabel)
            }

            if displayedPeopleCount > 0 {
                blindBoxCard
            }

            if !stressMode && loc.denied {
                nearbyEmptyCard(
                    icon: "location.slash",
                    title: Tr("附近的人需要定位"),
                    detail: Tr("打开定位后，才能按同城范围找到附近的人，展示时只显示模糊省市")
                )
            } else if loading && displayedPeopleCount == 0 {
                VStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { _ in
                        HStack(spacing: 12) {
                            Circle().fill(C.searchBg).frame(width: 50, height: 50)
                            VStack(alignment: .leading, spacing: 8) {
                                Capsule().fill(C.searchBg).frame(width: 106, height: 12)
                                Capsule().fill(C.searchBg).frame(width: 176, height: 10)
                            }
                            Spacer()
                        }
                        .padding(14)
                    }
                }
                .background(C.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else if displayedPeopleCount == 0 {
                nearbyEmptyCard(
                    icon: "person.2.slash",
                    title: Tr("附近暂时没有人"),
                    detail: tip.isEmpty
                        ? Tr("附近的人也必须打开这个页面才会出现")
                        : tip
                )
            } else {
                if !featuredPeople.isEmpty {
                    TabView {
                        ForEach(featuredPeople) { person in
                            nearbyFeatureCard(person)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: featuredCardHeight)
                    .padding(.vertical, 8)

                    HStack(spacing: 6) {
                        Image(systemName: "hand.draw.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(Tr("左右轻扫，认识下一位"))
                            .font(pf(11.5, .medium))
                    }
                    .foregroundStyle(C.subLabel)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 4)
                }
                if displayedPeopleCount > featuredPeople.count {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)
                        ],
                        spacing: 10
                    ) {
                        if stressMode {
                            ForEach(featuredPeople.count..<virtualCount,
                                    id: \.self) { rank in
                                if let person = stressPerson(rank: rank) {
                                    nearbyMatchCard(person)
                                }
                            }
                        } else {
                            ForEach(
                                Array(people.dropFirst(featuredPeople.count)),
                                id: \.id
                            ) {
                                person in
                                nearbyMatchCard(person)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }

            if displayedPeopleCount > 0 {
                Text(Tr("为保护隐私，只显示模糊省市和大致方位"))
                    .font(pf(11))
                    .foregroundColor(C.subLabel.opacity(0.78))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
            }
        }
        .overlay {
            NearbyHelloBubbleBurst(trigger: helloBubbleToken)
                .allowsHitTesting(false)
        }
    }

    private func nearbyFeatureCard(_ person: NearbyPerson) -> some View {
        let cardHeight = min(470, max(360, L.width * 1.20))
        return VStack(spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                RemoteImage(
                    path: person.avatar ?? "",
                icon: "person.fill",
                mode: .fill,
                maxSide: 900
                )
                .frame(maxWidth: .infinity)
                .frame(height: cardHeight)
                .clipped()

                LinearGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(0.08),
                        Color.black.opacity(0.74)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) {
                        if person.online == true {
                            Label(Tr("此刻在线"),
                                  systemImage: "circle.fill")
                                .font(pf(10.5, .semibold))
                                .foregroundColor(Color(hex: 0x8BF0CD))
                        }
                        let gender = nearbyGenderLabel(person)
                        if !gender.isEmpty {
                            Text(gender)
                                .font(pf(10.5, .semibold))
                                .foregroundColor(.white.opacity(0.86))
                                .padding(.horizontal, 8)
                                .frame(height: 23)
                                .background(.white.opacity(0.12), in: Capsule())
                        }
                    }

                    Text(person.name)
                        .font(pf(27, .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text(person.approximateRegionText)
                        if let moments = person.moments, moments > 0 {
                            Text("·")
                            Text("\(moments) " + Tr("条动态"))
                        }
                    }
                    .font(pf(12.5, .medium))
                    .foregroundColor(.white.opacity(0.76))
                    .lineLimit(1)

                    if !signature(person).isEmpty {
                        Text(signature(person))
                            .font(pf(13.5))
                            .foregroundColor(.white.opacity(0.88))
                            .lineLimit(2)
                            .lineSpacing(2)
                    }
                }
                .padding(20)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.34),
                                .white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
            .shadow(color: .black.opacity(0.22),
                    radius: 22, y: 12)
            .contentShape(RoundedRectangle(cornerRadius: 28,
                                           style: .continuous))
            .onTapGesture {
                playNearbyEffect(.lightning)
                selected = person
            }

            HStack(spacing: 10) {
                Button {
                    openCard(person)
                } label: {
                    Label(Tr("看资料"), systemImage: "person.text.rectangle")
                        .font(pf(14.5, .semibold))
                        .foregroundColor(C.label)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(C.cardBg,
                                    in: RoundedRectangle(cornerRadius: 14,
                                                         style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    playNearbyEffect(.rose)
                    helloFor = person
                } label: {
                    Label(Tr("打个招呼"), systemImage: "hand.wave.fill")
                        .font(pf(14.5, .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0x2A9B78),
                                    Color(hex: 0x17745D)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 14,
                                                 style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func nearbyMatchCard(_ person: NearbyPerson) -> some View {
        Button {
            playNearbyEffect(.lightning)
            selected = person
        } label: {
            ZStack(alignment: .bottomLeading) {
                RemoteImage(
                    path: person.avatar ?? "",
                    icon: "person.fill",
                    mode: .fill,
                    maxSide: 600
                )
                .frame(maxWidth: .infinity)
                .frame(height: 218)
                .clipped()

                LinearGradient(
                    colors: [.clear, .black.opacity(0.68)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(person.name)
                            .font(pf(16, .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        if person.online == true {
                            Circle()
                                .fill(Color(hex: 0x7BE7C0))
                                .frame(width: 6, height: 6)
                        }
                    }
                    Text(person.approximateRegionText)
                    .font(pf(11.5, .medium))
                    .foregroundColor(.white.opacity(0.76))
                    .lineLimit(1)
                }
                .padding(12)
            }
            .frame(height: 218)
            .clipShape(RoundedRectangle(cornerRadius: 20,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20,
                                 style: .continuous)
                    .stroke(.white.opacity(0.14), lineWidth: 0.7)
            }
            .shadow(color: .black.opacity(0.12),
                    radius: 10, y: 5)
            .contentShape(RoundedRectangle(cornerRadius: 20,
                                           style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func nearbyGenderLabel(_ person: NearbyPerson) -> String {
        switch (person.gender ?? "").lowercased() {
        case "female": return Tr("女生")
        case "male": return Tr("男生")
        default: return ""
        }
    }

    private var blindBoxCard: some View {
        Button {
            let picked: NearbyPerson?
            if stressMode {
                picked = stressPerson(rank: Int.random(in: 0..<max(1, virtualCount)))
            } else {
                let pool = people.filter { $0.friend != true }
                picked = (pool.isEmpty ? people : pool).randomElement()
            }
            guard let picked else {
                return
            }
            UISelectionFeedbackGenerator().selectionChanged()
            playNearbyEffect(.rose)
            helloFor = picked
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x6FE3C4),
                                         Color(hex: 0x3A9CF1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 48, height: 48)
                .shadow(color: C.green.opacity(0.20), radius: 9, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(Tr("心动盲盒"))
                        .font(pf(15, .semibold))
                        .foregroundColor(C.label)
                    Text(Tr("随机认识一位真实附近的人"))
                        .font(pf(11.5))
                        .foregroundColor(C.subLabel)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(C.subLabel)
            }
            .padding(12)
            .background(C.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(C.hairline.opacity(0.75), lineWidth: 0.6)
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func nearbyBubble(_ person: NearbyPerson,
                              hero: Bool = false,
                              index: Int = 0) -> some View {
        let diameter = hero ? CGFloat(132) : nearbyBubbleSize(person)
        let drift: CGFloat = hero ? 0 : [0, 10, -6, 5][index % 4]
        return Button {
            playNearbyEffect(.lightning)
            selected = person
        } label: {
            VStack(spacing: hero ? 10 : 7) {
                ZStack(alignment: .bottomTrailing) {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    C.green.opacity(person.online == true ? 0.22 : 0.08),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: diameter * 0.26,
                                endRadius: diameter * 0.72
                            )
                        )
                        .frame(width: diameter + 18, height: diameter + 18)
                        .blur(radius: hero ? 13 : 8)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(hero ? 0.20 : 0.13),
                                    C.green.opacity(person.online == true ? 0.24 : 0.10),
                                    C.cardBg.opacity(0.96)
                                ],
                                center: .topLeading,
                                startRadius: 2,
                                endRadius: diameter * 0.72
                            )
                        )
                        .frame(width: diameter, height: diameter)
                        .overlay {
                            Circle()
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.46),
                                            C.green.opacity(0.20),
                                            Color.white.opacity(0.06)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.9
                                )
                        }
                        .shadow(color: C.green.opacity(person.online == true ? 0.14 : 0.04),
                                radius: hero ? 16 : 10, y: hero ? 7 : 4)

                    Avatar(path: person.avatar ?? "",
                           size: diameter - (hero ? 16 : 12),
                           radius: (diameter - (hero ? 16 : 12)) / 2,
                           circle: true)
                        .padding(hero ? 8 : 6)

                    Circle()
                        .fill(Color.white.opacity(hero ? 0.24 : 0.16))
                        .frame(width: diameter * 0.22, height: diameter * 0.22)
                        .blur(radius: diameter * 0.08)
                        .offset(x: -diameter * 0.18, y: -diameter * 0.20)
                        .allowsHitTesting(false)

                    Circle()
                        .fill(person.online == true ? C.green : C.subLabel.opacity(0.42))
                        .frame(width: hero ? 14 : 11, height: hero ? 14 : 11)
                        .overlay(Circle().stroke(C.cardBg, lineWidth: 2))
                        .padding(hero ? 10 : 7)
                }
                .frame(width: diameter + 18, height: diameter + 18)

                Text(person.name)
                    .nicknameStyle(hero ? .moment : .sender)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: hero ? 230 : 106)

                Text(person.approximateRegionText)
                    .font(pf(hero ? 12 : 10.5, .medium))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)

                if hero, !signature(person).isEmpty {
                    Text(signature(person))
                        .font(pf(12))
                        .foregroundColor(C.subLabel)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 240)
                }
            }
            .frame(maxWidth: .infinity)
            .offset(y: drift)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                playNearbyEffect(.lightning)
                selected = person
            } label: {
                Label(Tr("查看资料"), systemImage: "person.crop.circle")
            }
            Button {
                playNearbyEffect(.rose)
                helloFor = person
            } label: {
                Label(Tr("打招呼"), systemImage: "hand.wave")
            }
        }
    }

    private func nearbyBubbleSize(_ person: NearbyPerson) -> CGFloat {
        let km = max(0, person.km ?? maxKm)
        let normalized = min(1, km / max(0.1, maxKm))
        return CGFloat(104 - normalized * 24)
    }

    private func nearbyEmptyCard(icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .light))
                .foregroundColor(C.subLabel)
            Text(title)
                .font(pf(15, .semibold))
                .foregroundColor(C.label)
            Text(detail)
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(C.cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
        }
    }

    private func nearbySeenText(_ person: NearbyPerson) -> String {
        if person.online == true { return Tr("在线") }
        if let seconds = person.lastSeenSeconds {
            if seconds < 60 { return Tr("刚刚活跃") }
            if seconds < 3600 { return Tr("\(seconds / 60) 分钟前") }
        }
        if let minutes = person.minutes {
            if minutes < 60 { return "\(minutes) " + Tr("分钟前") }
            return "\(minutes / 60) " + Tr("小时前")
        }
        return Tr("最近活跃")
    }

    private func mapCoordinate(_ person: NearbyPerson) -> CLLocationCoordinate2D {
        let center = CLLocationCoordinate2D(
            latitude: loc.lat ?? region.center.latitude,
            longitude: loc.lng ?? region.center.longitude
        )
        let km = max(0.08, person.km ?? 0.8)
        let seed = person.id.utf8.reduce(0) { ($0 &* 31 &+ Int($1)) & 0x7fffffff }
        let angle = ((person.bearing ?? Double(seed % 360)) * .pi) / 180
        let projected = NearbyGeoCore.projected(
            latitude: center.latitude,
            longitude: center.longitude,
            distanceKm: km,
            bearing: angle * 180 / .pi
        )
        return CLLocationCoordinate2D(
            latitude: projected.latitude,
            longitude: projected.longitude
        )
    }

    private func updateMapRegion() {
        guard let lat = loc.lat, let lng = loc.lng else { return }
        let span = min(0.72, max(0.018, maxKm * 0.022))
        withAnimation(.easeInOut(duration: 0.28)) {
            region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: lat, longitude: lng),
                span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
            )
        }
    }

    private func enterNearby() async {
        if stressMode {
            exposureOff = false
            await reload(force: true)
            return
        }
        exposureOff = false
        loc.startLive()
        startHeartbeat()
        updateMapRegion()
        if loc.lat != nil {
            await reload(force: true)
        }
    }

    private func startHeartbeat() {
        guard !stressMode else { return }
        heartbeat?.cancel()
        heartbeat = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 20_000_000_000)
                guard !Task.isCancelled else { return }
                await reload(force: false)
            }
        }
    }

    private func hideExposure() {
        guard !stressMode else { return }
        guard !exposureOff, let lat = loc.lat, let lng = loc.lng else { return }
        exposureOff = true
        let accuracy = loc.accuracy ?? 0
        Task {
            try? await API.shared.nearbyReport(lat: lat, lng: lng,
                                               accuracy: accuracy, visible: false)
        }
    }

    private func closePage() {
        loc.stop()
        heartbeat?.cancel()
        heartbeat = nil
        hideExposure()
        dismiss()
    }

    private func openCard(_ p: NearbyPerson) {
        if stressMode {
            cardUser = NearbyStressFixture.user(p)
            return
        }
        Task {
            if let u = try? await API.shared.user(id: p.id) { cardUser = u }
        }
    }
}

private struct NearbyPersonDetailSheet: View {
    let person: NearbyPerson
    let onHello: () -> Void
    let onProfile: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private var signature: String {
        if let mood = person.moodText, !mood.isEmpty { return mood }
        if let bio = person.bio, !bio.isEmpty { return bio }
        if person.friend == true { return Tr("已经是好友") }
        return Tr("这个人在附近，暂时还没有留下签名")
    }

    private var seenText: String {
        if person.online == true { return Tr("此刻在线") }
        if let seconds = person.lastSeenSeconds {
            if seconds < 60 { return Tr("刚刚还在附近") }
            if seconds < 3600 { return "\(seconds / 60) " + Tr("分钟前活跃") }
        }
        if let minutes = person.minutes {
            if minutes < 60 { return "\(minutes) " + Tr("分钟前活跃") }
            return "\(minutes / 60) " + Tr("小时前活跃")
        }
        return Tr("最近活跃")
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(C.subLabel)
                        .frame(width: 32, height: 32)
                        .background(C.searchBg, in: Circle())
                }
                .buttonStyle(.plain)
                Spacer()
                Text(Tr("附近的人"))
                    .font(pf(14, .semibold))
                    .foregroundColor(C.label)
                Spacer()
                Button { onProfile() } label: {
                    Image(systemName: "person.text.rectangle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(C.subLabel)
                        .frame(width: 32, height: 32)
                        .background(C.searchBg, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: scheme == .dark
                                ? [Color(hex: 0x173229), Color(hex: 0x0F1815)]
                                : [Color(hex: 0xE8F7EF), Color(hex: 0xF7FBF8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .stroke(C.green.opacity(0.14), lineWidth: 1)
                    .frame(width: 190, height: 190)
                    .offset(x: 112, y: -55)
                Circle()
                    .stroke(C.green.opacity(0.08), lineWidth: 1)
                    .frame(width: 260, height: 260)
                    .offset(x: 112, y: -55)

                VStack(spacing: 10) {
                    ZStack(alignment: .bottomTrailing) {
                        Avatar(path: person.avatar ?? "", size: 88, radius: 44, circle: true)
                            .overlay(Circle().stroke(Color.white, lineWidth: 3))
                            .shadow(color: .black.opacity(0.18), radius: 14, y: 7)
                        Circle()
                            .fill(person.online == true ? C.green : C.subLabel.opacity(0.55))
                            .frame(width: 19, height: 19)
                            .overlay(Circle().stroke(Color.white, lineWidth: 3))
                    }

                    Text(person.name)
                        .nicknameStyle(.profile)
                        .foregroundColor(C.label)

                    HStack(spacing: 6) {
                        Circle()
                            .fill(person.online == true ? C.green : C.subLabel.opacity(0.55))
                            .frame(width: 6, height: 6)
                        Text(seenText)
                        Text("·")
                        Text(person.approximateRegionText)
                    }
                    .font(pf(12.5, .medium))
                    .foregroundColor(C.subLabel)
                }
                .padding(.vertical, 24)
            }
            .frame(height: 250)
            .padding(.horizontal, 16)
            .padding(.top, 10)

            VStack(alignment: .leading, spacing: 14) {
                Text(signature)
                    .font(pf(15))
                    .foregroundColor(C.label)
                    .lineLimit(3)

                HStack(spacing: 0) {
                    detailMetric(icon: "location.fill",
                                 value: person.approximateRegionText,
                                 title: Tr("模糊省市"))
                    Divider().frame(height: 30)
                    detailMetric(icon: "clock.fill",
                                 value: seenText,
                                 title: Tr("活跃状态"))
                    Divider().frame(height: 30)
                    detailMetric(icon: "photo.on.rectangle",
                                 value: "\(person.moments ?? 0)",
                                 title: Tr("生活圈"))
                }
                .frame(height: 58)
                .background(C.cardBg, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .stroke(C.hairline.opacity(0.7), lineWidth: 0.6)
                }

                HStack(spacing: 10) {
                    Button {
                        onProfile()
                    } label: {
                        Text(Tr("查看资料"))
                            .font(pf(15, .semibold))
                            .foregroundColor(C.label)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(C.searchBg, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onHello()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "hand.wave.fill")
                            Text(Tr("打招呼"))
                        }
                        .font(pf(15, .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(C.green, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)

            Spacer(minLength: 12)
        }
        .background(C.pageBg.ignoresSafeArea())
    }

    private func detailMetric(icon: String, value: String, title: String) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .semibold))
                Text(value)
                    .font(pf(12.5, .semibold))
                    .lineLimit(1)
            }
            .foregroundColor(C.label)
            Text(title)
                .font(pf(10.5))
                .foregroundColor(C.subLabel)
        }
        .frame(maxWidth: .infinity)
    }
}
