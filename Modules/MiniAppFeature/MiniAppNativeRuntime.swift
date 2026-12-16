import Foundation
import JavaScriptCore
import SwiftUI
import UIKit

struct MiniNativeStyle: Decodable {
    var padding: CGFloat?
    var paddingHorizontal: CGFloat?
    var paddingVertical: CGFloat?
    var paddingTop: CGFloat?
    var paddingBottom: CGFloat?
    var paddingLeading: CGFloat?
    var paddingTrailing: CGFloat?
    var gap: CGFloat?
    var spacing: CGFloat?
    var width: CGFloat?
    var height: CGFloat?
    var minHeight: CGFloat?
    var maxWidth: CGFloat?
    var flex: Int?
    var background: String?
    var color: String?
    var fontSize: CGFloat?
    var fontWeight: String?
    var cornerRadius: CGFloat?
    var borderColor: String?
    var borderWidth: CGFloat?
    var opacity: Double?
    var lineLimit: Int?
    var alignment: String?
    var layout: String?
    var shadow: Bool?
}

struct MiniNativeNode: Decodable {
    var type: String?
    var id: String?
    var name: String?
    var text: String?
    var src: String?
    var placeholder: String?
    var value: String?
    var checked: Bool?
    var onTap: String?
    var onChange: String?
    var style: MiniNativeStyle?
    var children: [MiniNativeNode]?
}

@objc protocol MiniNativeBridgeExport: JSExport {
    func log(_ message: String)
    func render(_ treeJSON: String)
    func setTitle(_ title: String)
    func toast(_ title: String)
    func vibrate()
    func exit()
    func storageGet(_ key: String) -> String
    func storageSet(_ key: String, _ value: String) -> Bool
    func storageRemove(_ key: String)
    func storageClear()
    func storageInfo() -> String
    func request(_ id: String,
                 _ url: String,
                 _ method: String,
                 _ headersJSON: String,
                 _ body: String)
    func loadSubpackage(_ id: String, _ name: String)
    func share(_ id: String, _ title: String, _ path: String)
    func modal(_ id: String,
               _ title: String,
               _ content: String,
               _ showCancel: Bool,
               _ confirmText: String,
               _ cancelText: String)
    func clipboardSet(_ id: String, _ text: String)
    func clipboardGet(_ id: String)
    func phoneCall(_ id: String, _ phone: String)
    func timerStart(_ id: String, _ delayMS: Double, _ repeats: Bool)
    func timerCancel(_ id: String)
}

