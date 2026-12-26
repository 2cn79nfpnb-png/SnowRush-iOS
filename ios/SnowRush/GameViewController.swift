import UIKit
import WebKit

/// 全屏 WKWebView 宿主：加载随包内置的 web/index.html（单文件《雪境狂飙 SNOWRUSH》写实版）。
/// 横屏、隐藏状态栏与 Home 指示条、禁止滚动/回弹/长按预览，触控控件带轻震动反馈，
/// 注入脚本把 JS 报错回传到 Xcode 控制台。
final class GameViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    private var webView: WKWebView!
    private var loadFailedOnce = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.043, green: 0.071, blue: 0.125, alpha: 1)

        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.suppressesIncrementalRendering = false
        cfg.preferences.javaScriptEnabled = true
        // 允许 file:// 页面读取同目录资源（单文件本身无外链，保险起见）
        cfg.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        cfg.preferences.setValue(true, forKey: "allowUniversalAccessFromFileURLs")
        let ucc = WKUserContentController()
        ucc.add(self, name: "sr")
        ucc.addUserScript(WKUserScript(source: Self.bootstrapJS,
                                       injectionTime: .atDocumentEnd,
                                       forMainFrameOnly: true))
        cfg.userContentController = ucc

        webView = WKWebView(frame: view.bounds, configuration: cfg)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.allowsLinkPreview = false
        webView.allowsBackForwardNavigationGestures = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.alwaysBounceVertical = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.pinchGestureRecognizer?.isEnabled = false
        // 自己实现双击/捏合拦截，避免触控按钮被缩放或选中
        if #available(iOS 16.0, *) {
            webView.configuration.preferences.isElementFullscreenEnabled = false
        }
        view.addSubview(webView)

        // iOS 15+ 后台音频/手势：WebAudio 由页面内「开始滑行」点击触发，满足自动播放策略
        loadGame()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        webView.frame = view.bounds
    }

    private func loadGame() {
        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            NSLog("[SnowRush] bundle 中找不到 web/index.html")
        }
    }

    // MARK: 系统外观
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { [.left, .right, .bottom] }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .landscapeRight }

    // MARK: JS → 原生
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "sr" else { return }
        if let body = message.body as? [String: Any], let t = body["t"] as? String {
            switch t {
            case "tap":
                DispatchQueue.main.async {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.prepare()
                    g.impactOccurred()
                }
            case "log":
                NSLog("[SnowRush] %@", String(describing: body["m"] ?? ""))
            case "err":
                NSLog("[SnowRush JS ERROR] %@", String(describing: body["m"] ?? ""))
            default:
                break
            }
        }
    }

    // MARK: 导航
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadFailedOnce = false
        NSLog("[SnowRush] page loaded")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        NSLog("[SnowRush] didFail: %@", error.localizedDescription)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        NSLog("[SnowRush] didFailProvisional: %@", error.localizedDescription)
        if !loadFailedOnce {
            loadFailedOnce = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.loadGame() }
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // 除初始本地页面外，不允许跳去外部链接（游戏为单文件离线）
        if let url = navigationAction.request.url, url.isFileURL || url.scheme == "about" {
            decisionHandler(.allow)
        } else if navigationAction.navigationType == .linkActivated {
            decisionHandler(.cancel)
        } else {
            decisionHandler(.allow)
        }
    }

    // MARK: 注入脚本
    private static let bootstrapJS = #"""
    (function () {
      window.__SNOWRUSH_IOS_APP = true;
      document.documentElement.style.webkitTouchCallout = 'none';
      document.documentElement.style.webkitUserSelect = 'none';
      document.body.style.webkitTouchCallout = 'none';
      document.body.style.webkitUserSelect = 'none';
      // 方块化的 .sRide / .sMisc 按钮也禁用长按菜单
      var st = document.createElement('style');
      st.textContent = 'html,body{-webkit-touch-callout:none;-webkit-user-select:none;user-select:none;-webkit-tap-highlight-color:transparent}' +
        'button,[id^="b"],#padL,#btnStart,.sRide,.sMisc,.sGo{touch-action:none}';
      document.head.appendChild(st);

      function post(msg) { try { window.webkit.messageHandlers.sr.postMessage(msg); } catch (e) {} }

      // 触控控件 → 轻震动
      window.addEventListener('touchstart', function (e) {
        var el = e.target && e.target.closest ? e.target.closest('button,[id^="b"],[id="btnStart"],[id="padL"],.sRide,.sMisc') : null;
        if (el) post({ t: 'tap' });
      }, { passive: true, capture: true });

      // 拦截双击缩放与双指捏合
      document.addEventListener('gesturestart', function (e) { e.preventDefault(); }, { passive: false });
      document.addEventListener('dblclick', function (e) { e.preventDefault(); }, { passive: false });
      document.addEventListener('contextmenu', function (e) { e.preventDefault(); }, { passive: false });

      // JS 报错回传 Xcode 控制台
      window.addEventListener('error', function (e) {
        post({ t: 'err', m: (e.message || 'error') + ' @' + (e.filename || '') + ':' + (e.lineno || 0) });
      });
      window.addEventListener('unhandledrejection', function (e) {
        post({ t: 'err', m: 'unhandledrejection: ' + String(e.reason) });
      });

      // 首帧完成后告知原生
      requestAnimationFrame(function () { requestAnimationFrame(function () { post({ t: 'log', m: 'first frames rendered, dpr=' + window.devicePixelRatio + ' ' + window.innerWidth + 'x' + window.innerHeight }); }); });
    })();
    """#
}