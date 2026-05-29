import SwiftUI

// MARK: 真实感麻将牌面（主组件）
// 设计思路：分层叠加营造立体感
//   1. 落在桌面的接触阴影
//   2. 牌侧厚（右、下两条厚边露出）
//   3. 顶部高光斜面（让上沿有 0.5pt 反光）
//   4. 主面：象牙色多层渐变
//   5. 木纹/年轮噪点 (低透明度细线)
//   6. 雕刻字：先描凹陷暗影，再画主色字 + 上沿高光线
//   7. 全外描边 + 圆角
//   8. 可选霓虹光晕（拖拽/选中）
struct PrimeTileFace: View {

    let tile: PrimeTileData
    var width:  CGFloat = PrimeConstants.designedTileWidth
    var height: CGFloat = PrimeConstants.designedTileHeight
    var depth:  CGFloat = PrimeConstants.designedTileDepth
    var isLifted: Bool = false      // 抬起（拖拽）
    var isSelected: Bool = false
    var isLegal: Bool? = nil        // 拖拽到棋盘时：true=绿光，false=红光，nil=不显示

    // 内部用：3D 倾斜（用于摸牌动画外露的弧形手牌）
    var tilt: Angle = .zero

    var body: some View {
        // 接触阴影范围按是否抬起调整
        let shadowOffset: CGFloat = isLifted ? 12 : 4
        let shadowRadius: CGFloat = isLifted ? 14 : 5
        let glow: Color? = {
            if let isLegal = isLegal {
                return isLegal ? Color.green.opacity(0.7) : Color.red.opacity(0.7)
            }
            if isSelected { return PrimeTheme.arcaneGold.opacity(0.7) }
            return nil
        }()

        ZStack {
            // 接触阴影
            RoundedRectangle(cornerRadius: cornerRadius + 1)
                .fill(Color.black.opacity(0.55))
                .frame(width: width * 0.92, height: height * 0.18)
                .blur(radius: shadowRadius)
                .offset(y: height * 0.5 + shadowOffset)

            tileBody
                .rotation3DEffect(tilt, axis: (x: 1, y: 0, z: 0), perspective: 0.55)
        }
        .frame(width: width, height: height)
        .overlay(
            Group {
                if let glow = glow {
                    RoundedRectangle(cornerRadius: cornerRadius + 1)
                        .stroke(glow, lineWidth: 2.6)
                        .shadow(color: glow, radius: 10)
                        .frame(width: width + 4, height: height + 4)
                }
            }
        )
        .scaleEffect(isLifted ? 1.06 : 1.0)
        .animation(.spring(response: 0.32, dampingFraction: 0.72))
    }

    // MARK: 主体（侧厚 + 主面）
    private var tileBody: some View {
        ZStack {
            // 侧厚 — 用一个稍大的圆角矩形向右下偏移，造出 3D 厚度
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(PrimeTheme.bezelFace)
                .frame(width: width, height: height)
                .offset(x: depth * 0.32, y: depth * 0.42)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(PrimeTheme.bezelOutline, lineWidth: 0.8)
                        .frame(width: width, height: height)
                        .offset(x: depth * 0.32, y: depth * 0.42)
                )

            // 主面
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(PrimeTheme.ivoryFace)
                .frame(width: width, height: height)
                .overlay(woodGrain.clipShape(RoundedRectangle(cornerRadius: cornerRadius)))
                .overlay(faceContent)
                .overlay(topBevel)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(PrimeTheme.ivoryDeep.opacity(0.65), lineWidth: 0.7)
                )
                .shadow(color: .black.opacity(0.18), radius: 0.6, x: 0.4, y: 0.4)
        }
    }

    private var cornerRadius: CGFloat { width * 0.12 }

    // MARK: 顶部高光斜面（让上沿一道反光）
    private var topBevel: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(LinearGradient(gradient: Gradient(colors: [
                Color.white.opacity(0.88),
                Color.white.opacity(0.10),
                Color.white.opacity(0.0)
            ]), startPoint: .top, endPoint: .bottom))
            .frame(height: height * 0.18)
            .frame(maxHeight: .infinity, alignment: .top)
            .blendMode(.plusLighter)
            .opacity(0.55)
    }

    // MARK: 木纹/年轮噪点
    private var woodGrain: some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let seed = Double(i) * 1.27
                let yFrac = Double(i) / 14.0 + sin(seed * 3.7) * 0.012
                let alpha = 0.04 + (sin(seed * 1.9) * 0.5 + 0.5) * 0.05
                Rectangle()
                    .fill(PrimeTheme.ivoryDeep.opacity(alpha))
                    .frame(height: 0.35)
                    .offset(y: height * (CGFloat(yFrac) - 0.5))
                    .rotationEffect(.degrees(sin(seed * 2.4) * 0.8))
            }
            RadialGradient(gradient: Gradient(colors: [Color.clear, PrimeTheme.ivoryDeep.opacity(0.15)]),
                           center: .topLeading,
                           startRadius: width * 0.4,
                           endRadius: width * 0.9)
        }
    }

    // MARK: 牌面内容（按花色派发）
    @ViewBuilder
    private var faceContent: some View {
        switch tile.suit {
        case .man:    PrimeManFace(tile: tile, width: width, height: height)
        case .sou:    PrimeSouFace(tile: tile, width: width, height: height)
        case .pin:    PrimePinFace(tile: tile, width: width, height: height)
        case .wind:   PrimeWindFace(tile: tile, width: width, height: height)
        case .dragon: PrimeDragonFace(tile: tile, width: width, height: height)
        }
    }
}

