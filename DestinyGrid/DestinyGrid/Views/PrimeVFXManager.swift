import SwiftUI
import Combine

// 特效控制：粒子背景、屏震、命运之轮、烟花、敌人脉冲
final class PrimeVFXManager: ObservableObject {

    @Published var screenShakeTrigger: Int = 0     // 增加值即触发
    @Published var fireworkBurst: UUID? = nil
    @Published var phaseFlash: UUID? = nil
    @Published var bossPulse: Bool = false

    func shakeOnce() { screenShakeTrigger &+= 1 }
    func burstFirework() { fireworkBurst = UUID() }
    func flashPhase() { phaseFlash = UUID() }
}

// 屏震 modifier
struct PrimeShakeModifier: ViewModifier {
    let trigger: Int
    @State private var amount: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: amount)
            .onChange(of: trigger) { _ in
                for k in 0..<8 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + Double(k) * 0.05) {
                        withAnimation(.easeInOut(duration: 0.05)) {
                            amount = (k.isMultiple(of: 2) ? -1 : 1) * 6
                        }
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                    withAnimation(.easeOut(duration: 0.1)) { amount = 0 }
                }
            }
    }
}

extension View {
    func primeShake(trigger: Int) -> some View {
        modifier(PrimeShakeModifier(trigger: trigger))
    }
}

// 星空 / 命运之轮
struct PrimeCosmicBackground: View {
    @State private var wheelRotation: Double = 0
    @State private var wheelScale: CGFloat = 1

    var body: some View {
        ZStack {
            PrimeTheme.cosmosBackground.ignoresSafeArea()
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<140, id: \.self) { i in
                        Circle()
                            .fill(Color.white.opacity(0.35 + starBlink(i) * 0.35))
                            .frame(width: 0.7 + starBlink(i), height: 0.7 + starBlink(i))
                            .position(starPosition(i, in: geo.size))
                    }
                    wheel
                        .frame(width: 180, height: 180)
                        .scaleEffect(wheelScale)
                        .rotationEffect(.degrees(wheelRotation))
                        .position(x: geo.size.width * 0.78, y: geo.size.height * 0.20)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .onAppear {
            withAnimation(.linear(duration: 28).repeatForever(autoreverses: false)) {
                wheelRotation = 360
            }
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                wheelScale = 1.06
            }
        }
    }

    private var wheel: some View {
        ZStack {
            ForEach(0..<16, id: \.self) { i in
                Circle()
                    .stroke(PrimeTheme.arcaneGold.opacity(0.04 + Double(16 - i) / 16.0 * 0.18), lineWidth: 0.6)
                    .frame(width: 160 - CGFloat(i) * 5.2, height: 160 - CGFloat(i) * 5.2)
            }
            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .fill(PrimeTheme.arcaneGold.opacity(0.18))
                    .frame(width: 0.8, height: 80)
                    .offset(y: -40)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
        }
    }

    private func starPosition(_ index: Int, in size: CGSize) -> CGPoint {
        let seed = Double(index)
        let x = abs(sin(seed * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1) * Double(size.width)
        let y = abs(cos(seed * 78.233) * 43758.5453).truncatingRemainder(dividingBy: 1) * Double(size.height)
        return CGPoint(x: x, y: y)
    }

    private func starBlink(_ index: Int) -> Double {
        let seed = Double(index)
        return (sin(seed * 2.17) * 0.5 + 0.5) * 0.6
    }
}

// 法阵层（落牌时短暂出现）
struct PrimeRune: View {
    let color: Color
    @State private var rotate: Double = 0
    @State private var scale: CGFloat = 0.4

    var body: some View {
        ZStack {
            Circle().stroke(color, lineWidth: 1.4)
            Circle().stroke(color.opacity(0.5), lineWidth: 0.6)
                .scaleEffect(0.8)
            ForEach(0..<6, id: \.self) { i in
                Capsule()
                    .fill(color.opacity(0.6))
                    .frame(width: 3, height: 16)
                    .offset(y: -22)
                    .rotationEffect(.degrees(Double(i) * 60))
            }
        }
        .scaleEffect(scale)
        .rotationEffect(.degrees(rotate))
        .opacity(scale > 0.6 ? 1 - Double(scale - 0.6) * 1.4 : Double(scale))
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                scale = 1.6
                rotate = 240
            }
        }
    }
}

// 烟花层
struct PrimeFireworkLayer: View {
    let trigger: UUID?
    @State private var bursts: [Burst] = []

    struct Burst: Identifiable {
        let id = UUID()
        let center: CGPoint
        let palette: [Color]
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(bursts) { burst in
                    PrimeFireworkBurstView(burst: burst)
                }
            }
            .onChange(of: trigger) { _ in
                guard trigger != nil else { return }
                let burst = Burst(center: .init(x: geo.size.width / 2,
                                                y: geo.size.height * 0.4),
                                    palette: [PrimeTheme.arcaneGold,
                                              PrimeTheme.arcanePurple,
                                              PrimeTheme.arcaneCyan,
                                              PrimeTheme.arcaneCrimson])
                bursts.append(burst)
                if bursts.count > 4 { bursts.removeFirst() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
                    bursts.removeAll { $0.id == burst.id }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct PrimeFireworkBurstView: View {
    let burst: PrimeFireworkLayer.Burst
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack {
            ForEach(0..<32, id: \.self) { i in
                let angle = Double(i) / 32.0 * .pi * 2
                Circle()
                    .fill(burst.palette[i % burst.palette.count].opacity(Double(1 - progress)))
                    .frame(width: 5.2 * (1 - progress), height: 5.2 * (1 - progress))
                    .offset(x: cos(angle) * Double(progress) * 240,
                            y: sin(angle) * Double(progress) * 240 + Double(progress * progress) * 100)
            }
        }
        .position(burst.center)
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) { progress = 1 }
        }
    }
}
