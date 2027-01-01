import UIKit
import WebKit

enum GameRuntimeAssets {
    static func download(_ files: [String],
                         from remoteDir: URL,
                         to root: URL,
                         force: Bool) async throws {
        let fm = FileManager.default
        var pending: [String] = []
        pending.reserveCapacity(files.count)
        for file in files {
            let destination = root.appendingPathComponent(file)
            if !force,
               let size = try? destination.resourceValues(forKeys: [.fileSizeKey]).fileSize,
               size > 0 {
                continue
            }
            pending.append(file)
        }

        let window = 4
        for start in stride(from: 0, to: pending.count, by: window) {
            let end = min(pending.count, start + window)
            let batch = Array(pending[start..<end])
            try await withThrowingTaskGroup(of: Void.self) { group in
                for file in batch {
                    group.addTask {
                        let destination = root.appendingPathComponent(file)
                        try fm.createDirectory(
                            at: destination.deletingLastPathComponent(),
                            withIntermediateDirectories: true
                        )
                        let data = try await API.shared.assetData(
                            remoteDir.appendingPathComponent(file)
                        )
                        try data.write(to: destination, options: .atomic)
                    }
                }
                try await group.waitForAll()
            }
        }
    }
}

@MainActor
enum GameRuntimeConfiguration {
    private static let processPool = WKProcessPool()

