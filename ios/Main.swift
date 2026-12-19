import UIKit
import WebKit
import AVFoundation

@main
final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey:Any]? = nil) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = Messenger()
        w.makeKeyAndVisible()
        window = w
        return true
    }
}

final class Messenger: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let start = URL(string: "https://srisraer.github.io/svoi-chat/?v=7")!
    private var web: WKWebView!
    private var fallback = false
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 16/255, green: 27/255, blue: 42/255, alpha: 1)
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let patch = """
        const style = document.createElement('style');
        style.textContent='main{height:var(--vh,100dvh)!important;margin:0 auto!important;border-radius:0!important} body{overscroll-behavior:none}input,textarea{font-size:16px!important}';
        document.head.appendChild(style);
        const fit=()=>document.documentElement.style.setProperty('--vh',window.visualViewport.height+'px');
        window.visualViewport.addEventListener('resize',fit);fit();
        """
        config.userContentController.addUserScript(WKUserScript(source:patch, injectionTime:.atDocumentEnd,forMainFrameOnly:true))
        web = WKWebView(frame:.zero,configuration:config)
        web.navigationDelegate=self
        web.uiDelegate=self
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.bounces=false
        web.isOpaque=false
        web.backgroundColor=view.backgroundColor
        web.translatesAutoresizingMaskIntoConstraints=false
        view.addSubview(web)
        let guide=view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([web.topAnchor.constraint(equalTo:guide.topAnchor),web.bottomAnchor.constraint(equalTo:guide.bottomAnchor),web.leftAnchor.constraint(equalTo:guide.leftAnchor),web.rightAnchor.constraint(equalTo:guide.rightAnchor)])
        let swipe = UIScreenEdgePanGestureRecognizer(target:self,action:#selector(back(_:)))
        swipe.edges = .left
        web.addGestureRecognizer(swipe)
        load()
    }
    private func load() {
        fallback=false
        web.load(URLRequest(url:start,cachePolicy:.reloadRevalidatingCacheData,timeoutInterval:15))
    }
    @objc private func back(_ gesture:UIScreenEdgePanGestureRecognizer) {
        if gesture.state == .ended && gesture.translation(in:web).x > 44 {
            web.evaluateJavaScript("if(window.backApp)backApp()")
        }
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy)->Void) {
        guard let u=action.request.url else {decisionHandler(.cancel);return}
        let trusted=u.scheme=="https" && u.host==start.host && u.path.hasPrefix("/svoi-chat")
        decisionHandler(trusted || (fallback && u.isFileURL) ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorCancelled {return}
        if !fallback, let url=Bundle.main.url(forResource:"index",withExtension:"html") {
            fallback=true
            web.loadFileURL(url,allowingReadAccessTo:url.deletingLastPathComponent())
        }
        let dialog=UIAlertController(title:"Нет подключения",message:"Проверь интернет, чтобы получить сообщения.",preferredStyle:.alert)
        dialog.addAction(UIAlertAction(title:"Повторить",style:.default){[weak self] _ in self?.load()})
        dialog.addAction(UIAlertAction(title:"Закрыть",style:.cancel))
        present(dialog,animated:true)
    }
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView){load()}
}




