import Foundation

@MainActor
final class PrivacySettingsStore: ObservableObject {
    enum LoadState: Equatable {
        case idle
        case loading
        case ready
        case failed(String)
    }

    enum SaveKey: Equatable {
        case bool(String)
        case momentsRange
    }

    static let validMomentRanges: Set<String> = ["all", "3d", "6m"]

    @Published private(set) var settings = PrivacySettings()
    @Published private(set) var loadState: LoadState = .idle
    @Published private(set) var savingKey: SaveKey?
    @Published private(set) var saveError: String?

    private var loadGeneration = 0

    var isLoading: Bool {
        loadState == .loading
    }

    var isSaving: Bool {
        savingKey != nil
    }

    var controlsEnabled: Bool {
        loadState == .ready && savingKey == nil
    }

    func loadIfNeeded() async {
        switch loadState {
        case .idle, .failed:
            await load()
        case .loading, .ready:
            return
        }
    }

    func load() async {
        guard savingKey == nil else { return }
        loadGeneration &+= 1
        let generation = loadGeneration
        loadState = .loading
        saveError = nil
        do {
            let confirmed = try await API.shared.privacySettings()
            guard generation == loadGeneration else { return }
            settings = confirmed
            loadState = .ready
        } catch {
            guard generation == loadGeneration else { return }
            loadState = .failed(errorText(error, fallback: "读取失败，请重试"))
        }
    }

    func setBool(_ key: String, value: Bool) async {
        guard controlsEnabled,
              let previous = applyBool(key, value: value) else {
            return
        }
        savingKey = .bool(key)
        saveError = nil
        do {
            let confirmed = try await API.shared.updatePrivacy(
                [key: value]
            )
            settings = confirmed
            savingKey = nil
            loadState = .ready
        } catch {
            settings = previous
            savingKey = nil
            saveError = errorText(error, fallback: "保存失败，已恢复原状态")
        }
    }

    func setMomentsRange(_ value: String) async {
        guard controlsEnabled,
              Self.validMomentRanges.contains(value),
              value != settings.momentsRange else {
            return
        }
        let previous = settings
        settings.momentsRange = value
        savingKey = .momentsRange
        saveError = nil
        do {
            let confirmed = try await API.shared.updatePrivacy(
                ["momentsRange": value]
            )
            settings = confirmed
            savingKey = nil
            loadState = .ready
        } catch {
            settings = previous
            savingKey = nil
            saveError = errorText(error, fallback: "保存失败，已恢复原状态")
        }
    }

    private func applyBool(
        _ key: String,
        value: Bool
    ) -> PrivacySettings? {
        var next = settings
        switch key {
        case "needVerify": next.needVerify = value
        case "strangerMoments": next.strangerMoments = value
        case "addByWx": next.addByWx = value
        case "addByPhone": next.addByPhone = value
        case "addByGroup": next.addByGroup = value
        case "addByQR": next.addByQR = value
        default: return nil
        }
        guard next != settings else { return nil }
        let previous = settings
        settings = next
        return previous
    }

    private func errorText(
        _ error: Error,
        fallback: String
    ) -> String {
        if let localized = error as? LocalizedError,
           let description = localized.errorDescription,
           !description.isEmpty {
            return description
        }
        return fallback
    }
}