final class MiniNativeBridge: NSObject, MiniNativeBridgeExport {
    let appID: String
    let package: MiniAppPreparedPackage
    private weak var context: JSContext?
    private var onRender: (String) -> Void
    private var onTitle: (String) -> Void
    private var onExit: () -> Void
    private let jsQueue: DispatchQueue
    private let timerQueue = DispatchQueue(
        label: "xingyan.miniapp.native.timers",
        qos: .userInteractive
    )
    private var timers: [String: DispatchSourceTimer] = [:]
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCache = nil
        return URLSession(
            configuration: configuration,
            delegate: DirectOnlySessionDelegate(),
            delegateQueue: nil
        )
    }()

    init(appID: String,
         package: MiniAppPreparedPackage,
         jsQueue: DispatchQueue,
         onRender: @escaping (String) -> Void,
         onTitle: @escaping (String) -> Void,
         onExit: @escaping () -> Void) {
        self.appID = appID
        self.package = package
        self.jsQueue = jsQueue
        self.onRender = onRender
        self.onTitle = onTitle
        self.onExit = onExit
    }

    func attach(_ context: JSContext) {
        self.context = context
    }

    func shutdown() {
        context = nil
        timerQueue.async {
            self.timers.values.forEach { $0.cancel() }
            self.timers.removeAll()
        }
    }

    func log(_ message: String) {
        #if DEBUG
        print("[MiniNative] \(message)")
        #endif
    }

    func render(_ treeJSON: String) {
        onRender(treeJSON)
    }

    func setTitle(_ title: String) {
        onTitle(title)
    }

    func toast(_ title: String) {
        MiniAppFeature.showToast(title)
    }

    func vibrate() {
        DispatchQueue.main.async {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    func exit() {
        onExit()
    }

    func storageGet(_ key: String) -> String {
        MiniAppStorage.load(appID)[key] ?? ""
    }

    func storageSet(_ key: String, _ value: String) -> Bool {
        MiniAppStorage.set(appID, key: key, json: value)
    }

    func storageRemove(_ key: String) {
        _ = MiniAppStorage.remove(appID, key: key)
    }

    func storageClear() {
        MiniAppStorage.clear(appID)
    }

    func storageInfo() -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: MiniAppStorage.info(appID)
        ) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    func request(_ id: String,
                 _ url: String,
                 _ method: String,
                 _ headersJSON: String,
                 _ body: String) {
        guard let target = allowedAPIURL(url) else {
            resolve(id, ["ok": false, "errMsg": "只允许访问星言 API"])
            return
        }
        let httpMethod = method.uppercased()
        guard ["GET", "POST", "PUT", "PATCH", "DELETE"]
            .contains(httpMethod) else {
            resolve(id, ["ok": false, "errMsg": "不支持的请求方法"])
            return
        }
        var native = URLRequest(url: target)
        native.httpMethod = httpMethod
        native.timeoutInterval = 20
        if let data = headersJSON.data(using: .utf8),
           let headers = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] {
            for (key, value) in headers {
                let lower = key.lowercased()
                if ["authorization", "cookie", "host", "content-length"]
                    .contains(lower) {
                    continue
                }
                native.setValue(
                    String(describing: value),
                    forHTTPHeaderField: key
                )
            }
        }
        if httpMethod != "GET", !body.isEmpty {
            native.httpBody = Data(body.utf8)
            if native.value(forHTTPHeaderField: "Content-Type") == nil {
                native.setValue(
                    "application/json",
                    forHTTPHeaderField: "Content-Type"
                )
            }
        }
        let token = API.shared.token
        if !token.isEmpty {
            native.setValue(
                "Bearer " + token,
                forHTTPHeaderField: "Authorization"
            )
        }
        Task { [weak self] in
            do {
                let (data, response) = try await Self.session.data(
                    for: native
                )
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let value: Any
                if let object = try? JSONSerialization.jsonObject(with: data) {
                    value = object
                } else {
                    value = String(data: data, encoding: .utf8) ?? ""
                }
                self?.resolve(id, [
                    "ok": true,
                    "statusCode": status,
                    "data": value
                ])
            } catch {
                self?.resolve(id, [
                    "ok": false,
                    "errMsg": error.localizedDescription
                ])
            }
        }
    }

    func loadSubpackage(_ id: String, _ name: String) {
        let package = self.package
        Task {
            do {
                let root = try await MiniAppPackageStore.shared
                    .prepareSubpackage(name, package: package)
                self.resolve(id, [
                    "ok": true,
                    "root": root.absoluteString
                ])
            } catch {
                self.resolve(id, [
                    "ok": false,
                    "errMsg": error.localizedDescription
                ])
            }
        }
    }

    func share(_ id: String, _ title: String, _ path: String) {
        let remoteRoot = URL(
            string: package.info.remoteDir.hasSuffix("/")
                ? package.info.remoteDir
                : package.info.remoteDir + "/"
        )
        let baseURL: URL?
        if path.hasPrefix("http://") || path.hasPrefix("https://") {
            baseURL = URL(string: path)
        } else if !path.isEmpty, let remoteRoot {
            baseURL = URL(string: path, relativeTo: remoteRoot)?.absoluteURL
        } else {
            baseURL = remoteRoot
        }
        let finish: (Bool) -> Void = { [weak self] done in
            self?.resolve(id, ["ok": done])
        }
        DispatchQueue.main.async {
            guard let url = baseURL else {
                finish(false)
                return
            }
            let activity = UIActivityViewController(
                activityItems: [title, url],
                applicationActivities: nil
            )
            if let top = Self.topViewController() {
                if let popover = activity.popoverPresentationController {
                    popover.sourceView = top.view
                    popover.sourceRect = CGRect(
                        x: top.view.bounds.midX,
                        y: top.view.bounds.maxY - 1,
                        width: 1,
                        height: 1
                    )
                }
                top.present(activity, animated: true)
                finish(true)
            } else {
                finish(false)
            }
        }
    }

    func modal(_ id: String,
               _ title: String,
               _ content: String,
               _ showCancel: Bool,
               _ confirmText: String,
               _ cancelText: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard let top = Self.topViewController() else {
                self.resolve(id, [
                    "ok": false,
                    "errMsg": "showModal:fail"
                ])
                return
            }
            let alert = UIAlertController(
                title: title,
                message: content,
                preferredStyle: .alert
            )
            if showCancel {
                alert.addAction(UIAlertAction(
                    title: cancelText,
                    style: .cancel
                ) { _ in
                    self.resolve(id, [
                        "ok": true,
                        "confirm": false,
                        "cancel": true
                    ])
                })
            }
            alert.addAction(UIAlertAction(
                title: confirmText,
                style: .default
            ) { _ in
                self.resolve(id, [
                    "ok": true,
                    "confirm": true,
                    "cancel": false
                ])
            })
            top.present(alert, animated: true)
        }
    }

    func clipboardSet(_ id: String, _ text: String) {
        DispatchQueue.main.async { [weak self] in
            UIPasteboard.general.string = text
            self?.resolve(id, ["ok": true])
            MiniAppFeature.showToast(Tr("已复制"))
        }
    }

    func clipboardGet(_ id: String) {
        DispatchQueue.main.async { [weak self] in
            self?.resolve(id, [
                "ok": true,
                "data": UIPasteboard.general.string ?? ""
            ])
        }
    }

    func phoneCall(_ id: String, _ phone: String) {
        let clean = phone.filter { $0.isNumber || $0 == "+" }
        guard !clean.isEmpty,
              let url = URL(string: "tel://" + clean) else {
            resolve(id, ["ok": false, "errMsg": "makePhoneCall:fail"])
            return
        }
        DispatchQueue.main.async { [weak self] in
            UIApplication.shared.open(url, options: [:]) { done in
                self?.resolve(id, ["ok": done])
            }
        }
    }

    func timerStart(_ id: String, _ delayMS: Double, _ repeats: Bool) {
        let milliseconds = max(0, min(86_400_000, delayMS))
        timerQueue.async { [weak self] in
            guard let self else { return }
            self.timers[id]?.cancel()
            let timer = DispatchSource.makeTimerSource(queue: self.timerQueue)
            let interval = DispatchTimeInterval.milliseconds(
                max(1, Int(milliseconds))
            )
            timer.schedule(
                deadline: .now() + interval,
                repeating: repeats ? interval : .never
            )
            timer.setEventHandler { [weak self] in
                guard let self else { return }
                if !repeats {
                    self.timers[id]?.cancel()
                    self.timers.removeValue(forKey: id)
                }
                self.fireTimer(id)
            }
            self.timers[id] = timer
            timer.resume()
        }
    }

    func timerCancel(_ id: String) {
        timerQueue.async { [weak self] in
            self?.timers[id]?.cancel()
            self?.timers.removeValue(forKey: id)
        }
    }

    private func fireTimer(_ id: String) {
        let context = self.context
        let literal = Self.jsString(id)
        jsQueue.async {
            context?.evaluateScript(
                "window.__xingyanTimer && window.__xingyanTimer(\(literal));"
            )
        }
    }

    private static func jsString(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: [value]
        ), let array = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return String(array.dropFirst().dropLast())
    }

    private func resolve(_ id: String, _ payload: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8),
              let idValue = try? JSONSerialization.data(
                withJSONObject: [id]
              ),
              let idArray = String(data: idValue, encoding: .utf8) else {
            return
        }
        let literal = String(idArray.dropFirst().dropLast())
        jsQueue.async { [weak self] in
            self?.context?.evaluateScript(
                "window.__xingyanResolve(\(literal), \(json));"
            )
        }
    }

    private func allowedAPIURL(_ raw: String) -> URL? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !value.hasPrefix("//"),
              let base = URL(string: API.shared.base),
              let target = URL(string: value, relativeTo: base)?.absoluteURL,
              target.user == nil, target.password == nil,
              target.scheme?.lowercased() == base.scheme?.lowercased(),
              target.host?.lowercased() == base.host?.lowercased(),
              effectivePort(target) == effectivePort(base) else {
            return nil
        }
        return target
    }

    private func effectivePort(_ url: URL) -> Int {
        if let port = url.port { return port }
        switch url.scheme?.lowercased() {
        case "https": return 443
        case "http": return 80
        default: return -1
        }
    }

    private static func topViewController() -> UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
        var top = root
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}

