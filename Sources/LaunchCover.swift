import SwiftUI

@MainActor
final class LaunchCoverStore: ObservableObject {
    static let shared = LaunchCoverStore()
    private static let experienceEnabled = false

    @Published private(set) var image: String =
        UserDefaults.standard.string(forKey: "chris.launchCover") ?? ""
    @Published private(set) var visible = false

    private var started = false
    private var hideTask: Task<Void, Never>?

    func start() {
        guard !started else { return }
        started = true
        guard Self.experienceEnabled else {
            visible = false
            return
        }
        if !image.isEmpty {
            showOnce()
        }
        Task { await refresh() }
    }

    func refresh() async {
        guard let info = await API.shared.branding() else { return }
        set(info.launchCover ?? "")
    }

    func set(_ path: String) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        image = normalized
        if normalized.isEmpty {
            UserDefaults.standard.removeObject(forKey: "chris.launchCover")
        } else {
            UserDefaults.standard.set(normalized, forKey: "chris.launchCover")
        }
    }

    private func showOnce() {
        guard !image.isEmpty else { return }
        hideTask?.cancel()
        visible = true
        hideTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_250_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.28)) {
                self?.visible = false
            }
        }
    }
}

struct LaunchCoverOverlay: View {
    let path: String

    var body: some View {
        ZStack {
            Color.black
            RemoteImage(path: path, icon: "photo", mode: .fill, maxSide: 2200)
                .ignoresSafeArea()
            LinearGradient(
                colors: [.clear, .black.opacity(0.12)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct LaunchCoverSettingsView: View {
    @EnvironmentObject private var app: AppState
    @ObservedObject private var store = LaunchCoverStore.shared
    @State private var preview: UIImage?
    @State private var pick = false
    @State private var busy = false

    var body: some View {
        List {
            Section {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(C.pageBg)
                    if let preview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFill()
                    } else if !store.image.isEmpty {
                        RemoteImage(path: store.image, icon: "photo",
                                    mode: .fill, maxSide: 1600)
                    } else {
                        VStack(spacing: 9) {
                            Image(systemName: "rectangle.inset.filled.and.person.filled")
                                .font(.system(size: 30, weight: .light))
                            Text(Tr("还没有启动页封面"))
                                .font(pf(14, .medium))
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(height: 210)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)

                Button {
                    pick = true
                } label: {
                    Label(busy ? Tr("正在上传…") : Tr("从相册选择封面"),
                          systemImage: "photo.on.rectangle")
                }
                .disabled(busy)

                if !store.image.isEmpty || preview != nil {
                    Button(role: .destructive) {
                        Task { await save("") }
                    } label: {
                        Label(Tr("恢复默认启动页"), systemImage: "arrow.counterclockwise")
                    }
                    .disabled(busy)
                }
            } header: {
                Text(Tr("App 启动页"))
            } footer: {
                Text(Tr("只在 App 启动时短暂显示；先读本地缓存，不会阻塞进入首页。"))
            }
        }
        .navigationTitle(Tr("启动页封面"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $pick) {
            PhotoPicker { image in
                pick = false
                preview = image
                Task { await upload(image) }
            }
        }
        .task { await store.refresh() }
    }

    private func upload(_ image: UIImage) async {
        busy = true
        defer { busy = false }
        guard let path = try? await API.shared.uploadCover(image: image) else {
            app.show(Tr("启动页封面上传失败"))
            return
        }
        await save(path)
        preview = nil
    }

    private func save(_ path: String) async {
        busy = true
        defer { busy = false }
        do {
            try await API.shared.setLaunchCover(image: path)
            store.set(path)
            app.show(path.isEmpty ? Tr("已恢复默认启动页")
                                  : Tr("启动页封面已更新"))
        } catch {
            app.show((error as? APIError)?.errorDescription
                     ?? Tr("启动页封面保存失败"))
        }
    }
}
