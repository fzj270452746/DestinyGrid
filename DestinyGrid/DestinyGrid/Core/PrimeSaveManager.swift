import Foundation
import Combine
import SwiftUI

// 存档：UserDefaults JSON
struct PrimeSaveData: Codable {
    var lastChapterUnlocked: Int
    var lastStageUnlocked: Int
    var fateShards: Int
    var endlessHigh: Int
    var unlockedTileCodes: Set<Int>
    var difficulty: PrimeDifficulty
    var battlesPlayed: Int
    var battlesWon: Int
    var finishersTriggered: Int

    static var fresh: PrimeSaveData {
        .init(lastChapterUnlocked: 1,
              lastStageUnlocked: 1,
              fateShards: 0,
              endlessHigh: 0,
              unlockedTileCodes: Set(0..<27),     // 数牌默认解锁
              difficulty: .adept,
              battlesPlayed: 0, battlesWon: 0, finishersTriggered: 0)
    }
}

final class PrimeSaveManager: ObservableObject {

    @Published var data: PrimeSaveData

    private let key = PrimeConstants.saveKey
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.data(forKey: PrimeConstants.saveKey),
           let decoded = try? JSONDecoder().decode(PrimeSaveData.self, from: raw) {
            self.data = decoded
        } else {
            self.data = .fresh
        }
    }

    func persist() {
        if let encoded = try? JSONEncoder().encode(data) {
            defaults.set(encoded, forKey: key)
        }
    }

    func recordVictory(stage: PrimeStage, shardsEarned: Int, finishers: Int) {
        data.battlesPlayed += 1
        data.battlesWon += 1
        data.fateShards += shardsEarned
        data.finishersTriggered += finishers
        // 解锁下一关
        if stage.chapter == data.lastChapterUnlocked && stage.index == data.lastStageUnlocked {
            data.lastStageUnlocked += 1
            if data.lastStageUnlocked > 3 {
                data.lastStageUnlocked = 1
                data.lastChapterUnlocked += 1
            }
        }
        persist()
    }

    func recordDefeat() {
        data.battlesPlayed += 1
        persist()
    }

    func recordEndless(wave: Int) {
        if wave > data.endlessHigh {
            data.endlessHigh = wave
            persist()
        }
    }

    var winRateText: String {
        if data.battlesPlayed == 0 { return "—" }
        let pct = Double(data.battlesWon) / Double(data.battlesPlayed) * 100
        return String(format: "%.0f%%", pct)
    }
}