final class MiniNativeRuntimeModel: ObservableObject {
    @Published var root: MiniNativeNode?
    @Published var loading = true
    @Published var errorText = ""

    let app: MiniApp
    let package: MiniAppPreparedPackage
    var onTitle: (String) -> Void = { _ in }
    var onExit: () -> Void = {}
    var onReady: () -> Void = {}

    private let jsQueue = DispatchQueue(
        label: "xingyan.miniapp.native",
        qos: .userInteractive
    )
    private var context: JSContext?
    private var bridge: MiniNativeBridge?
    private var generation = UUID()
    private var didReportReady = false

    init(app: MiniApp, package: MiniAppPreparedPackage) {
        self.app = app
        self.package = package
    }

    func start() {
        stop()
        loading = true
        errorText = ""
        root = nil
        didReportReady = false
        let token = UUID()
        generation = token
        let entry = package.entryURL
        let appID = app.id
        let bridge = MiniNativeBridge(
            appID: appID,
            package: package,
            jsQueue: jsQueue,
            onRender: { [weak self] treeJSON in
                Task { @MainActor [weak self] in
                    guard let self, self.generation == token else { return }
                    self.applyTree(treeJSON)
                }
            },
            onTitle: { [weak self] title in
                Task { @MainActor [weak self] in
                    guard let self, self.generation == token else { return }
                    self.onTitle(title)
                }
            },
            onExit: { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, self.generation == token else { return }
                    self.onExit()
                }
            }
        )
        self.bridge = bridge
        jsQueue.async { [weak self] in
            guard let context = JSContext() else {
                Task { @MainActor [weak self] in
                    self?.fail("JavaScript 运行时创建失败", token: token)
                }
                return
            }
            context.setObject(
                bridge,
                forKeyedSubscript: "__xingyanNative" as NSString
            )
            bridge.attach(context)
            context.evaluateScript(Self.bootstrapJS(appID: appID))
            do {
                let source = try String(contentsOf: entry, encoding: .utf8)
                context.evaluateScript(source)
                context.evaluateScript(
                    "window.__xingyanLaunch && window.__xingyanLaunch();"
                )
                if let exception = context.exception {
                    Task { @MainActor [weak self] in
                        self?.fail(
                            exception.toString() ?? "脚本执行失败",
                            token: token
                        )
                    }
                    return
                }
                Task { @MainActor [weak self] in
                    guard let self, self.generation == token else { return }
                    self.context = context
                    self.loading = false
                }
            } catch {
                Task { @MainActor [weak self] in
                    self?.fail(error.localizedDescription, token: token)
                }
            }
        }
    }

    func stop() {
        generation = UUID()
        bridge?.shutdown()
        bridge = nil
        let oldContext = context
        context = nil
        jsQueue.async {
            oldContext?.evaluateScript(
                "try { window.__xingyanDispose && window.__xingyanDispose(); } catch(e){}"
            )
        }
    }

    func dispatch(_ method: String, _ payload: [String: Any]) {
        guard !method.isEmpty, let context else { return }
        let payloadData = (try? JSONSerialization.data(withJSONObject: payload))
            ?? Data("{}".utf8)
        let payloadJSON = String(data: payloadData, encoding: .utf8) ?? "{}"
        jsQueue.async {
            context.evaluateScript(
                "window.__xingyanDispatch(\(Self.jsString(method)), \(payloadJSON));"
            )
        }
    }

    func lifecycle(show: Bool) {
        guard let context else { return }
        let kind = show ? "show" : "hide"
        jsQueue.async {
            context.evaluateScript(
                "window.__xingyanAppLifecycle && window.__xingyanAppLifecycle('\(kind)');"
            )
        }
    }

    private func applyTree(_ json: String) {
        guard let data = json.data(using: .utf8),
              let node = try? JSONDecoder().decode(
                MiniNativeNode.self,
                from: data
              ) else {
            return
        }
        root = node
        loading = false
        if !didReportReady {
            didReportReady = true
            onReady()
        }
    }

    private func fail(_ message: String, token: UUID) {
        Task { @MainActor [weak self] in
            guard let self, self.generation == token else { return }
            self.loading = false
            self.errorText = message
        }
    }

    private static func jsString(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: [value]
        ), let array = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return String(array.dropFirst().dropLast())
    }

    private static func bootstrapJS(appID: String) -> String {
        let storage = MiniAppStorage.load(appID)
        let storageJSON = (try? JSONSerialization.data(withJSONObject: storage))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return """
        (function (root) {
          'use strict';
          var window = root;
          var globalThis = root;
          root.window = root;
          root.globalThis = root;
          var bridge = root.__xingyanNative;
          var storage = \(storageJSON);
          var pending = {};
          var seq = 0;
          var network = [];
          var appShowListeners = [];
          var appHideListeners = [];
          var timerMap = {};
          var timerSeq = 0;
          var appDef = null;
          var state = {};
          var renderScheduled = false;

          root.console = {
            log: function () {
              bridge.log(Array.prototype.join.call(arguments, ' '));
            },
            warn: function () {
              bridge.log(Array.prototype.join.call(arguments, ' '));
            },
            error: function () {
              bridge.log(Array.prototype.join.call(arguments, ' '));
            }
          };
          root.__xingyanTimer = function (id) {
            var timer = timerMap[id];
            if (!timer) return;
            if (!timer.repeat) delete timerMap[id];
            try { timer.fn(); }
            catch (e) { bridge.log('timer error: ' + e); }
          };
          function scheduleTimer(fn, delay, repeat) {
            if (typeof fn !== 'function') return '';
            var id = 't' + (++timerSeq);
            timerMap[id] = { fn: fn, repeat: repeat };
            bridge.timerStart(id, Number(delay) || 0, repeat);
            return id;
          }
          root.setTimeout = function (fn, delay) {
            return scheduleTimer(fn, delay, false);
          };
          root.clearTimeout = function (id) {
            delete timerMap[id];
            bridge.timerCancel(String(id));
          };
          root.setInterval = function (fn, delay) {
            return scheduleTimer(fn, delay, true);
          };
          root.clearInterval = function (id) {
            delete timerMap[id];
            bridge.timerCancel(String(id));
          };

          function parse(v, fallback) {
            try { return v ? JSON.parse(v) : fallback; }
            catch (e) { return fallback; }
          }
          function callback(o, method, result) {
            result = result || {};
            if (!result.errMsg) {
              result.errMsg = method + ':' + (result.ok === false ? 'fail' : 'ok');
            }
            if (result.ok !== false) {
              if (o && typeof o.success === 'function') o.success(result);
            } else if (o && typeof o.fail === 'function') {
              o.fail(result);
            }
            if (o && typeof o.complete === 'function') o.complete(result);
            return result;
          }
          function register(options, method) {
            var id = 'n' + (++seq);
            pending[id] = { options: options || {}, method: method };
            return id;
          }
          function callNative(action, payload, options) {
            var id = register(options, action);
            if (action === 'request') {
              var body = '';
              if (payload.data !== undefined && payload.data !== null) {
                body = typeof payload.data === 'string'
                  ? payload.data
                  : JSON.stringify(payload.data);
              }
              bridge.request(
                id,
                String(payload.url || ''),
                String(payload.method || 'GET'),
                JSON.stringify(payload.header || {}),
                body
              );
            } else if (action === 'loadSubpackage') {
              bridge.loadSubpackage(id, String(payload.name || ''));
            } else if (action === 'share') {
              bridge.share(
                id,
                String(payload.title || ''),
                String(payload.path || '')
              );
            }
            return id;
          }
          window.__xingyanResolve = function (id, result) {
            var item = pending[id];
            delete pending[id];
            if (!item) return;
            var options = item.options;
            var response = result || {};
            if (!response.errMsg) {
              response.errMsg = item.method + (
                response.ok === false ? ':fail' : ':ok'
              );
            }
            if (response.ok !== false) {
              if (options.success) options.success(response);
            } else if (options.fail) {
              options.fail(response);
            }
            if (options.complete) options.complete(response);
          };
          window.__xingyanResolveFromBridge = function (id, result) {
            window.__xingyanResolve(id, result);
          };
          function renderNow() {
            if (!appDef) return;
            try {
              var tree = typeof appDef.render === 'function'
                ? appDef.render(appDef.data || state)
                : appDef.tree;
              bridge.render(JSON.stringify(tree || {
                type: 'view',
                children: [{ type: 'text', text: '页面尚未配置 render()' }]
              }));
            } catch (e) {
              bridge.log('render error: ' + e);
            }
          }
          function scheduleRender() {
            if (renderScheduled) return;
            renderScheduled = true;
            Promise.resolve().then(function () {
              renderScheduled = false;
              renderNow();
            });
          }
          window.App = function (definition) {
            appDef = definition || {};
            if (definition && definition.data) {
              state = Object.assign({}, definition.data);
              appDef.data = state;
            }
            appDef.setData = function (patch) {
              window.__xingyanSetData(patch || {});
            };
          };
          window.__xingyanRender = renderNow;
          window.__xingyanLaunch = function () {
            if (appDef && typeof appDef.onLaunch === 'function') {
              try { appDef.onLaunch.call(appDef, {}); } catch (e) {}
            }
            scheduleRender();
          };
          window.__xingyanDispatch = function (method, payload) {
            if (!appDef) return;
            var fn = appDef.methods && appDef.methods[method];
            if (typeof fn === 'function') {
              try { fn.call(appDef, payload || {}); } catch (e) {
                bridge.log('method error: ' + e);
              }
            } else if (typeof appDef[method] === 'function') {
              try { appDef[method].call(appDef, payload || {}); }
              catch (e) { bridge.log('method error: ' + e); }
            }
            scheduleRender();
          };
          window.__xingyanSetData = function (patch) {
            if (appDef) {
              state = Object.assign({}, state, patch || {});
              appDef.data = state;
            }
            renderNow();
          };
          root.__xingyanAppLifecycle = function (kind) {
            var list = kind === 'hide' ? appHideListeners : appShowListeners;
            list.forEach(function (cb) {
              try { cb({}); } catch (e) {}
            });
          };
          var wx = window.wx = {
            __chris: true,
            setNavigationBarTitle: function (o) {
              bridge.setTitle(String((o && o.title) || ''));
              callback(o, 'setNavigationBarTitle', { ok: true });
            },
            showToast: function (o) {
              bridge.toast(String((o && o.title) || ''));
              callback(o, 'showToast', { ok: true });
            },
            hideToast: function (o) {
              callback(o, 'hideToast', { ok: true });
            },
            showLoading: function (o) {
              bridge.toast(String((o && o.title) || '加载中'));
              callback(o, 'showLoading', { ok: true });
            },
            hideLoading: function (o) {
              callback(o, 'hideLoading', { ok: true });
            },
            vibrateShort: function (o) {
              bridge.vibrate();
              callback(o, 'vibrateShort', { ok: true });
            },
            vibrateLong: function (o) {
              bridge.vibrate();
              callback(o, 'vibrateLong', { ok: true });
            },
            setStorageSync: function (key, value) {
              var raw = JSON.stringify(value);
              if (!bridge.storageSet(String(key), raw)) {
                throw new Error('storage limit exceeded');
              }
              storage[String(key)] = raw;
            },
            getStorageSync: function (key) {
              if (Object.prototype.hasOwnProperty.call(storage, key)) {
                return parse(storage[key], '');
              }
              var raw = bridge.storageGet(String(key));
              return raw ? parse(raw, '') : '';
            },
            removeStorageSync: function (key) {
              delete storage[String(key)];
              bridge.storageRemove(String(key));
            },
            clearStorageSync: function () {
              storage = {};
              bridge.storageClear();
            },
            getStorageInfoSync: function () {
              return parse(bridge.storageInfo(), {
                keys: Object.keys(storage),
                currentSize: 0,
                limitSize: 10240
              });
            },
            setStorage: function (o) {
              try {
                wx.setStorageSync(o && o.key, o && o.data);
                callback(o, 'setStorage', { ok: true });
              } catch (e) {
                callback(o, 'setStorage', { ok: false, errMsg: String(e) });
              }
            },
            getStorage: function (o) {
              callback(o, 'getStorage', {
                ok: true,
                data: wx.getStorageSync(o && o.key)
              });
            },
            removeStorage: function (o) {
              wx.removeStorageSync(o && o.key);
              callback(o, 'removeStorage', { ok: true });
            },
            clearStorage: function (o) {
              wx.clearStorageSync();
              callback(o, 'clearStorage', { ok: true });
            },
            request: function (o) {
              o = o || {};
              var id = callNative('request', o, o);
              void id;
            },
            showModal: function (o) {
              o = o || {};
              var id = register(o, 'showModal');
              bridge.modal(
                id,
                String(o.title || ''),
                String(o.content || ''),
                o.showCancel !== false,
                String(o.confirmText || '确定'),
                String(o.cancelText || '取消')
              );
            },
            setClipboardData: function (o) {
              o = o || {};
              var text = String(o.data || '');
              var id = register(o, 'setClipboardData');
              bridge.clipboardSet(id, text);
            },
            getClipboardData: function (o) {
              o = o || {};
              var id = register(o, 'getClipboardData');
              bridge.clipboardGet(id);
            },
            shareAppMessage: function (o) {
              o = o || {};
              var id = callNative('share', {
                title: String(o.title || ''),
                path: String(o.path || '')
              }, o);
              void id;
            },
            loadSubpackage: function (o) {
              o = o || {};
              var id = callNative('loadSubpackage', {
                name: String(o.name || '')
              }, o);
              void id;
            },
            makePhoneCall: function (o) {
              o = o || {};
              var id = register(o, 'makePhoneCall');
              bridge.phoneCall(id, String(o.phoneNumber || ''));
            },
            getSystemInfoSync: function () {
              return {
                platform: 'ios',
                brand: 'Apple',
                model: 'iPhone',
                system: 'iOS',
                screenWidth: window.screen ? screen.width : 390,
                screenHeight: window.screen ? screen.height : 844,
                windowWidth: window.innerWidth || 390,
                windowHeight: window.innerHeight || 844,
                pixelRatio: window.devicePixelRatio || 3,
                language: 'zh_CN',
                version: '1.0.0',
                SDKVersion: '3.0.0'
              };
            },
            getSystemInfo: function (o) {
              callback(o, 'getSystemInfo', Object.assign({
                ok: true
              }, wx.getSystemInfoSync()));
            },
            canIUse: function (name) {
              return !!(name && wx[name]);
            },
            nextTick: function (fn) {
              if (typeof fn === 'function') setTimeout(fn, 0);
            },
            exitMiniProgram: function (o) {
              bridge.exit();
              callback(o, 'exitMiniProgram', { ok: true });
            },
            onShow: function (cb) {
              if (typeof cb === 'function') appShowListeners.push(cb);
            },
            onHide: function (cb) {
              if (typeof cb === 'function') appHideListeners.push(cb);
            },
            onAppShow: function (cb) {
              if (typeof cb === 'function') appShowListeners.push(cb);
            },
            onAppHide: function (cb) {
              if (typeof cb === 'function') appHideListeners.push(cb);
            },
            offAppShow: function (cb) {
              appShowListeners = appShowListeners.filter(function (x) {
                return x !== cb;
              });
            },
            offAppHide: function (cb) {
              appHideListeners = appHideListeners.filter(function (x) {
                return x !== cb;
              });
            },
            onNetworkStatusChange: function (cb) {
              if (typeof cb === 'function') network.push(cb);
            },
            offNetworkStatusChange: function (cb) {
              network = network.filter(function (x) { return x !== cb; });
            },
            getNetworkType: function (o) {
              var online = typeof navigator === 'undefined'
                ? true
                : navigator.onLine !== false;
              callback(o, 'getNetworkType', {
                ok: true,
                networkType: online ? 'wifi' : 'none'
              });
            },
            previewImage: function (o) {
              var list = (o && o.urls) || [];
              if (list.length && window.open) {
                window.open(list[(o && o.current) || 0], '_self');
              }
              callback(o, 'previewImage', { ok: true });
            },
            getUpdateManager: function () {
              return {
                onCheckForUpdate: function () {},
                onUpdateReady: function () {},
                onUpdateFailed: function () {},
                applyUpdate: function () { window.__xingyanRender(); }
              };
            },
            createWorker: function (scriptURL) {
              if (typeof Worker === 'undefined') {
                throw new Error('createWorker is unavailable in native runtime');
              }
              return new Worker(scriptURL);
            },
            getLaunchOptionsSync: function () {
              return { scene: 1001, query: {}, path: '' };
            },
            getEnterOptionsSync: function () {
              return { scene: 1001, query: {}, path: '' };
            },
            getMenuButtonBoundingClientRect: function () {
              return {
                top: 6,
                bottom: 38,
                left: 330,
                right: 380,
                width: 50,
                height: 32
              };
            }
          };
          window.__xingyanDispose = function () {
            pending = {};
            network = [];
            appShowListeners = [];
            appHideListeners = [];
            Object.keys(timerMap).forEach(function (id) {
              root.clearTimeout(id);
            });
            appDef = null;
          };
        }).call(this, this);
        """
    }
}

