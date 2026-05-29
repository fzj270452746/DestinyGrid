import Foundation

// 大招检测：根据棋盘上玩家布阵的牌集合，找出已成立的牌型
struct PrimeSpecialChecker {

    // 输入：棋盘上玩家布阵的所有牌（不含字牌的"东南西北"位置增益）
    // 返回所有满足的大招
    static func detect(placedTiles: [PrimeTileData]) -> [PrimeFinisher] {
        guard placedTiles.count >= 5 else { return [] }
        var result: [PrimeFinisher] = []
        var bucket = [Int](repeating: 0, count: 34)
        for t in placedTiles { bucket[t.code] += 1 }
        let total = placedTiles.count

        // 1. 国士：13 种幺九 + 1 对
        if isKokushi(bucket: bucket, total: total) {
            result.append(.init(kind: .kokushi,
                                title: "Thirteen Orphans",
                                blurb: "Verdict: instant victory."))
            return result        // 国士最高优先
        }

        // 2. 九莲宝灯
        if isChuuren(bucket: bucket, total: total) {
            result.append(.init(kind: .chuurenpoutou,
                                title: "Nine Gates",
                                blurb: "All foes lose 75% HP instantly."))
        }

        // 3. 大三元
        let triCount = [31, 32, 33].filter { bucket[$0] >= 3 }.count
        if triCount == 3 {
            result.append(.init(kind: .daisangen,
                                title: "Big Three Dragons",
                                blurb: "Stun every enemy for 1 turn."))
        } else if triCount == 2,
                  [31, 32, 33].contains(where: { bucket[$0] == 2 }) {
            result.append(.init(kind: .shousangen,
                                title: "Little Three Dragons",
                                blurb: "Summon a guardian dragon (1 turn invulnerable)."))
        }

        // 4. 四喜
        let windFull = [27, 28, 29, 30].filter { bucket[$0] >= 3 }.count
        if windFull == 4 {
            result.append(.init(kind: .daisuushii,
                                title: "Big Four Winds",
                                blurb: "Sweep the board: all enemies lose 50% HP."))
        } else if windFull == 3,
                  [27,28,29,30].contains(where: { bucket[$0] == 2 }) {
            result.append(.init(kind: .shousuushii,
                                title: "Little Four Winds",
                                blurb: "All enemy units rooted for 2 turns."))
        }

        // 5. 全绿（绿一色）
        if isAllGreen(bucket: bucket) {
            result.append(.init(kind: .ryuuiisou,
                                title: "All Green",
                                blurb: "Verdant tide heals every ally to full."))
        }

        // 6. 清老头
        if isAllTerminals(bucket: bucket) {
            result.append(.init(kind: .chinroutou,
                                title: "All Terminals",
                                blurb: "Petrify all foes; they skip 1 turn."))
        }

        // 7. 清一色 / 混一色
        let suitsUsed = (0..<3).filter { idx in
            (0..<9).contains(where: { bucket[idx * 9 + $0] > 0 })
        }
        let usesHonor = (27..<34).contains(where: { bucket[$0] > 0 })
        if suitsUsed.count == 1 && !usesHonor {
            result.append(.init(kind: .chinitsu,
                                title: "Full Flush",
                                blurb: "All ally attacks doubled & pierce armor this round."))
        } else if suitsUsed.count == 1 && usesHonor {
            result.append(.init(kind: .honitsu,
                                title: "Half Flush",
                                blurb: "Summon 3 legendary units of that suit."))
        }

        // 8. 断幺九
        if !usesHonor && (0..<3).allSatisfy({ idx in
            bucket[idx * 9] == 0 && bucket[idx * 9 + 8] == 0
        }) && total >= 7 {
            result.append(.init(kind: .tanyao,
                                title: "Tanyao",
                                blurb: "Strike every enemy for 15% max HP."))
        }

        // 9. 一气通贯：m1-9 / p1-9 / s1-9 至少 9 张连贯
        for suitBase in [0, 9, 18] {
            if (0..<9).allSatisfy({ bucket[suitBase + $0] >= 1 }) {
                result.append(.init(kind: .ittsuu,
                                    title: "Pure Straight",
                                    blurb: "Beam blast from row 1 → row 9 line."))
                break
            }
        }

        // 10. 三色同顺：m+p+s 同起点的 3 顺子
        for n in 0...6 {
            let okM = (0..<3).allSatisfy { bucket[n + $0] >= 1 }
            let okP = (0..<3).allSatisfy { bucket[9 + n + $0] >= 1 }
            let okS = (0..<3).allSatisfy { bucket[18 + n + $0] >= 1 }
            if okM && okP && okS {
                result.append(.init(kind: .sanshoku,
                                    title: "Three Color",
                                    blurb: "Tri-elemental cross: AoE on 3 rows."))
                break
            }
        }

        // 11. 对对刻 / 三 / 四
        let tripletCodes = (0..<34).filter { bucket[$0] >= 3 }.count
        let kongCount    = (0..<34).filter { bucket[$0] >= 4 }.count
        if kongCount >= 4 {
            result.append(.init(kind: .suukantsu,
                                title: "Four Kongs",
                                blurb: "Restore the board: all units to full HP."))
        }
        if tripletCodes >= 4 {
            result.append(.init(kind: .suuankou,
                                title: "Four Concealed Triplets",
                                blurb: "Final Judgement: random teleport — enemies ejected."))
        } else if tripletCodes >= 3 {
            result.append(.init(kind: .sanankou,
                                title: "Three Concealed",
                                blurb: "Concentrated burst: 3 cells lash out."))
        }
        if tripletCodes >= 4 {
            result.append(.init(kind: .toitoi,
                                title: "All Pungs",
                                blurb: "All allies gain Counterstrike for 2 turns."))
        }

        // 12. 一杯口
        let pairs = (0..<27).filter { code in
            // 同顺：起点 code 出现 ≥ 2 + (code+1) ≥ 2 + (code+2) ≥ 2
            let pos = code % 9
            guard pos <= 6 else { return false }
            return bucket[code] >= 2 && bucket[code + 1] >= 2 && bucket[code + 2] >= 2
        }
        if pairs.count >= 2 {
            result.append(.init(kind: .ryanpeikou,
                                title: "Twice Pure Double",
                                blurb: "Mirror cascade: deal triple damage."))
        } else if pairs.count == 1 {
            result.append(.init(kind: .iipeiko,
                                title: "Pure Double",
                                blurb: "Echo blow: attack twice this turn."))
        }

        // 13. 纯全 / 平胡（保底）
        if isJunchan(bucket: bucket) && total >= 7 {
            result.append(.init(kind: .junchan,
                                title: "Pure Outside",
                                blurb: "Edges of the board scorch for 12 dmg."))
        }
        if total >= 8 && result.isEmpty {
            result.append(.init(kind: .pingHu,
                                title: "Common Win",
                                blurb: "Heal all allies for 15% max HP."))
        }
        return result
    }