    static func make(gameViewport: Bool = false) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = processPool
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = false
        configuration.allowsPictureInPictureMediaPlayback = false
        configuration.suppressesIncrementalRendering = false
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile
        configuration.userContentController.addUserScript(
            WKUserScript(
                source: WebSafeArea.js,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        if gameViewport {
            configuration.userContentController.addUserScript(
                WKUserScript(
                    source: GameRuntimeJavaScript.viewport,
                    injectionTime: .atDocumentStart,
                    forMainFrameOnly: true
                )
            )
        }
        configuration.userContentController.addUserScript(
            WKUserScript(
                source: GameRuntimeJavaScript.performance,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        return configuration
    }

    static func configure(_ webView: WKWebView,
                          background: UIColor = UIColor(red: 0.043,
                                                        green: 0.055,
                                                        blue: 0.090,
                                                        alpha: 1)) {
        webView.isOpaque = true
        webView.backgroundColor = background
        webView.underPageBackgroundColor = background
        webView.allowsLinkPreview = false
        webView.allowsBackForwardNavigationGestures = false
        webView.isMultipleTouchEnabled = true

        let scroll = webView.scrollView
        scroll.backgroundColor = background
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.bounces = false
        scroll.alwaysBounceVertical = false
        scroll.alwaysBounceHorizontal = false
        scroll.isScrollEnabled = false
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.delaysContentTouches = false
        scroll.canCancelContentTouches = false
    }
}

@MainActor
enum GameRuntimeWarmup {
    private static var holder: WKWebView?

    static func warm() {
        guard holder == nil else { return }
        let web = WKWebView(frame: .zero, configuration: GameRuntimeConfiguration.make())
        GameRuntimeConfiguration.configure(web)
        web.loadHTMLString(
            """
            <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
            <style>html,body{margin:0;background:#0b0e17;overflow:hidden}</style></head>
            <body><canvas id="warm" width="2" height="2"></canvas>
            <script>
            try { document.getElementById('warm').getContext('webgl2') ||
                  document.getElementById('warm').getContext('webgl'); } catch (e) {}
            </script></body></html>
            """,
            baseURL: nil
        )
        holder = web
    }

    static func cool() {
        holder?.stopLoading()
        holder?.configuration.userContentController.removeAllUserScripts()
        holder = nil
    }
}

enum GameRuntimeSecurity {
    private static let identifier = "xingyan-remote-game-https-only-v1"
    private static let rules = """
    [
      {
        "trigger": { "url-filter": "^http://" },
        "action": { "type": "block" }
      },
      {
        "trigger": { "url-filter": "^file://" },
        "action": { "type": "block" }
      }
    ]
    """

    static func install(on controller: WKUserContentController,
                        completion: @escaping () -> Void) {
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: identifier,
            encodedContentRuleList: rules
        ) { list, _ in
            DispatchQueue.main.async {
                if let list {
                    controller.add(list)
                }
                completion()
            }
        }
    }
}

enum GameRuntimeJavaScript {
    static let viewport = """
    (() => {
      'use strict';
      if (window.__chrisGameViewportRuntime) return;
      window.__chrisGameViewportRuntime = true;

      const syncMeta = () => {
        const head = document.head || document.documentElement;
        if (!head) return;
        let meta = document.querySelector('meta[name="viewport"]');
        if (!meta) {
          meta = document.createElement('meta');
          meta.name = 'viewport';
          head.appendChild(meta);
        }
        meta.setAttribute(
          'content',
          'width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover'
        );
        if (!document.getElementById('__chris_game_viewport_style')) {
          const style = document.createElement('style');
          style.id = '__chris_game_viewport_style';
          style.textContent = [
            'html,body{width:100%;height:100%;min-width:0;min-height:0;',
            'max-width:100vw;max-height:100vh}',
            '#app,#game,#game-root,#gameRoot,.game-root,.game-container,',
            '.stage,.game-stage,#unity-container,#unity-canvas,',
            '.canvas-container,#canvas-container{max-width:100vw;',
            'max-height:100vh}',
            'iframe{width:100%;height:100%;border:0}',
            'canvas{max-width:100vw!important;max-height:100vh!important;',
            'object-fit:contain!important}',
            'html.chris-game-fullscreen-stage,',
            'html.chris-game-fullscreen-stage body{width:100vw!important;',
            'height:100vh!important;max-width:none!important;',
            'max-height:none!important;overflow:hidden!important}',
            'html.chris-game-fullscreen-stage #app,',
            'html.chris-game-fullscreen-stage #game,',
            'html.chris-game-fullscreen-stage #game-root,',
            'html.chris-game-fullscreen-stage #gameRoot,',
            'html.chris-game-fullscreen-stage .game-root,',
            'html.chris-game-fullscreen-stage .game-container,',
            'html.chris-game-fullscreen-stage .stage,',
            'html.chris-game-fullscreen-stage .game-stage,',
            'html.chris-game-fullscreen-stage #unity-container,',
            'html.chris-game-fullscreen-stage #unity-canvas,',
            'html.chris-game-fullscreen-stage .canvas-container,',
            'html.chris-game-fullscreen-stage #canvas-container,',
            'html.chris-game-fullscreen-stage iframe{width:100vw!important;',
            'height:100vh!important;max-width:none!important;',
            'max-height:none!important}'
          ].join('');
          (document.head || document.documentElement).appendChild(style);
        }
      };

      window.__chrisGameFullscreenStage = () => {
        const fullscreenStage =
          window.innerWidth > window.innerHeight
          || Math.min(window.innerWidth, window.innerHeight) >= 600;
        document.documentElement.classList.toggle(
          'chris-game-fullscreen-stage',
          fullscreenStage
        );
      };

      let fittedStage = null;

      const restoreFittedStage = () => {
        if (!fittedStage) return;
        fittedStage.style.transform =
          fittedStage.dataset.chrisFitBase || '';
        delete fittedStage.dataset.chrisFitBase;
        delete fittedStage.dataset.chrisFit;
        fittedStage = null;
      };

      const fitOverflowingStage = () => {
        const vw = window.innerWidth;
        const vh = window.innerHeight;
        if (vw < 2 || vh < 2 ||
            !document.documentElement.classList.contains(
              'chris-game-fullscreen-stage'
            )) return;
        restoreFittedStage();
        const selectors = [
          '#app',
          '#game',
          '#game-root',
          '#gameRoot',
          '.game-root',
          '.game-container',
          '.game-stage',
          '.stage',
          '#unity-container',
          '.canvas-container',
          '#canvas-container'
        ].join(',');
        const candidates = Array.from(
          document.querySelectorAll(selectors)
        );
        if (document.body) {
          for (const child of Array.from(document.body.children)) {
            if (child.tagName !== 'SCRIPT' &&
                child.tagName !== 'STYLE' &&
                child.tagName !== 'LINK') {
              candidates.push(child);
            }
          }
        }
        let target = null;
        let largestArea = 0;
        for (const element of candidates) {
          const style = getComputedStyle(element);
          if (style.display === 'none' ||
              style.visibility === 'hidden' ||
              (style.transform && style.transform !== 'none')) {
            continue;
          }
          const rect = element.getBoundingClientRect();
          if (rect.width < 40 || rect.height < 40) continue;
          const area = rect.width * rect.height;
          if (area > largestArea) {
            largestArea = area;
            target = element;
          }
        }
        if (!target) return;
        const rect = target.getBoundingClientRect();
        const contentWidth = Math.max(
          rect.width,
          Number(target.scrollWidth) || 0
        );
        const contentHeight = Math.max(
          rect.height,
          Number(target.scrollHeight) || 0
        );
        if (contentWidth <= vw + 1 && contentHeight <= vh + 1) return;
        const scale = Math.min(
          vw / contentWidth,
          vh / contentHeight,
          1
        );
        if (!Number.isFinite(scale) || scale >= 0.999) return;
        const fittedWidth = contentWidth * scale;
        const fittedHeight = contentHeight * scale;
        const offsetX = (vw - fittedWidth) / 2 - rect.left;
        const offsetY = (vh - fittedHeight) / 2 - rect.top;
        target.dataset.chrisFit = '1';
        target.dataset.chrisFitBase = target.style.transform || '';
        target.style.transformOrigin = 'top left';
        target.style.transform =
          'translate(' + offsetX + 'px,' + offsetY + 'px) scale(' +
          scale + ')';
        fittedStage = target;
      };

      window.__chrisGameFitStage = () => {
        window.requestAnimationFrame(fitOverflowingStage);
      };

      window.__chrisGameViewportSync = () => {
        syncMeta();
        window.__chrisGameFullscreenStage();
        document.documentElement.style.setProperty('--chris-viewport-width',
          window.innerWidth + 'px');
        document.documentElement.style.setProperty('--chris-viewport-height',
          window.innerHeight + 'px');
        window.requestAnimationFrame(() => {
          window.dispatchEvent(new Event('resize'));
          window.dispatchEvent(new Event('orientationchange'));
          if (window.visualViewport) {
            window.visualViewport.dispatchEvent(new Event('resize'));
          }
          window.__chrisGameFitStage();
        });
      };

      syncMeta();
      window.addEventListener(
        'resize',
        window.__chrisGameFullscreenStage,
        { passive: true }
      );
      window.__chrisGameViewportSync();
      document.addEventListener('DOMContentLoaded', () => {
        syncMeta();
        window.__chrisGameViewportSync();
        setTimeout(window.__chrisGameFitStage, 160);
        setTimeout(window.__chrisGameFitStage, 720);
        setTimeout(window.__chrisGameFitStage, 1600);
      }, { once: true });
      window.addEventListener('load', () => {
        window.__chrisGameFitStage();
        setTimeout(window.__chrisGameFitStage, 320);
      }, { once: true });
    })();
    """

    static let performance = """
    (() => {
      'use strict';
      if (window.__chrisGameRuntime) return;
      window.__chrisGameRuntime = true;

      const capDpr = 2;
      const nativeDpr = Number(window.devicePixelRatio) || 1;
      if (nativeDpr > capDpr) {
        try {
          Object.defineProperty(window, 'devicePixelRatio', {
            configurable: true,
            get: () => capDpr
          });
        } catch (e) {}
      }

      const nativeGetContext = HTMLCanvasElement.prototype.getContext;
      HTMLCanvasElement.prototype.getContext = function(type, options) {
        const kind = String(type || '').toLowerCase();
        options = Object.assign({}, options || {});
        if (kind === '2d') {
          if (options.desynchronized === undefined) options.desynchronized = true;
        } else if (kind === 'webgl' || kind === 'webgl2' ||
                   kind === 'experimental-webgl') {
          if (options.antialias === undefined) options.antialias = false;
          if (options.depth === undefined) options.depth = true;
          if (options.powerPreference === undefined) {
            options.powerPreference = 'high-performance';
          }
          if (options.desynchronized === undefined) {
            options.desynchronized = true;
          }
          if (options.preserveDrawingBuffer === undefined) {
            options.preserveDrawingBuffer = false;
          }
        }
        return nativeGetContext.call(this, type, options);
      };

      const installStyle = () => {
        if (!document.documentElement || document.getElementById('__chris_runtime_style')) {
          return;
        }
        const style = document.createElement('style');
        style.id = '__chris_runtime_style';
        style.textContent = [
          'html,body{overscroll-behavior:none;touch-action:none;',
          '-webkit-user-select:none;user-select:none;',
          '-webkit-tap-highlight-color:transparent;background:#0b0e17;',
          'overflow:hidden}',
          'canvas{display:block;touch-action:none;outline:none}',
          '*{-webkit-touch-callout:none}'
        ].join('');
        (document.head || document.documentElement).appendChild(style);
      };

      installStyle();
      document.addEventListener('DOMContentLoaded', installStyle, { once: true });
      document.addEventListener('gesturestart', event => event.preventDefault(),
                                { passive: false });
      document.addEventListener('dblclick', event => event.preventDefault(),
                                { passive: false });
    })();
    """
}
