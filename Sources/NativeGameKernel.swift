import SwiftUI
import SpriteKit
import UIKit
import AVFoundation

/// Base scene for lightweight native games. Gameplay runs in fixed simulation
/// steps while SpriteKit remains responsible for Metal-backed presentation.
class NativeGameScene: SKScene {
    private let fixedStep: TimeInterval = 1.0 / 60.0
    private var lastUpdate: TimeInterval = 0
    private var accumulator: TimeInterval = 0

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill
        backgroundColor = .black
        lastUpdate = 0
        accumulator = 0
        start()
    }

    override func update(_ currentTime: TimeInterval) {
        guard lastUpdate > 0 else {
            lastUpdate = currentTime
            return
        }
        let elapsed = min(0.25, max(0, currentTime - lastUpdate))
        lastUpdate = currentTime
        accumulator += elapsed
        var steps = 0
        while accumulator >= fixedStep && steps < 4 {
            step(fixedStep)
            accumulator -= fixedStep
            steps += 1
        }
        if steps == 4 {
            accumulator = min(accumulator, fixedStep)
        }
    }

    func start() {}
    func step(_ deltaTime: TimeInterval) {}
    func suspend() {}
    func resume() {}
    func handleMemoryWarning() {}
    func shutdown() {
        removeAllActions()
        removeAllChildren()
    }
}

@MainActor
final class NativeGameRegistry {
    typealias SceneFactory = (CGSize) -> NativeGameScene?

    static let shared = NativeGameRegistry()
    private var factories: [String: SceneFactory] = [:]

    private init() {}

    func register(id: String, factory: @escaping SceneFactory) {
        let key = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        factories[key] = factory
    }

    func canOpen(_ game: MiniApp) -> Bool {
        game.isGame
            && game.engine == "native"
            && factories[game.id] != nil
    }

    func makeScene(game: MiniApp, size: CGSize) -> NativeGameScene? {
        guard canOpen(game) else { return nil }
        return factories[game.id]?(size)
    }
}

enum NativeGameRuntimePhase: Equatable {
    case idle
    case loading
    case suspended
    case running
}

@MainActor
final class NativeGameRuntime: ObservableObject {
    private weak var gameView: SKView?
    private(set) var scene: NativeGameScene?
    @Published private(set) var phase = NativeGameRuntimePhase.idle
    private var currentGame: MiniApp?
    var isRunning: Bool { phase == .running }

    func attach(_ view: SKView,
                game: MiniApp,
                size: CGSize) -> NativeGameScene? {
        gameView = view
        currentGame = game
        phase = .loading
        guard let scene = NativeGameRegistry.shared.makeScene(
            game: game,
            size: size
        ) else {
            phase = .idle
            currentGame = nil
            return nil
        }
        self.scene = scene
        view.presentScene(scene)
        phase = .suspended
        return scene
    }

    func resume() {
        guard currentGame != nil, phase == .suspended else { return }
        let audio = AVAudioSession.sharedInstance()
        try? audio.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? audio.setActive(true)
        gameView?.isPaused = false
        scene?.resume()
        phase = .running
    }

    func suspend() {
        guard phase == .running else { return }
        gameView?.isPaused = true
        scene?.suspend()
        phase = .suspended
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }

    func shutdown() {
        suspend()
        scene?.shutdown()
        gameView?.presentScene(nil)
        scene = nil
        gameView = nil
        currentGame = nil
        phase = .idle
    }

    func handleMemoryWarning() {
        scene?.handleMemoryWarning()
    }

    func restart(game: MiniApp) {
        guard let view = gameView else { return }
        let size = view.bounds.size == .zero
            ? UIScreen.main.bounds.size
            : view.bounds.size
        shutdown()
        _ = attach(view, game: game, size: size)
        resume()
    }
}

private struct NativeGameSurface: UIViewRepresentable {
    let game: MiniApp
    @ObservedObject var runtime: NativeGameRuntime

    func makeUIView(context: Context) -> SKView {
        let view = SKView(frame: .zero)
        view.backgroundColor = .black
        view.ignoresSiblingOrder = true
        view.shouldCullNonVisibleNodes = true
        view.isMultipleTouchEnabled = true
        view.preferredFramesPerSecond = min(
            120,
            max(60, UIScreen.main.maximumFramesPerSecond)
        )
        _ = runtime.attach(
            view,
            game: game,
            size: view.bounds.size == .zero
                ? UIScreen.main.bounds.size
                : view.bounds.size
        )
        runtime.resume()
        return view
    }

    func updateUIView(_ view: SKView, context: Context) {}

    static func dismantleUIView(_ view: SKView,
                                coordinator: Void) {
        view.isPaused = true
        view.presentScene(nil)
    }
}

struct NativeGameContainerView: View {
    let game: MiniApp

    @Environment(\.dismiss) private var dismiss
    @StateObject private var runtime = NativeGameRuntime()
    @State private var menuVisible = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            NativeGameSurface(game: game, runtime: runtime)
                .ignoresSafeArea()

            GameWindowCapsule(
                onMenu: { menuVisible = true },
                onClose: {
                    runtime.shutdown()
                    dismiss()
                }
            )
            .padding(.top, 8)
            .padding(.trailing, 10)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            runtime.resume()
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            runtime.shutdown()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didEnterBackgroundNotification
            )
        ) { _ in
            runtime.suspend()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didBecomeActiveNotification
            )
        ) { _ in
            runtime.resume()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didReceiveMemoryWarningNotification
            )
        ) { _ in
            runtime.handleMemoryWarning()
        }
        .confirmationDialog(
            game.name,
            isPresented: $menuVisible,
            titleVisibility: .visible
        ) {
            Button(Tr("重新进入")) {
                runtime.restart(game: game)
                menuVisible = false
            }
            Button(Tr("关闭"), role: .destructive) {
                runtime.shutdown()
                dismiss()
            }
            Button(Tr("取消"), role: .cancel) {}
        }
    }
}
