import SwiftUI

// 根视图：splash → 菜单 → 关卡 / 天赋 / 牌册 / 战斗
struct PrimeRootView: View {

    @StateObject private var save   = PrimeSaveManager()
    @StateObject private var engine = PrimeFateEngine.shared

    @State private var scene: PrimeScene = .splash

    enum PrimeScene: Hashable {
        case splash
        case menu
        case stageSelect
        case talents
        case codex
        case battle
    }

    var body: some View {
        ZStack {
            switch scene {
            case .splash:
                PrimeSplashView(onFinish: {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        scene = .menu
                    }
                })
                .transition(.opacity)
            case .menu:
                PrimeMenuView(save: save,
                              onCampaign: { scene = .stageSelect },
                              onEndless: {
                                  let stage = PrimeStageLibrary.makeEndless(seed: UInt64(Date().timeIntervalSince1970))
                                  engine.startStage(stage, difficulty: save.data.difficulty)
                                  scene = .battle
                              },
                              onTalents: { scene = .talents },
                              onCodex:   { scene = .codex })
                .transition(.opacity)
            case .stageSelect:
                PrimeStageSelectView(save: save,
                                     onPick: { stage in
                                         engine.startStage(stage, difficulty: save.data.difficulty)
                                         scene = .battle
                                     },
                                     onClose: { scene = .menu })
            case .talents:
                PrimeTalentView(save: save, onClose: { scene = .menu })
            case .codex:
                PrimeCodexView(onClose: { scene = .menu })
            case .battle:
                PrimeGameView(engine: engine, save: save, onExit: { scene = .menu })
            }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    PrimeRootView()
}