struct MiniNativeRuntimeView: View {
    let app: MiniApp
    let package: MiniAppPreparedPackage
    let onTitle: (String) -> Void
    let onExit: () -> Void
    let onReady: () -> Void
    @Environment(\.scenePhase) private var scenePhase

    @StateObject private var model: MiniNativeRuntimeModel

    init(app: MiniApp,
         package: MiniAppPreparedPackage,
         onTitle: @escaping (String) -> Void,
         onExit: @escaping () -> Void,
         onReady: @escaping () -> Void) {
        self.app = app
        self.package = package
        self.onTitle = onTitle
        self.onExit = onExit
        self.onReady = onReady
        _model = StateObject(
            wrappedValue: MiniNativeRuntimeModel(app: app, package: package)
        )
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            if model.loading {
                VStack(spacing: 10) {
                    ProgressView()
                    Text(Tr("正在启动原生运行时…"))
                        .font(pf(13.5))
                        .foregroundStyle(.secondary)
                }
            } else if !model.errorText.isEmpty {
                VStack(spacing: 12) {
                    Text(model.errorText)
                        .font(pf(14))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    Button(Tr("重试")) { model.start() }
                        .font(pf(15, .medium))
                }
            } else if let root = model.root {
                ScrollView {
                    MiniNativeNodeView(
                        node: root,
                        rootURL: package.rootURL,
                        dispatch: { method, payload in
                            var merged = payload
                            merged["appId"] = app.id
                            model.dispatch(method, merged)
                        }
                    )
                }
                .scrollIndicators(.hidden)
                .environment(\.miniNativePackageRoot, package.rootURL)
            }
        }
        .onAppear {
            model.onTitle = onTitle
            model.onExit = onExit
            model.onReady = onReady
            model.start()
        }
        .onChange(of: scenePhase) { phase in
            model.lifecycle(show: phase == .active)
        }
        .onDisappear { model.stop() }
    }
}

