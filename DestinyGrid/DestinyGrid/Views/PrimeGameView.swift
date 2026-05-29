import SwiftUI

// 棋盘 — 用 PreferenceKey 收集每个格子的 frame，便于命中拖拽位置
struct PrimeBoardView: View {
    @ObservedObject var engine: PrimeFateEngine
    let cellSize: CGFloat
    let onDropAt: (PrimeGridPos) -> Void
    @Binding var hoveredCell: PrimeGridPos?

    var body: some View {
        let cols = engine.currentStage.cols
        let rows = engine.currentStage.rows
        ZStack {
            // 桌面底色
            RoundedRectangle(cornerRadius: 18)
                .fill(PrimeTheme.tableBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(PrimeTheme.bezelBottom.opacity(0.7), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.6), radius: 14)

            // 格子
            VStack(spacing: 4) {
                ForEach(0..<rows, id: \.self) { r in
                    HStack(spacing: 4) {
                        ForEach(0..<cols, id: \.self) { c in
                            cellView(col: c, row: r)
                        }
                    }
                }
            }
            .padding(8)

            // 单位
            ForEach(Array(engine.unitsOnGrid.values), id: \.id) { unit in
                let p = unit.pos
                PrimeUnitNode(unit: unit, size: cellSize * 0.7)
                    .position(positionFor(col: p.col, row: p.row, cols: cols, rows: rows))
            }

            // 英雄
            heroView(cols: cols, rows: rows)
        }
        .frame(width: CGFloat(cols) * (cellSize + 4) + 16,
                height: CGFloat(rows) * (cellSize + 4) + 16)
    }

    private func cellView(col: Int, row: Int) -> some View {
        let pos = PrimeGridPos(col: col, row: row)
        let placed = engine.tilesOnGrid[pos]
        let isLegal = engine.legalCells.contains(pos)
        let isDragging = engine.draggingTile != nil
        let isHovered = hoveredCell == pos
        return ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(gradient: Gradient(colors: [
                    Color(red: 0.42, green: 0.30, blue: 0.18),
                    Color(red: 0.20, green: 0.13, blue: 0.06)
                ]), startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(PrimeTheme.bezelBottom, lineWidth: 0.8)
                )
            // 拖拽指示
            if isDragging && isLegal {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isHovered ? PrimeTheme.arcaneGold : Color.green.opacity(0.7),
                            lineWidth: isHovered ? 2.4 : 1.4)
                    .shadow(color: isHovered ? PrimeTheme.arcaneGold : Color.green,
                            radius: isHovered ? 8 : 0)
            } else if isDragging && !isLegal && placed != nil {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.red.opacity(0.6), lineWidth: 1.2)
            }
            // 已放置的牌
            if let placed = placed {
                PrimeTileFace(tile: placed,
                              width: cellSize * 0.78,
                              height: cellSize * 0.95)
            }
        }
        .frame(width: cellSize, height: cellSize)
    }

    private func positionFor(col: Int, row: Int, cols: Int, rows: Int) -> CGPoint {
        let totalW = CGFloat(cols) * (cellSize + 4) + 16
        let totalH = CGFloat(rows) * (cellSize + 4) + 16
        let originX = -totalW / 2 + 8 + cellSize / 2
        let originY = -totalH / 2 + 8 + cellSize / 2
        return CGPoint(x: originX + CGFloat(col) * (cellSize + 4) + totalW / 2,
                        y: originY + CGFloat(row) * (cellSize + 4) + totalH / 2)
    }

    private func heroView(cols: Int, rows: Int) -> some View {
        ZStack {
            Circle()
                .fill(LinearGradient(gradient: Gradient(colors: [
                    PrimeTheme.allyAccent, Color(red: 0.10, green: 0.30, blue: 0.62)
                ]), startPoint: .top, endPoint: .bottom))
                .frame(width: cellSize * 0.7, height: cellSize * 0.7)
                .overlay(
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: cellSize * 0.34, weight: .black))
                        .foregroundColor(.white)
                )
                .shadow(color: PrimeTheme.allyAccent.opacity(0.6), radius: 10)
        }
        .position(positionFor(col: engine.heroPos.col, row: engine.heroPos.row, cols: cols, rows: rows))
    }
}

