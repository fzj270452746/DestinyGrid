import SwiftUI

// 主菜单（竖屏）
struct PrimeMenuView: View {

    @ObservedObject var save: PrimeSaveManager
    let onCampaign: () -> Void
    let onEndless: () -> Void
    let onTalents: () -> Void
    let onCodex: () -> Void

    @State private var rotation: Double = 0
    @State private var pulse: Bool = false

    var body: some View {
        ZStack {
            PrimeCosmicBackground()

            VStack(spacing: 14) {
                Spacer()
                rotatingShowcase
                title
                subtitle
                Spacer()
                buttons
                statBar
                Spacer().frame(height: 14)
            }
            .padding(.horizontal, 22)
        }
        .onAppear {
            withAnimation(.linear(duration: 18).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse.toggle()
            }
        }
    }

    private var rotatingShowcase: some View {
        ZStack {
            Circle()
                .stroke(PrimeTheme.arcaneGold.opacity(0.4), lineWidth: 1.2)
                .frame(width: 240, height: 240)
            Circle()
                .stroke(PrimeTheme.arcanePurple.opacity(0.3), lineWidth: 1)
                .frame(width: 280, height: 280)
            // 中心 "中" 牌
            PrimeTileFace(tile: .init(suit: .dragon, rank: .chun),
                          width: 80, height: 110, isSelected: true)
                .rotationEffect(.degrees(rotation * 0.3))
                .shadow(color: PrimeTheme.arcaneCrimson.opacity(pulse ? 0.7 : 0.3),
                        radius: pulse ? 14 : 6)
            // 4 张围绕的牌
            ForEach(0..<4, id: \.self) { i in
                let angle = rotation + Double(i) * 90
                let demo: [PrimeTileData] = [
                    .init(suit: .man, rank: .n5),
                    .init(suit: .pin, rank: .n7),
                    .init(suit: .sou, rank: .n3),
                    .init(suit: .dragon, rank: .hatsu)
                ]
                PrimeTileFace(tile: demo[i], width: 50, height: 70)
                    .offset(x: cos(angle * .pi / 180) * 105,
                             y: sin(angle * .pi / 180) * 105)
                    .rotationEffect(.degrees(angle))
            }
        }
        .frame(height: 280)
    }

    private var title: some View {
        LinearGradient(gradient: Gradient(colors: [
            PrimeTheme.arcaneGold,
            PrimeTheme.arcaneCrimson,
            PrimeTheme.arcanePurple
        ]), startPoint: .leading, endPoint: .trailing)
            .mask(Text("DESTINY GRID").font(PrimeType.display(36)))
            .frame(height: 44)
            .shadow(color: PrimeTheme.arcaneGold.opacity(pulse ? 0.5 : 0.2), radius: 10)
    }