private struct MiniNativePackageRootKey: EnvironmentKey {
    static let defaultValue: URL? = nil
}

private extension EnvironmentValues {
    var miniNativePackageRoot: URL? {
        get { self[MiniNativePackageRootKey.self] }
        set { self[MiniNativePackageRootKey.self] = newValue }
    }
}

private struct MiniNativeNodeView: View {
    let node: MiniNativeNode
    let rootURL: URL
    let dispatch: (String, [String: Any]) -> Void

    private var children: [MiniNativeNode] {
        node.children ?? []
    }

    private var payload: [String: Any] {
        var out: [String: Any] = [:]
        if let id = node.id { out["id"] = id }
        if let name = node.name { out["name"] = name }
        return out
    }

    var body: some View {
        Group {
            switch (node.type ?? "view").lowercased() {
            case "text":
                Text(node.text ?? "")
                    .font(nativeFont)
                    .lineLimit(node.style?.lineLimit)
                    .fixedSize(horizontal: false, vertical: true)
            case "image":
                MiniNativeImage(src: node.src ?? "", rootURL: rootURL)
            case "button":
                Button {
                    dispatch(node.onTap ?? "onTap", payload)
                } label: {
                    if children.isEmpty {
                        Text(node.text ?? "")
                            .font(nativeFont)
                            .frame(
                                maxWidth: node.style?.flex == 1
                                    ? .infinity
                                    : nil
                            )
                    } else {
                        container
                    }
                }
                .buttonStyle(.plain)
            case "input":
                MiniNativeInputView(
                    node: node,
                    dispatch: dispatch
                )
            case "switch", "toggle":
                MiniNativeToggleView(
                    node: node,
                    dispatch: dispatch
                )
            case "spacer":
                Spacer(minLength: node.style?.height ?? 8)
            case "divider":
                Divider()
            case "scroll":
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(
                        alignment: .leading,
                        spacing: node.style?.gap
                            ?? node.style?.spacing
                            ?? 8
                    ) {
                        ForEach(Array(children.enumerated()), id: \.offset) {
                            _, child in
                            MiniNativeNodeView(
                                node: child,
                                rootURL: rootURL,
                                dispatch: dispatch
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            case "list":
                LazyVStack(
                    alignment: .leading,
                    spacing: node.style?.gap
                        ?? node.style?.spacing
                        ?? 8
                ) {
                    ForEach(Array(children.enumerated()), id: \.offset) {
                        _, child in
                        MiniNativeNodeView(
                            node: child,
                            rootURL: rootURL,
                            dispatch: dispatch
                        )
                    }
                }
            default:
                container
            }
        }
        .miniNativeStyle(node.style)
    }

    @ViewBuilder
    private var container: some View {
        let spacing = node.style?.gap ?? node.style?.spacing ?? 8
        let horizontal = (node.style?.layout ?? "").lowercased() == "row"
        if horizontal {
            HStack(alignment: .center, spacing: spacing) {
                ForEach(Array(children.enumerated()), id: \.offset) {
                    _, child in
                    MiniNativeNodeView(
                        node: child,
                        rootURL: rootURL,
                        dispatch: dispatch
                    )
                }
            }
        } else {
            VStack(
                alignment: node.style?.alignment == "center"
                    ? .center
                    : .leading,
                spacing: spacing
            ) {
                ForEach(Array(children.enumerated()), id: \.offset) {
                    _, child in
                    MiniNativeNodeView(
                        node: child,
                        rootURL: rootURL,
                        dispatch: dispatch
                    )
                }
            }
        }
    }

    private var nativeFont: Font {
        let size = node.style?.fontSize ?? 15
        let weightName = (node.style?.fontWeight ?? "").lowercased()
        let weight: Font.Weight
        if weightName == "bold" || weightName == "700"
            || weightName == "800" || weightName == "900" {
            weight = .bold
        } else if weightName == "semibold" || weightName == "600" {
            weight = .semibold
        } else if weightName == "medium" || weightName == "500" {
            weight = .medium
        } else {
            weight = .regular
        }
        return .system(size: max(9, size), weight: weight)
    }
}

private struct MiniNativeInputView: View {
    let node: MiniNativeNode
    let dispatch: (String, [String: Any]) -> Void
    @State private var value: String
    @State private var ready = false

    init(node: MiniNativeNode,
         dispatch: @escaping (String, [String: Any]) -> Void) {
        self.node = node
        self.dispatch = dispatch
        _value = State(initialValue: node.value ?? "")
    }

    var body: some View {
        TextField(node.placeholder ?? "", text: $value)
            .textFieldStyle(.roundedBorder)
            .onAppear { ready = true }
            .onChange(of: value) { next in
                guard ready else { return }
                var payload: [String: Any] = ["value": next]
                if let id = node.id { payload["id"] = id }
                if let name = node.name { payload["name"] = name }
                dispatch(node.onChange ?? "onChange", payload)
            }
    }
}

private struct MiniNativeToggleView: View {
    let node: MiniNativeNode
    let dispatch: (String, [String: Any]) -> Void
    @State private var enabled: Bool

    init(node: MiniNativeNode,
         dispatch: @escaping (String, [String: Any]) -> Void) {
        self.node = node
        self.dispatch = dispatch
        _enabled = State(initialValue: node.checked ?? false)
    }

    var body: some View {
        Toggle(isOn: $enabled) {
            Text(node.text ?? "")
        }
        .onChange(of: enabled) { next in
            var payload: [String: Any] = ["value": next]
            if let id = node.id { payload["id"] = id }
            if let name = node.name { payload["name"] = name }
            dispatch(node.onChange ?? "onChange", payload)
        }
    }
}

private struct MiniNativeImage: View {
    let src: String
    let rootURL: URL
    @State private var image: UIImage?

    private var remoteURL: URL? {
        guard src.hasPrefix("http://") || src.hasPrefix("https://") else {
            return nil
        }
        return URL(string: src)
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let remoteURL {
                AsyncImage(url: remoteURL) { phase in
                    if case .success(let loaded) = phase {
                        loaded.resizable().scaledToFill()
                    } else {
                        Color(uiColor: .tertiarySystemFill)
                    }
                }
            } else {
                Color(uiColor: .tertiarySystemFill)
            }
        }
        .clipped()
        .task(id: src) {
            guard remoteURL == nil, !src.isEmpty else { return }
            let target = rootURL.appendingPathComponent(src)
            let loaded = await Task.detached(priority: .userInitiated) {
                UIImage(contentsOfFile: target.path)
            }.value
            if let loaded { image = loaded }
        }
    }
}

private struct MiniNativeStyleModifier: ViewModifier {
    let style: MiniNativeStyle?

    private var horizontal: CGFloat {
        style?.paddingHorizontal ?? style?.padding ?? 0
    }

    private var vertical: CGFloat {
        style?.paddingVertical ?? style?.padding ?? 0
    }

    private var insets: EdgeInsets {
        EdgeInsets(
            top: style?.paddingTop ?? vertical,
            leading: style?.paddingLeading ?? horizontal,
            bottom: style?.paddingBottom ?? vertical,
            trailing: style?.paddingTrailing ?? horizontal
        )
    }

    private var corner: CGFloat {
        style?.cornerRadius ?? 0
    }

    private var background: Color? {
        guard let hex = style?.background else { return nil }
        return MiniNativeColor.parse(hex)
    }

    private var foreground: Color? {
        guard let hex = style?.color else { return nil }
        return MiniNativeColor.parse(hex)
    }

    private var border: Color? {
        guard let hex = style?.borderColor else { return nil }
        return MiniNativeColor.parse(hex)
    }

    private var align: Alignment {
        switch (style?.alignment ?? "").lowercased() {
        case "center": return .center
        case "trailing", "right": return .trailing
        default: return .leading
        }
    }

    func body(content: Content) -> some View {
        content
            .padding(insets)
            .frame(width: style?.width, height: style?.height)
            .frame(
                maxWidth: style?.flex == 1 ? .infinity : style?.maxWidth,
                minHeight: style?.minHeight,
                alignment: align
            )
            .foregroundStyle(foreground ?? Color.primary)
            .background {
                if let background {
                    RoundedRectangle(
                        cornerRadius: corner,
                        style: .continuous
                    ).fill(background)
                }
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: corner,
                    style: .continuous
                )
            )
            .overlay {
                if let border, (style?.borderWidth ?? 0) > 0 {
                    RoundedRectangle(
                        cornerRadius: corner,
                        style: .continuous
                    ).stroke(border, lineWidth: style?.borderWidth ?? 1)
                }
            }
            .opacity(style?.opacity ?? 1)
            .shadow(
                color: style?.shadow == true
                    ? Color.black.opacity(0.16)
                    : Color.clear,
                radius: style?.shadow == true ? 12 : 0,
                y: style?.shadow == true ? 5 : 0
            )
    }
}

private enum MiniNativeColor {
    static func parse(_ raw: String) -> Color? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") {
            let hex = String(value.dropFirst())
            var number: UInt64 = 0
            guard Scanner(string: hex).scanHexInt64(&number) else {
                return nil
            }
            switch hex.count {
            case 3:
                let r = Double((number >> 8) & 0xF) / 15
                let g = Double((number >> 4) & 0xF) / 15
                let b = Double(number & 0xF) / 15
                return Color(red: r, green: g, blue: b)
            case 6:
                return Color(
                    red: Double((number >> 16) & 0xFF) / 255,
                    green: Double((number >> 8) & 0xFF) / 255,
                    blue: Double(number & 0xFF) / 255
                )
            case 8:
                return Color(
                    red: Double((number >> 24) & 0xFF) / 255,
                    green: Double((number >> 16) & 0xFF) / 255,
                    blue: Double((number >> 8) & 0xFF) / 255,
                    opacity: Double(number & 0xFF) / 255
                )
            default:
                return nil
            }
        }
        switch value.lowercased() {
        case "white": return .white
        case "black": return .black
        case "red": return .red
        case "green": return Color(hex: 0x24C77F)
        case "blue": return .blue
        case "gray", "grey": return Color(uiColor: .systemGray)
        case "clear", "transparent": return .clear
        default: return nil
        }
    }
}

private extension View {
    func miniNativeStyle(_ style: MiniNativeStyle?) -> some View {
        modifier(MiniNativeStyleModifier(style: style))
    }
}