    private static func isKokushi(bucket: [Int], total: Int) -> Bool {
        guard total >= 13 else { return false }
        let yao = [0,8,9,17,18,26,27,28,29,30,31,32,33]
        var seen = 0
        var doubled = 0
        for c in yao {
            if bucket[c] >= 1 { seen += 1 }
            if bucket[c] >= 2 { doubled += 1 }
        }
        // 非幺九不能多
        let nonYaoSum = (0..<34).filter { !yao.contains($0) }.reduce(0) { $0 + bucket[$1] }
        return seen == 13 && doubled >= 1 && nonYaoSum == 0
    }

    private static func isChuuren(bucket: [Int], total: Int) -> Bool {
        for suitBase in [0, 9, 18] {
            // 1112345678999 + 任 1
            let pattern = [3,1,1,1,1,1,1,1,3]
            var ok = true
            var sum = 0
            for i in 0..<9 {
                if bucket[suitBase + i] < pattern[i] { ok = false; break }
                sum += bucket[suitBase + i]
            }
            if !ok { continue }
            if sum < 14 { continue }
            // 其他花色和字必须 0
            let leftover = (0..<34).filter { !($0 >= suitBase && $0 < suitBase + 9) }
                                   .reduce(0) { $0 + bucket[$1] }
            if leftover == 0 { return true }
        }
        return false
    }

    private static func isAllGreen(bucket: [Int]) -> Bool {
        // s2 s3 s4 s6 s8 + 发(32)
        let green = Set([19, 20, 21, 23, 25, 32])
        for c in 0..<34 where bucket[c] > 0 {
            if !green.contains(c) { return false }
        }
        return true
    }

    private static func isAllTerminals(bucket: [Int]) -> Bool {
        let term = Set([0, 8, 9, 17, 18, 26])
        for c in 0..<34 where bucket[c] > 0 {
            if !term.contains(c) { return false }
        }
        return true
    }

    private static func isJunchan(bucket: [Int]) -> Bool {
        // 每个数牌区段 1 或 9 至少出现，且不含字牌
        for c in 27..<34 where bucket[c] > 0 { return false }
        for suitBase in [0, 9, 18] {
            if bucket[suitBase] + bucket[suitBase + 8] == 0 { return false }
        }
        return true
    }
}
