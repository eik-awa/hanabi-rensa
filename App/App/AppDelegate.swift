import UIKit
import WebKit
import Capacitor
import GoogleMobileAds
import AdSupport
import AppTrackingTransparency

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?
    private let audioManager = AudioManager()
    private let deviceInfoHandler = DeviceInfoHandler()
    private var handlersRegistered = false

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        GADMobileAds.sharedInstance().start(completionHandler: nil)
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        guard !handlersRegistered,
              let vc = window?.rootViewController as? CAPBridgeViewController,
              let webView = vc.webView else { return }
        let ucc = webView.configuration.userContentController
        ucc.add(audioManager, name: "audio")
        ucc.add(deviceInfoHandler, name: "deviceInfo")
        handlersRegistered = true
        let identifier = ATTrackingManager.trackingAuthorizationStatus == .authorized
            ? ASIdentifierManager.shared().advertisingIdentifier.uuidString
            : (UIDevice.current.identifierForVendor?.uuidString ?? "")
        print("[DebugBadge] Identifier: \(identifier)")
    }

    func applicationWillResignActive(_ application: UIApplication) {
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
    }

    func applicationWillTerminate(_ application: UIApplication) {
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        return ApplicationDelegateProxy.shared.application(app, open: url, options: options)
    }

    func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        return ApplicationDelegateProxy.shared.application(application, continue: userActivity, restorationHandler: restorationHandler)
    }
}

// JS から window.webkit.messageHandlers.deviceInfo.postMessage({}) で呼ばれる
// ATT 許可時は IDFA、それ以外は identifierForVendor を返す
private final class DeviceInfoHandler: NSObject, WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let identifier = ATTrackingManager.trackingAuthorizationStatus == .authorized
            ? ASIdentifierManager.shared().advertisingIdentifier.uuidString
            : (UIDevice.current.identifierForVendor?.uuidString ?? "")
        let js = "window.__initDebugBadge__ && window.__initDebugBadge__('\(identifier)')"
        message.webView?.evaluateJavaScript(js, completionHandler: nil)
    }
}