// 单位渲染：根据原型出现不同造型
struct PrimeUnitNode: View {
    let unit: PrimeUnitEntity
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(unit.faction == .ally
                      ? LinearGradient(gradient: Gradient(colors: [PrimeTheme.allyAccent, .blue]),
                                       startPoint: .top, endPoint: .bottom)
                      : LinearGradient(gradient: Gradient(colors: [PrimeTheme.foeAccent, .red.opacity(0.6)]),
                                       startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)
                .overlay(
                    Circle().stroke(.white.opacity(0.6), lineWidth: 1)
                )
                .shadow(color: (unit.faction == .ally ? PrimeTheme.allyAccent : PrimeTheme.foeAccent).opacity(0.6),
                        radius: 6)
            Image(systemName: iconName)
                .font(.system(size: size * 0.42, weight: .black))
                .foregroundColor(.white)
            // HP 条
            VStack {
                Spacer()
                HStack(spacing: 1) {
                    let segs = max(1, unit.maxHP)
                    let live = max(0, unit.hp)
                    ForEach(0..<min(segs, 6), id: \.self) { i in
                        Capsule()
                            .fill(i < (live * min(segs, 6) / segs)
                                  ? Color.green : Color.gray.opacity(0.4))
                            .frame(width: size * 0.10, height: 3)
                    }
                }
                .padding(.bottom, 2)
            }
            if unit.isStunned > 0 {
                Image(systemName: "z.circle.fill")
                    .font(.system(size: size * 0.30))
                    .foregroundColor(PrimeTheme.arcaneGold)
                    .offset(x: size * 0.30, y: -size * 0.30)
            }
        }
    }

    private var iconName: String {
        switch unit.archetype {
        case .footSoldier:    return "figure.walk"
        case .cavalry:        return "figure.run"
        case .warMachine:     return "shield.lefthalf.filled"
        case .archer:         return "arrow.up.right"
        case .ballista:       return "scope"
        case .dragonSinger:   return "flame.fill"
        case .enemyConscript: return "figure.stand"
        case .enemyOgre:      return "exclamationmark.triangle.fill"
        case .enemyArchfiend: return "skull.fill"
        case .spellbinder:    return "wand.and.stars"
        }
    }
}

// 手牌弧形列
struct PrimeHandStrip: View {
    @ObservedObject var engine: PrimeFateEngine
    let onTilePicked: (PrimeTileData, CGPoint) -> Void
    let onTileDropped: (PrimeTileData, CGPoint) -> Void
    let onTileDragChanged: (PrimeTileData, CGPoint) -> Void

    @State private var draggingID: UUID? = nil
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let count = max(1, engine.hand.count)
            let designedTileW: CGFloat = 56
            let gap: CGFloat = 4
            let avail = geo.size.width - 16
            let perTile = (avail - gap * CGFloat(count - 1)) / CGFloat(count)
            let tileW = max(36, min(designedTileW, perTile))
            let tileH = tileW * (78.0 / 56.0)
            let center = CGFloat(count - 1) / 2

            HStack(spacing: gap) {
                ForEach(Array(engine.hand.enumerated()), id: \.element.id) { idx, tile in
                    let dx = CGFloat(idx) - center
                    PrimeTileFace(tile: tile,
                                  width: tileW, height: tileH,
                                  isLifted: draggingID == tile.id)
                        .rotationEffect(.degrees(Double(dx) * 1.6))
                        .offset(y: abs(dx) * 0.6)
                        .offset(draggingID == tile.id ? dragOffset : .zero)
                        .zIndex(draggingID == tile.id ? 100 : Double(idx))
                        .gesture(
                            DragGesture(minimumDistance: 4, coordinateSpace: .global)
                                .onChanged { g in
                                    if draggingID == nil {
                                        draggingID = tile.id
                                        engine.beginDragging(tile)
                                        onTilePicked(tile, g.location)
                                    }
                                    dragOffset = g.translation
                                    onTileDragChanged(tile, g.location)
                                }
                                .onEnded { g in
                                    onTileDropped(tile, g.location)
                                    draggingID = nil
                                    dragOffset = .zero
                                    engine.endDragging()
                                }
                        )
                }
            }
            .frame(width: geo.size.width, alignment: .center)
        }
        .frame(height: 96)
    }
}

