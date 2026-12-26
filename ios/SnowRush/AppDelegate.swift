import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // 万一还有未捕获的 Objective-C 异常，记到系统日志与 Documents/last_crash.txt，便于定位
        NSSetUncaughtExceptionHandler { ex in
            let text = "name=\(ex.name.rawValue)\nreason=\(ex.reason ?? "")\n\(ex.callStackSymbols.joined(separator: "\n"))"
            NSLog("[SnowRush CRASH] %@", text)
            if let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                try? text.write(to: dir.appendingPathComponent("last_crash.txt"), atomically: true, encoding: .utf8)
            }
        }
        // 玩的时候不要自动锁屏
        application.isIdleTimerDisabled = true
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.backgroundColor = UIColor(red: 0.043, green: 0.071, blue: 0.125, alpha: 1)
        w.rootViewController = GameViewController()
        w.makeKeyAndVisible()
        window = w
        return true
    }
}