    private var subtitle: some View {
        Text("Tile Placement · Tactics · Fate Weave")
            .font(PrimeType.ui(13))
            .foregroundColor(.white.opacity(0.78))
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            primaryBtn("Campaign", icon: "scroll.fill", color: PrimeTheme.arcaneCrimson, action: onCampaign)
            HStack(spacing: 10) {
                miniBtn("Endless", icon: "infinity", action: onEndless)
                miniBtn("Talents", icon: "tree.circle.fill", action: onTalents)
                miniBtn("Codex", icon: "book.fill", action: onCodex)
            }
        }
    }

    private var statBar: some View {
        HStack(spacing: 14) {
            statChip(label: "Shards",   value: "\(save.data.fateShards)")
            statChip(label: "Wins",     value: "\(save.data.battlesWon)/\(save.data.battlesPlayed)")
            statChip(label: "Endless",  value: "Wave \(save.data.endlessHigh)")
        }
    }

    private func statChip(label: String, value: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(PrimeType.ui(14)).foregroundColor(.white)
            Text(label).font(PrimeType.ui(10)).foregroundColor(.white.opacity(0.6))
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.white.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(PrimeTheme.arcaneGold.opacity(0.3), lineWidth: 0.6)
                )
        )
    }

    private func primaryBtn(_ label: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                Text(label)
            }
            .font(PrimeType.display(18))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                Capsule().fill(LinearGradient(gradient: Gradient(colors: [
                    color, color.opacity(0.5)
                ]), startPoint: .top, endPoint: .bottom))
            )
            .shadow(color: color.opacity(0.6), radius: 14)
        }
        .buttonStyle(.plain)
    }

    private func miniBtn(_ label: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                Text(label).font(PrimeType.ui(11))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundColor(.white)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(.white.opacity(0.32), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// 关卡选择
struct PrimeStageSelectView: View {
    @ObservedObject var save: PrimeSaveManager
    let onPick: (PrimeStage) -> Void
    let onClose: () -> Void

    var body: some View {
        ZStack {
            PrimeCosmicBackground()
            VStack(alignment: .leading) {
                HStack {
                    Text("Pick a Trial").font(PrimeType.display(22)).foregroundColor(.white)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18).padding(.top, 16)

                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(PrimeStageLibrary.all) { stage in
                            stageRow(stage)
                        }
                    }
                    .padding(.horizontal, 18).padding(.bottom, 30)
                }
            }
        }
    }

    private func stageRow(_ stage: PrimeStage) -> some View {
        let unlocked = isUnlocked(stage)
        return Button {
            if unlocked { onPick(stage) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(stage.displayLabel)
                        .font(PrimeType.ui(14))
                        .foregroundColor(.white)
                    Text(stage.flavor)
                        .font(PrimeType.ui(11))
                        .foregroundColor(.white.opacity(0.6))
                }
                Spacer()
                if unlocked {
                    Text("+\(stage.rewardShards)")
                        .font(PrimeType.ui(12))
                        .foregroundColor(PrimeTheme.arcaneGold)
                } else {
                    Image(systemName: "lock.fill")
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(.white.opacity(unlocked ? 0.07 : 0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(unlocked ? PrimeTheme.arcaneGold.opacity(0.45)
                                     : .white.opacity(0.12),
                             lineWidth: 0.7)
            )
            .opacity(unlocked ? 1 : 0.5)
        }
        .buttonStyle(.plain)
    }

    private func isUnlocked(_ stage: PrimeStage) -> Bool {
        if stage.chapter < save.data.lastChapterUnlocked { return true }
        if stage.chapter == save.data.lastChapterUnlocked
            && stage.index <= save.data.lastStageUnlocked { return true }
        return false
    }
}

// 天赋树（命运碎片消耗）
struct PrimeTalentView: View {
    @ObservedObject var save: PrimeSaveManager
    let onClose: () -> Void

    private let nodes: [(String, String, Int, String)] = [
        ("Iron Vow",       "Allies +1 max HP",  150, "shield.fill"),
        ("Sharpened Edge", "Allies +1 ATK",     200, "burst.fill"),
        ("Quick Step",     "+1 movement to all", 240, "wind"),
        ("Arcane Reach",   "Spells +1 range",   280, "sparkle.magnifyingglass"),
        ("Verdant Grove",  "Half-Flush +1 unit",350, "leaf.fill")
    ]

    var body: some View {
        ZStack {
            PrimeCosmicBackground()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Fate Talents").font(PrimeType.display(22)).foregroundColor(.white)
                    Spacer()
                    Text("\(save.data.fateShards) shards")
                        .font(PrimeType.ui(12))
                        .foregroundColor(PrimeTheme.arcaneGold)
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18).padding(.top, 16)

                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(0..<nodes.count, id: \.self) { i in
                            let n = nodes[i]
                            HStack {
                                Image(systemName: n.3)
                                    .font(.system(size: 22))
                                    .foregroundColor(PrimeTheme.arcaneGold)
                                    .frame(width: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(n.0).font(PrimeType.ui(14)).foregroundColor(.white)
                                    Text(n.1).font(PrimeType.ui(11)).foregroundColor(.white.opacity(0.65))
                                }
                                Spacer()
                                Button {
                                    if save.data.fateShards >= n.2 {
                                        save.data.fateShards -= n.2
                                        save.persist()
                                    }
                                } label: {
                                    Text("\(n.2)")
                                        .font(PrimeType.ui(12))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12).padding(.vertical, 6)
                                        .background(
                                            Capsule().fill(save.data.fateShards >= n.2
                                                            ? PrimeTheme.arcaneGold.opacity(0.7)
                                                            : .white.opacity(0.15))
                                        )
                                }
                                .buttonStyle(.plain)
                                .disabled(save.data.fateShards < n.2)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(.white.opacity(0.06))
                            )
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
        }
    }
}

// 牌册
struct PrimeCodexView: View {
    let onClose: () -> Void
    @State private var selectedTab: Int = 0

    var body: some View {
        ZStack {
            PrimeCosmicBackground()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Codex").font(PrimeType.display(22)).foregroundColor(.white)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18).padding(.top, 16)

                Picker("", selection: $selectedTab) {
                    Text("How to Play").tag(0)
                    Text("Finishers").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 18)

                ScrollView {
                    if selectedTab == 0 { howToPlay } else { finisherList }
                }
            }
        }
    }

    private var howToPlay: some View {
        VStack(alignment: .leading, spacing: 12) {
            section("Goal",
                    "Defeat enemy waves before your Spellbinder runs out of HP.",
                    icon: "target")
            section("Place a Tile",
                    "Drag tiles from your hand onto empty cells. Each placement triggers a Fate effect: summon, spell, or buff.",
                    icon: "hand.tap.fill")
            section("Suits",
                    "Wan summons melee. Sou summons ranged. Pin casts AoE spells. Winds buff zones. Dragons unleash unique powers.",
                    icon: "rectangle.stack")
            section("Hu Finishers",
                    "When the placed tiles form a winning pattern, an instant cataclysm fires – no extra action.",
                    icon: "sparkles")
            section("End Turn",
                    "Spend up to 2 placements per turn. After your turn, foes act, then you draw 2 fresh tiles.",
                    icon: "clock.fill")
        }
        .padding(.horizontal, 18).padding(.bottom, 20)
    }

    private var finisherList: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(PrimeFinisherKind.allCases, id: \.self) { k in
                HStack {
                    Image(systemName: "flame.fill")
                        .foregroundColor(PrimeTheme.arcaneCrimson)
                    Text(k.displayName)
                        .font(PrimeType.ui(13))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.white.opacity(0.06))
                )
            }
        }
        .padding(.horizontal, 18).padding(.bottom, 20)
    }

    private func section(_ title: String, _ body: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundColor(PrimeTheme.arcaneGold)
                Text(title).font(PrimeType.ui(15)).foregroundColor(.white)
            }
            Text(body).font(PrimeType.ui(12)).foregroundColor(.white.opacity(0.72))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(.white.opacity(0.06))
        )
    }
}