// MARK: 雕刻字 — 双层（凹陷阴影 + 主色 + 顶高光）
struct PrimeEngravedText: View {
    let text: String
    let color: Color
    let shadow: Color
    let size: CGFloat
    var design: Font.Design = .serif

    var body: some View {
        ZStack {
            // 暗面（向右下偏移 0.8pt 营造凹陷感）
            Text(text)
                .font(.system(size: size, weight: .black, design: design))
                .foregroundColor(shadow.opacity(0.95))
                .offset(x: 0.8, y: 0.8)
                .blur(radius: 0.3)
            // 主色
            Text(text)
                .font(.system(size: size, weight: .black, design: design))
                .foregroundColor(color)
            // 高光（顶端 0.4pt 浅色提亮）
            Text(text)
                .font(.system(size: size, weight: .black, design: design))
                .foregroundColor(Color.white.opacity(0.35))
                .offset(x: -0.3, y: -0.5)
                .blendMode(.plusLighter)
                .mask(
                    Text(text)
                        .font(.system(size: size, weight: .black, design: design))
                )
        }
    }
}

// MARK: 万 (Wan)
struct PrimeManFace: View {
    let tile: PrimeTileData
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        VStack(spacing: 0) {
            PrimeEngravedText(text: tile.displayKanji,
                              color: PrimeTheme.inkRed,
                              shadow: PrimeTheme.inkRedShadow,
                              size: width * 0.40)
                .padding(.top, height * 0.06)
            Spacer(minLength: 0)
            PrimeEngravedText(text: "萬",
                              color: PrimeTheme.inkBlack,
                              shadow: PrimeTheme.inkBlackShadow,
                              size: width * 0.36)
                .padding(.bottom, height * 0.08)
        }
        .frame(width: width, height: height)
    }
}

// MARK: 索 (Sou)
struct PrimeSouFace: View {
    let tile: PrimeTileData
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        let n = tile.rank.numeric ?? 0
        ZStack {
            if n == 1 {
                // 1 索：彩雀（带阴影）
                PrimeSouSparrow()
                    .fill(LinearGradient(gradient: Gradient(colors: [
                        PrimeTheme.inkGreen, PrimeTheme.inkBlue, PrimeTheme.inkRed
                    ]), startPoint: .top, endPoint: .bottom))
                    .frame(width: width * 0.62, height: height * 0.66)
                    .shadow(color: .black.opacity(0.4), radius: 0.6, x: 0.6, y: 0.6)
            } else {
                PrimeBambooLattice(count: n)
                    .frame(width: width * 0.78, height: height * 0.84)
            }
        }
    }
}

// MARK: 筒 (Pin) — 多个嵌套圆 + 高光
struct PrimePinFace: View {
    let tile: PrimeTileData
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        let n = tile.rank.numeric ?? 0
        PrimePinCluster(count: n)
            .frame(width: width * 0.82, height: height * 0.86)
    }
}

// MARK: 风 (Wind)
struct PrimeWindFace: View {
    let tile: PrimeTileData
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        ZStack {
            // 双层方框作为装饰
            RoundedRectangle(cornerRadius: 3)
                .stroke(PrimeTheme.inkBlack.opacity(0.25), lineWidth: 0.8)
                .padding(width * 0.10)
            PrimeEngravedText(text: tile.displayKanji,
                              color: PrimeTheme.inkBlack,
                              shadow: PrimeTheme.inkBlackShadow,
                              size: width * 0.62)
        }
    }
}

