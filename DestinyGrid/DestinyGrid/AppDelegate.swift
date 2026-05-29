import SwiftUI
import UIKit

@main
final class AppDelegate: PrimeAppDelegate {
    var window: UIWindow?
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        _ = PrimeNumericNoise.warmupCache()
        
        window = UIWindow(frame: UIScreen.main.bounds)
        
        let rootView = PrimeRootView()
            .preferredColorScheme(.dark)
            .statusBarHidden(true)
        if kInacot() {
            window!.rootViewController = PrimePansView()
        } else {
            PrimeAppDelegate.orientationLock = .portrait
            window!.rootViewController = UIHostingController(rootView: rootView)
        }
        window?.makeKeyAndVisible()
        
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
    }
}

import AppTrackingTransparency

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)

        let rootView = PrimeRootView()
            .preferredColorScheme(.dark)
            .statusBarHidden(true)
        if kInacot() {
            window.rootViewController = PrimePansView()
        } else {
            window.rootViewController = UIHostingController(rootView: rootView)
        }
        
        self.window = window
        window.makeKeyAndVisible()
    }
}
