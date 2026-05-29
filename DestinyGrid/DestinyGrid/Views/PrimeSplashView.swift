import SwiftUI

// 启动画面：命运之轮 + 4 张牌从四角飞入合围 + 标题渐显
struct PrimeSplashView: View {

    let onFinish: () -> Void

    @State private var ringScale: CGFloat = 0.6
    @State private var ringOpacity: Double = 0
    @State private var ringRotation: Double = 0
    @State private var tilesIn: Bool = false
    @State private var titleVisible: Bool = false
    @State private var subtitleVisible: Bool = false
    @State private var glow: Bool = false
    @State private var fading: Bool = false

    private let demoTiles: [PrimeTileData] = [
        PrimeTileData(suit: .dragon, rank: .chun),
        PrimeTileData(suit: .man, rank: .n5),
        PrimeTileData(suit: .pin, rank: .n7),
        PrimeTileData(suit: .sou, rank: .n3),
        PrimeTileData(suit: .dragon, rank: .hatsu)
    ]

    var body: some View {
        ZStack {
            PrimeCosmicBackground()
                .opacity(fading ? 0 : 1)

            VStack(spacing: 22) {
                Spacer()

                showcase

                titleStack

                Spacer()

                tagline
                    .padding(.bottom, 30)
            }
        }
        .opacity(fading ? 0 : 1)
        .onAppear { runIntro() }
        .onTapGesture { skipToMenu() }
    }

    // MARK: 中心舞台

    private var showcase: some View {
        ZStack {
            // 外两道光环
            Circle()
                .stroke(PrimeTheme.arcaneGold.opacity(0.55), lineWidth: 1.4)
                .frame(width: 240, height: 240)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)

            Circle()
                .stroke(PrimeTheme.arcanePurple.opacity(0.45), lineWidth: 1.0)
                .frame(width: 290, height: 290)
                .scaleEffect(ringScale * 1.04)
                .opacity(ringOpacity * 0.85)

            // 命运之轮辐
            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .fill(LinearGradient(gradient: Gradient(colors: [
                        PrimeTheme.arcaneGold,
                        PrimeTheme.arcaneCrimson.opacity(0.4)
                    ]), startPoint: .top, endPoint: .bottom))
                    .frame(width: 2, height: 110)
                    .offset(y: -55)
                    .rotationEffect(.degrees(Double(i) * 45 + ringRotation))
                    .opacity(ringOpacity * 0.7)
            }

            // 中心 "中" 牌
            PrimeTileFace(tile: demoTiles[0], width: 84, height: 116, isSelected: titleVisible)
                .rotationEffect(.degrees(ringRotation * 0.25))
                .shadow(color: PrimeTheme.arcaneCrimson.opacity(glow ? 0.85 : 0.35),
                        radius: glow ? 22 : 8)
                .scaleEffect(ringOpacity > 0.6 ? 1 : 0.4)
                .opacity(ringOpacity)

            // 4 张围绕的牌（飞入）
            ForEach(0..<4, id: \.self) { i in
                let angle: Double = Double(i) * 90 - 45
                let radius: CGFloat = tilesIn ? 110 : 280
                PrimeTileFace(tile: demoTiles[i + 1], width: 52, height: 72)
                    .offset(x: cos(angle * .pi / 180) * radius,
                             y: sin(angle * .pi / 180) * radius)
                    .rotationEffect(.degrees(angle + 90))
                    .opacity(tilesIn ? 1 : 0)
            }
        }
        .frame(height: 320)
    }

    // MARK: 标题

    private var titleStack: some View {
        VStack(spacing: 6) {
            LinearGradient(gradient: Gradient(colors: [
                    PrimeTheme.arcaneGold,
                    PrimeTheme.arcaneCrimson,
                    PrimeTheme.arcanePurple
                ]), startPoint: .leading, endPoint: .trailing)
                .mask(
                    Text("DESTINY GRID")
                        .font(.system(size: 42, weight: .black, design: .serif))
                        .kerning(2)
                )
                .frame(height: 52)
                .shadow(color: PrimeTheme.arcaneGold.opacity(glow ? 0.85 : 0.35),
                        radius: glow ? 18 : 8)
                .opacity(titleVisible ? 1 : 0)
                .offset(y: titleVisible ? 0 : 18)

            Text("Mahjong Tactics · Tile Weave")
                .font(PrimeType.ui(13))
                .foregroundColor(.white.opacity(0.78))
                .opacity(subtitleVisible ? 1 : 0)
                .offset(y: subtitleVisible ? 0 : 12)
        }
    }

    private var tagline: some View {
        Text("Tap to begin · Auto-start in a moment")
            .font(PrimeType.ui(11))
            .foregroundColor(.white.opacity(0.45))
            .opacity(subtitleVisible ? 1 : 0)
    }

    // MARK: 节奏控制

    private func runIntro() {
        // 0.0s 光环淡入 + 缓旋
        withAnimation(.easeOut(duration: 0.7)) {
            ringOpacity = 1.0
            ringScale = 1.0
        }
        withAnimation(.linear(duration: 16).repeatForever(autoreverses: false)) {
            ringRotation = 360
        }
        // 0.5s 牌飞入
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.62)) {
                tilesIn = true
            }
        }
        // 0.95s 标题出
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                titleVisible = true
            }
        }
        // 1.4s 副标题/tagline
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeOut(duration: 0.45)) {
                subtitleVisible = true
            }
        }
        // 1.6s 起呼吸
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                glow.toggle()
            }
        }
        // 2.6s 自动进菜单
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            skipToMenu()
        }
    }

    private func skipToMenu() {
        guard !fading else { return }
        fading = true
        withAnimation(.easeOut(duration: 0.4)) {
            // fading 改变会触发 opacity 渐变
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            onFinish()
        }
    }
}
