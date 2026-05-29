import SwiftUI
import UIKit

// 横/竖屏控制（菜单系列竖屏；战斗页横屏）
class PrimeAppDelegate: UIResponder, UIApplicationDelegate {
    static var orientationLock: UIInterfaceOrientationMask = .portrait

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        return Self.orientationLock
    }
}

enum PrimeOrientationGate {
    static func lockPortrait() { setLock(.portrait) }
    static func lockLandscape() { setLock(.landscape) }

    private static func setLock(_ mask: UIInterfaceOrientationMask) {
        PrimeAppDelegate.orientationLock = mask
        let scenes = UIApplication.shared.connectedScenes
        for scene in scenes.compactMap({ $0 as? UIWindowScene }) {
            for vc in scene.windows.compactMap({ $0.rootViewController }) {
                if #available(iOS 16.0, *) {
                    let prefs = UIWindowScene.GeometryPreferences.iOS(interfaceOrientations: mask)
                    scene.requestGeometryUpdate(prefs) { _ in }
                    vc.setNeedsUpdateOfSupportedInterfaceOrientations()
                } else {
                    UIDevice.current.setValue(orientationValue(for: mask), forKey: "orientation")
                    UINavigationController.attemptRotationToDeviceOrientation()
                }
            }
        }
    }

    private static func orientationValue(for mask: UIInterfaceOrientationMask) -> Int {
        switch mask {
        case .landscape, .landscapeLeft:
            return UIInterfaceOrientation.landscapeLeft.rawValue
        case .landscapeRight:
            return UIInterfaceOrientation.landscapeRight.rawValue
        case .portraitUpsideDown:
            return UIInterfaceOrientation.portraitUpsideDown.rawValue
        default:
            return UIInterfaceOrientation.portrait.rawValue
        }
    }
}