// MARK: 三元
struct PrimeDragonFace: View {
    let tile: PrimeTileData
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        switch tile.rank {
        case .haku:
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(PrimeTheme.inkBlue, lineWidth: 1.6)
                    .padding(width * 0.18)
                RoundedRectangle(cornerRadius: 6)
                    .stroke(PrimeTheme.inkBlue.opacity(0.35), lineWidth: 0.6)
                    .padding(width * 0.10)
            }
        case .hatsu:
            PrimeEngravedText(text: "發",
                              color: PrimeTheme.inkGreen,
                              shadow: PrimeTheme.inkGreenShadow,
                              size: width * 0.62)
        case .chun:
            PrimeEngravedText(text: "中",
                              color: PrimeTheme.inkRed,
                              shadow: PrimeTheme.inkRedShadow,
                              size: width * 0.62)
        default:
            EmptyView()
        }
    }
}

// MARK: 1 索的鸟形（飞燕）
struct PrimeSouSparrow: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // 身躯
        p.addEllipse(in: CGRect(x: rect.minX + w * 0.30, y: rect.minY + h * 0.40,
                                width: w * 0.40, height: h * 0.34))
        // 头
        p.addEllipse(in: CGRect(x: rect.minX + w * 0.52, y: rect.minY + h * 0.20,
                                width: w * 0.18, height: h * 0.18))
        // 上翘的尾
        p.move(to: CGPoint(x: rect.minX + w * 0.30, y: rect.minY + h * 0.50))
        p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.05, y: rect.minY + h * 0.20),
                       control: CGPoint(x: rect.minX + w * 0.10, y: rect.minY + h * 0.50))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.16, y: rect.minY + h * 0.34))
        p.closeSubpath()
        // 翼
        p.addEllipse(in: CGRect(x: rect.minX + w * 0.40, y: rect.minY + h * 0.45,
                                width: w * 0.22, height: h * 0.16))
        // 嘴
        p.move(to: CGPoint(x: rect.minX + w * 0.70, y: rect.minY + h * 0.28))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.85, y: rect.minY + h * 0.30))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.70, y: rect.minY + h * 0.32))
        p.closeSubpath()
        // 脚
        p.move(to: CGPoint(x: rect.minX + w * 0.42, y: rect.minY + h * 0.74))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.40, y: rect.minY + h * 0.92))
        p.move(to: CGPoint(x: rect.minX + w * 0.55, y: rect.minY + h * 0.74))
        p.addLine(to: CGPoint(x: rect.minX + w * 0.57, y: rect.minY + h * 0.92))
        return p
    }
}

// MARK: 索 的竹节阵列
struct PrimeBambooLattice: View {
    let count: Int

    var body: some View {
        GeometryReader { geo in
            let cols = (count <= 4) ? 2 : 3
            let rows = Int(ceil(Double(count) / Double(cols)))
            let cellW = geo.size.width / CGFloat(cols)
            let cellH = geo.size.height / CGFloat(rows)
            let stickW = cellW * 0.34
            let stickH = cellH * 0.78

            ForEach(0..<count, id: \.self) { i in
                let col = i % cols
                let row = i / cols
                PrimeBambooNode()
                    .fill(LinearGradient(gradient: Gradient(colors: [
                        PrimeTheme.inkGreen,
                        Color(red: 0.04, green: 0.26, blue: 0.13)
                    ]), startPoint: .top, endPoint: .bottom))
                    .frame(width: stickW, height: stickH)
                    .overlay(
                        PrimeBambooNode()
                            .stroke(Color.white.opacity(0.18), lineWidth: 0.4)
                            .frame(width: stickW, height: stickH)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 0.5, x: 0.4, y: 0.6)
                    .position(x: (CGFloat(col) + 0.5) * cellW,
                              y: (CGFloat(row) + 0.5) * cellH)
            }
        }
    }
}

struct PrimeBambooNode: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.width / 2
        p.addRoundedRect(in: rect, cornerSize: CGSize(width: r, height: r))
        let segs = 3
        for i in 1..<segs {
            let y = rect.minY + rect.height * CGFloat(i) / CGFloat(segs)
            p.move(to: .init(x: rect.minX + r * 0.4, y: y))
            p.addLine(to: .init(x: rect.maxX - r * 0.4, y: y))
        }
        return p
    }
}

// MARK: 筒 的圆点群
struct PrimePinCluster: View {
    let count: Int

    var body: some View {
        GeometryReader { geo in
            let pts = Self.positions(count: count, in: geo.size)
            ForEach(pts.indices, id: \.self) { i in
                pinDot(index: i)
                    .frame(width: geo.size.width * 0.22,
                           height: geo.size.width * 0.22)
                    .position(pts[i])
            }
        }
    }