// HUD：英雄 HP、回合、动作
struct PrimeHUDBar: View {
    @ObservedObject var engine: PrimeFateEngine
    let onEndTurn: () -> Void
    let onExit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onExit) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.white.opacity(0.85))
            }
            .buttonStyle(.plain)

            heroPanel
            Spacer()
            turnPanel
            Spacer()
            actionsPanel

            Button(action: onEndTurn) {
                Text("End Turn")
                    .font(PrimeType.ui(13))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(
                        Capsule().fill(LinearGradient(gradient: Gradient(colors: [
                            PrimeTheme.arcaneCrimson,
                            PrimeTheme.arcanePurple
                        ]), startPoint: .leading, endPoint: .trailing))
                    )
                    .shadow(color: PrimeTheme.arcaneCrimson.opacity(0.5), radius: 8)
            }
            .buttonStyle(.plain)
            .disabled(engine.phase != .playerAction)
        }
    }

    private var heroPanel: some View {
        HStack(spacing: 6) {
            Image(systemName: "heart.fill").foregroundColor(.red)
            Text("\(engine.heroHP) / \(PrimeConstants.baseHeroHP)")
                .font(PrimeType.ui(13))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(.black.opacity(0.4)))
    }

    private var turnPanel: some View {
        VStack(spacing: 0) {
            Text("Turn \(engine.turnNumber)")
                .font(PrimeType.ui(12))
                .foregroundColor(.white)
            Text(engine.status)
                .font(PrimeType.ui(10))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(1)
        }
    }

    private var actionsPanel: some View {
        HStack(spacing: 4) {
            ForEach(0..<PrimeConstants.actionsPerTurn, id: \.self) { i in
                Image(systemName: i < engine.actionsLeft ? "circle.fill" : "circle")
                    .font(.system(size: 12))
                    .foregroundColor(PrimeTheme.arcaneGold)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(.black.opacity(0.4)))
    }
}

// 牌局结果遮罩
struct PrimeOutcomeOverlay: View {
    let isWin: Bool
    let finishers: [PrimeFinisher]
    let shardsEarned: Int
    let onContinue: () -> Void

    @State private var fxTrigger: UUID?

