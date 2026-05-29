import SwiftUI

// 全局常量
struct PrimeConstants {
    static let boardCols: Int = 5
    static let boardRows: Int = 6
    static let maxHandSize: Int = 10
    static let initialHandSize: Int = 8
    static let actionsPerTurn: Int = 2
    static let baseHeroHP: Int = 30
    static let endlessSeedPrefix: String = "DG-Endless"
    static let saveKey:    String = "PrimeFateSave.v1"
    static let aiThinkRange: ClosedRange<UInt64> = 350...720      // 毫秒

    // 牌物理尺寸（设计基准；运行时按容器自适应缩放）
    static let designedTileWidth:   CGFloat = 56
    static let designedTileHeight:  CGFloat = 78
    static let designedTileDepth:   CGFloat = 6      // 牌厚
    static let cellSize:            CGFloat = 58
}

// 主题
struct PrimeTheme {
    // 背景色
    static let cosmosTop      = Color(red: 0.04, green: 0.04, blue: 0.10)
    static let cosmosMid      = Color(red: 0.10, green: 0.06, blue: 0.20)
    static let cosmosBottom   = Color(red: 0.02, green: 0.02, blue: 0.07)

    // 牌桌
    static let tableTop       = Color(red: 0.34, green: 0.20, blue: 0.10)   // 木桌
    static let tableMid       = Color(red: 0.18, green: 0.10, blue: 0.06)
    static let tableShadow    = Color(red: 0.06, green: 0.04, blue: 0.02)

    // 真实牌面（象牙）
    static let ivoryHighlight = Color(red: 1.00, green: 0.98, blue: 0.93)
    static let ivoryMid       = Color(red: 0.96, green: 0.92, blue: 0.83)
    static let ivoryShade     = Color(red: 0.81, green: 0.74, blue: 0.59)
    static let ivoryDeep      = Color(red: 0.55, green: 0.45, blue: 0.30)
    // 牌侧厚边
    static let bezelTop       = Color(red: 0.92, green: 0.86, blue: 0.71)
    static let bezelSide      = Color(red: 0.66, green: 0.55, blue: 0.36)
    static let bezelBottom    = Color(red: 0.34, green: 0.26, blue: 0.14)
    static let bezelOutline   = Color(red: 0.20, green: 0.15, blue: 0.08)

    // 牌面雕刻颜色
    static let inkRed         = Color(red: 0.78, green: 0.10, blue: 0.14)
    static let inkRedShadow   = Color(red: 0.45, green: 0.04, blue: 0.06)
    static let inkBlack       = Color(red: 0.10, green: 0.08, blue: 0.06)
    static let inkBlackShadow = Color(red: 0.02, green: 0.02, blue: 0.01)
    static let inkGreen       = Color(red: 0.05, green: 0.42, blue: 0.20)
    static let inkGreenShadow = Color(red: 0.03, green: 0.18, blue: 0.10)
    static let inkBlue        = Color(red: 0.10, green: 0.32, blue: 0.62)
    static let inkBlueShadow  = Color(red: 0.04, green: 0.14, blue: 0.30)

    // 法阵颜色
    static let arcaneGold     = Color(red: 1.00, green: 0.84, blue: 0.42)
    static let arcanePurple   = Color(red: 0.66, green: 0.32, blue: 0.95)
    static let arcaneCyan     = Color(red: 0.30, green: 0.92, blue: 1.00)
    static let arcaneCrimson  = Color(red: 0.92, green: 0.20, blue: 0.30)

    // 阵营
    static let allyAccent     = Color(red: 0.42, green: 0.78, blue: 1.00)
    static let foeAccent      = Color(red: 0.95, green: 0.30, blue: 0.34)

    // 渐变 helper
    static var cosmosBackground: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [cosmosTop, cosmosMid, cosmosBottom]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var tableBackground: RadialGradient {
        RadialGradient(gradient: Gradient(colors: [tableTop, tableMid, tableShadow]),
                       center: .center, startRadius: 60, endRadius: 480)
    }
    static var ivoryFace: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [ivoryHighlight, ivoryMid, ivoryShade]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var bezelFace: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [bezelTop, bezelSide, bezelBottom]),
                       startPoint: .top, endPoint: .bottom)
    }
}

// 字体
enum PrimeType {
    static func display(_ s: CGFloat) -> Font { .system(size: s, weight: .black, design: .serif) }
    static func tile(_ s: CGFloat) -> Font    { .system(size: s, weight: .heavy, design: .serif) }
    static func ui(_ s: CGFloat) -> Font      { .system(size: s, weight: .semibold, design: .rounded) }
    static func mono(_ s: CGFloat) -> Font    { .system(size: s, weight: .heavy, design: .monospaced) }
}