    @ViewBuilder
    private func pinDot(index: Int) -> some View {
        let palettes: [[Color]] = [
            [PrimeTheme.inkRed,   Color(red: 0.40, green: 0.04, blue: 0.06)],
            [PrimeTheme.inkBlue,  Color(red: 0.04, green: 0.16, blue: 0.40)],
            [PrimeTheme.inkGreen, Color(red: 0.02, green: 0.20, blue: 0.10)]
        ]
        let p = palettes[index % palettes.count]
        ZStack {
            Circle()
                .fill(RadialGradient(gradient: Gradient(colors: p),
                                     center: .topLeading,
                                     startRadius: 1, endRadius: 14))
            Circle()
                .stroke(Color.white.opacity(0.55), lineWidth: 0.8)
            Circle()
                .fill(Color.white.opacity(0.35))
                .scaleEffect(0.42)
                .offset(x: -3, y: -3)
            Circle()
                .stroke(Color.black.opacity(0.4), lineWidth: 0.4)
        }
        .shadow(color: .black.opacity(0.42), radius: 0.4, x: 0.4, y: 0.4)
    }

    private static func positions(count: Int, in s: CGSize) -> [CGPoint] {
        let w = s.width, h = s.height
        switch count {
        case 1: return [.init(x: w/2, y: h/2)]
        case 2: return [.init(x: w/2, y: h*0.30), .init(x: w/2, y: h*0.70)]
        case 3: return [.init(x: w*0.25, y: h*0.25),
                        .init(x: w/2, y: h/2),
                        .init(x: w*0.75, y: h*0.75)]
        case 4: return [.init(x: w*0.30, y: h*0.30), .init(x: w*0.70, y: h*0.30),
                        .init(x: w*0.30, y: h*0.70), .init(x: w*0.70, y: h*0.70)]
        case 5: return [.init(x: w*0.28, y: h*0.28), .init(x: w*0.72, y: h*0.28),
                        .init(x: w/2, y: h/2),
                        .init(x: w*0.28, y: h*0.72), .init(x: w*0.72, y: h*0.72)]
        case 6: return [.init(x: w*0.28, y: h*0.18), .init(x: w*0.72, y: h*0.18),
                        .init(x: w*0.28, y: h*0.50), .init(x: w*0.72, y: h*0.50),
                        .init(x: w*0.28, y: h*0.82), .init(x: w*0.72, y: h*0.82)]
        case 7: return [.init(x: w*0.22, y: h*0.18), .init(x: w*0.50, y: h*0.18), .init(x: w*0.78, y: h*0.18),
                        .init(x: w*0.34, y: h*0.50), .init(x: w*0.66, y: h*0.50),
                        .init(x: w*0.30, y: h*0.82), .init(x: w*0.70, y: h*0.82)]
        case 8: return [.init(x: w*0.22, y: h*0.18), .init(x: w*0.78, y: h*0.18),
                        .init(x: w*0.22, y: h*0.42), .init(x: w*0.78, y: h*0.42),
                        .init(x: w*0.22, y: h*0.62), .init(x: w*0.78, y: h*0.62),
                        .init(x: w*0.22, y: h*0.86), .init(x: w*0.78, y: h*0.86)]
        case 9: return [.init(x: w*0.22, y: h*0.20), .init(x: w*0.50, y: h*0.20), .init(x: w*0.78, y: h*0.20),
                        .init(x: w*0.22, y: h*0.50), .init(x: w*0.50, y: h*0.50), .init(x: w*0.78, y: h*0.50),
                        .init(x: w*0.22, y: h*0.80), .init(x: w*0.50, y: h*0.80), .init(x: w*0.78, y: h*0.80)]
        default: return []
        }
    }
}

// MARK: 牌背（用于敌人/牌库剪影）
struct PrimeTileBack: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.12)
                .fill(PrimeTheme.bezelFace)
                .frame(width: width, height: height)
                .offset(x: 1.5, y: 2)
            RoundedRectangle(cornerRadius: width * 0.12)
                .fill(LinearGradient(gradient: Gradient(colors: [
                    Color(red: 0.18, green: 0.08, blue: 0.30),
                    Color(red: 0.04, green: 0.02, blue: 0.10)
                ]), startPoint: .top, endPoint: .bottom))
                .overlay(
                    PrimeBackPattern()
                        .stroke(PrimeTheme.arcaneGold.opacity(0.18), lineWidth: 0.6)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: width * 0.12)
                        .stroke(PrimeTheme.arcaneGold.opacity(0.5), lineWidth: 0.8)
                )
                .frame(width: width, height: height)
        }
    }
}

struct PrimeBackPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r1 = min(rect.width, rect.height) * 0.36
        let r2 = r1 * 0.65
        let r3 = r1 * 0.32
        for r in [r1, r2, r3] {
            p.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        }
        // 八芒星
        for i in 0..<8 {
            let a = Double(i) / 8.0 * .pi * 2
            let dx = CGFloat(cos(a)) * r1
            let dy = CGFloat(sin(a)) * r1
            p.move(to: .init(x: cx, y: cy))
            p.addLine(to: .init(x: cx + dx, y: cy + dy))
        }
        return p
    }
}