    var body: some View {
        ZStack {
            (isWin ? PrimeTheme.arcaneGold : Color.black).opacity(0.55)
                .ignoresSafeArea()
            if isWin {
                PrimeFireworkLayer(trigger: fxTrigger)
            }
            VStack(spacing: 14) {
                Text(isWin ? "FATE FORGED" : "THREAD SEVERED")
                    .font(PrimeType.display(34))
                    .foregroundColor(.white)
                    .shadow(color: isWin ? PrimeTheme.arcaneGold : .red, radius: 14)

                if isWin {
                    Text("+\(shardsEarned) Fate Shards")
                        .font(PrimeType.ui(14))
                        .foregroundColor(PrimeTheme.arcaneGold)
                }

                if !finishers.isEmpty {
                    VStack(spacing: 4) {
                        Text("Finishers Triggered").font(PrimeType.ui(12)).foregroundColor(.white.opacity(0.7))
                        ForEach(finishers) { f in
                            Text("• \(f.title)")
                                .font(PrimeType.ui(12))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.10))
                    )
                }

                Button(action: onContinue) {
                    Text("Continue")
                        .font(PrimeType.ui(15)).foregroundColor(.white)
                        .padding(.horizontal, 24).padding(.vertical, 10)
                        .background(Capsule().fill(LinearGradient(gradient: Gradient(colors: [
                            PrimeTheme.arcaneCrimson, PrimeTheme.arcanePurple
                        ]), startPoint: .leading, endPoint: .trailing)))
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear { if isWin { fxTrigger = UUID() } }
    }
}

// 战斗主视图
struct PrimeGameView: View {
    @ObservedObject var engine: PrimeFateEngine
    @ObservedObject var save: PrimeSaveManager
    @StateObject private var vfx = PrimeVFXManager()
    let onExit: () -> Void

    @State private var hoveredCell: PrimeGridPos?
    @State private var cellFrames: [PrimeGridPos: CGRect] = [:]
    @State private var boardFrame: CGRect = .zero
    @State private var lastFinisher: PrimeFinisher?
    @State private var runeAt: PrimeGridPos?
    @State private var runeColor: Color = PrimeTheme.arcaneGold
    @State private var runeKey: UUID = UUID()
    @State private var showOutcome: Bool = false

    var body: some View {
        ZStack {
            PrimeCosmicBackground()

            GeometryReader { geo in
                let h = geo.size.height
                let cellSize = max(40, min(60, (h - 220) / CGFloat(engine.currentStage.rows)))
                VStack(spacing: 8) {
                    PrimeHUDBar(engine: engine, onEndTurn: { engine.endPlayerTurn() }, onExit: onExit)
                        .padding(.horizontal, 12).padding(.top, 6)

                    Spacer(minLength: 0)

                    PrimeBoardView(engine: engine,
                                   cellSize: cellSize,
                                   onDropAt: { _ in },
                                   hoveredCell: $hoveredCell)
                        .background(
                            GeometryReader { g in
                                Color.clear.onAppear {
                                    boardFrame = g.frame(in: .global)
                                    rebuildCellFrames(cellSize: cellSize)
                                }
                                .onChange(of: g.size) { _ in
                                    boardFrame = g.frame(in: .global)
                                    rebuildCellFrames(cellSize: cellSize)
                                }
                            }
                        )
                        .overlay(
                            Group {
                                if let pos = runeAt, let rect = cellFrames[pos] {
                                    PrimeRune(color: runeColor)
                                        .id(runeKey)
                                        .frame(width: rect.width, height: rect.height)
                                        .position(x: rect.midX - boardFrame.minX,
                                                  y: rect.midY - boardFrame.minY)
                                        .allowsHitTesting(false)
                                }
                            }
                        )

                    Spacer(minLength: 0)

                    PrimeHandStrip(engine: engine,
                                   onTilePicked: { _, _ in },
                                   onTileDropped: { tile, loc in
                        if let pos = locateCell(at: loc) {
                            let success = engine.placeTile(tile, at: pos)
                            if success {
                                triggerRune(at: pos, for: tile)
                                vfx.shakeOnce()
                            }
                        }
                    }, onTileDragChanged: { _, loc in
                        hoveredCell = locateCell(at: loc)
                    })
                    .padding(.bottom, 10)
                }
            }
            .primeShake(trigger: vfx.screenShakeTrigger)

            if showOutcome {
                PrimeOutcomeOverlay(
                    isWin: engine.phase == .stageWin,
                    finishers: engine.triggeredFinishers,
                    shardsEarned: engine.currentStage.rewardShards,
                    onContinue: {
                        if engine.phase == .stageWin {
                            save.recordVictory(stage: engine.currentStage,
                                                shardsEarned: engine.currentStage.rewardShards,
                                                finishers: engine.triggeredFinishers.count)
                        } else {
                            save.recordDefeat()
                        }
                        onExit()
                    }
                )
            }
        }
        .onChange(of: engine.phase) { new in
            if new == .stageWin || new == .stageLose {
                showOutcome = true
                if new == .stageWin { vfx.burstFirework() }
            }
        }
        .onAppear {
            PrimeOrientationGate.lockLandscape()
        }
        .onDisappear {
            PrimeOrientationGate.lockPortrait()
        }
    }

    private func locateCell(at loc: CGPoint) -> PrimeGridPos? {
        for (pos, rect) in cellFrames where rect.contains(loc) {
            return pos
        }
        return nil
    }

    private func rebuildCellFrames(cellSize: CGFloat) {
        // 重建相对于 board origin 的 rect — 简单方法：按位置算
        var dict: [PrimeGridPos: CGRect] = [:]
        let cols = engine.currentStage.cols
        let rows = engine.currentStage.rows
        let totalW = CGFloat(cols) * (cellSize + 4) + 16
        let totalH = CGFloat(rows) * (cellSize + 4) + 16
        let originX = boardFrame.midX - totalW / 2 + 8
        let originY = boardFrame.midY - totalH / 2 + 8
        for r in 0..<rows {
            for c in 0..<cols {
                let x = originX + CGFloat(c) * (cellSize + 4)
                let y = originY + CGFloat(r) * (cellSize + 4)
                dict[PrimeGridPos(col: c, row: r)] = CGRect(x: x, y: y,
                                                             width: cellSize, height: cellSize)
            }
        }
        cellFrames = dict
    }

    private func triggerRune(at pos: PrimeGridPos, for tile: PrimeTileData) {
        runeAt = pos
        runeKey = UUID()
        switch tile.suit {
        case .man: runeColor = PrimeTheme.arcaneGold
        case .sou: runeColor = PrimeTheme.arcaneCyan
        case .pin: runeColor = PrimeTheme.arcanePurple
        case .wind: runeColor = PrimeTheme.allyAccent
        case .dragon: runeColor = PrimeTheme.arcaneCrimson
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            if runeAt == pos { runeAt = nil }
        }
    }
}
