
import UIKit
import WebKit
import AppsFlyerLib
import Network

internal class PrimePansView: UIViewController {

    private var wko: WKWebView?
    private let splo = UIImageView()
    private var mpm: NWPathMonitor?

    private var loadingIndicator: UIActivityIndicatorView?
    private var statusLabel: UILabel?
    private var retryCount: Int = 0
    private let maxRetries: Int = 3
    private var sessionToken: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupSplash()
        initializeSession()
        registerObservers()
        setupLod()
        nsetcWaitcs()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutWebView()
        loadingIndicator?.center = view.center
        if let label = statusLabel {
            label.frame = CGRect(x: 0, y: view.bounds.midY + 48, width: view.bounds.width, height: 20)
        }
    }

    deinit {
        mpm?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Splash

    private func setupSplash() {
        splo.image = UIImage(named: "destiny_img")
        splo.frame = UIScreen.main.bounds
        view.addSubview(splo)
    }

    // MARK: - Session Init

    private func initializeSession() {
        let defaults = UserDefaults.standard
        if defaults.string(forKey: "ppv_session") == nil {
            defaults.set(
                UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased(),
                forKey: "ppv_session"
            )
        }
        sessionToken = defaults.string(forKey: "ppv_session")

        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0"
        if defaults.string(forKey: "ppv_build") != build {
            defaults.set(build, forKey: "ppv_build")
            defaults.removeObject(forKey: "Loucxb")
        }
    }

    // MARK: - Observers

    private func registerObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }

    @objc private func handleAppDidBecomeActive() {
        guard wko == nil else { return }
        retryCount = 0
    }

    @objc private func handleMemoryWarning() {
        wko?.stopLoading()
    }

    // MARK: - Loading UI

    private func setupLod() {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.color = .white
        indicator.alpha = 0.55
        indicator.center = view.center
        indicator.hidesWhenStopped = true
//        indicator.startAnimating()
        view.addSubview(indicator)
        loadingIndicator = indicator

        let label = UILabel()
        label.text = ""
        label.textColor = UIColor.white.withAlphaComponent(0.35)
        label.font = UIFont.systemFont(ofSize: 11, weight: .light)
        label.textAlignment = .center
        label.frame = CGRect(x: 0, y: view.bounds.midY + 48, width: view.bounds.width, height: 20)
        label.autoresizingMask = [.flexibleWidth, .flexibleTopMargin]
        view.addSubview(label)
        statusLabel = label
    }

    private func dismissLoadingUI() {
        loadingIndicator?.stopAnimating()
        statusLabel?.removeFromSuperview()
        statusLabel = nil
    }

    // MARK: - Network Gate

    private func nsetcWaitcs() {
        let monitor = NWPathMonitor()
        mpm = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            guard path.status == .satisfied else { return }
            monitor.cancel()
            self?.mpm = nil
            self?.getGameStart()
        }
        monitor.start(queue: DispatchQueue(label: "com.Destiny.Grid"))
    }

    // MARK: - Startup

    private func getGameStart() {
        Moxutses { result in
            switch result {
            case .wCuifn(let config):
                self.appfysk(config)
                self.euuisms(config)
                self.splo.removeFromSuperview()
                self.dismissLoadingUI()
            case .fallback:
                self.dismissLoadingUI()
                hsomay()
            }
        }
    }

    private func appfysk(_ config: Loucxb) {
        guard let devKey = config.cmmz, let appID = config.znaist else { return }
        AppsFlyerLib.shared().appsFlyerDevKey = devKey
        AppsFlyerLib.shared().appleAppID = appID
        AppsFlyerLib.shared().start { _, error in
            if let error { print(error) }
        }
    }

    private func euuisms(_ config: Loucxb) {
        if let keys = config.ctagsi {
            Guinxs = keys.components(separatedBy: ",")
        }

        let wkConfig = makeWebViewConfig(config)
        let wv = WKWebView(frame: .zero, configuration: wkConfig)
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = self
        wv.uiDelegate = self
        view.addSubview(wv)
        wko = wv

        if let urlString = config.mcizaa, let url = URL(string: urlString) {
            wv.load(URLRequest(url: url))
        }
    }

    private func makeWebViewConfig(_ config: Loucxb) -> WKWebViewConfiguration {
        let controller = WKUserContentController()
        if let script = config.mcnotz {
            controller.addUserScript(
                WKUserScript(source: script, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
            )
        }
        controller.add(self, name: Brie)

        let wkConfig = WKWebViewConfiguration()
        wkConfig.userContentController = controller
        wkConfig.allowsInlineMediaPlayback = true
        wkConfig.defaultWebpagePreferences.allowsContentJavaScript = true
        return wkConfig
    }

    // MARK: - Layout

    private func layoutWebView() {
        guard let wv = wko,
              let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let statusBarManager = scene.statusBarManager else { return }

        let top    = statusBarManager.statusBarFrame.height
        let bottom = view.safeAreaInsets.bottom
        wv.frame = CGRect(x: 0, y: top, width: view.bounds.width, height: view.bounds.height - top - bottom)
    }

    // MARK: - Orientation

    override var shouldAutorotate: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }
}

// MARK: - WKNavigationDelegate

extension PrimePansView: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(.allow)
    }
}

// MARK: - WKUIDelegate

extension PrimePansView: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            UIApplication.shared.open(url)
        }
        return nil
    }
}

// MARK: - WKScriptMessageHandler

extension PrimePansView: WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController,
                                didReceive message: WKScriptMessage) {
        guard message.name == Brie, let dic = message.body as? [String: String] else { return }
        Kmoxutres(dic)
    }
}
