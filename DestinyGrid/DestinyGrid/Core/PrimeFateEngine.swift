import Foundation
import SwiftUI
import Combine

// 事件总线：放置 / 大招 / 攻击 / 单位死亡 / 回合切换 — 所有 UI 层都监听 publisher
final class PrimeEventDispatcher: ObservableObject {

    enum Event {
        case tilePlaced(tile: PrimeTileData, at: PrimeGridPos)
        case tileDrawn(tile: PrimeTileData)
        case unitSummoned(unit: PrimeUnitEntity)
        case unitDamaged(unitID: UUID, amount: Int)
        case unitDied(unitID: UUID)
        case heroDamaged(amount: Int)
        case finisherTriggered(finisher: PrimeFinisher)
        case phaseChanged(phase: PrimeTurnPhase)
        case enemyAttack(from: PrimeGridPos, to: PrimeGridPos, amount: Int)
        case stageWin
        case stageLose
        case shardEarned(amount: Int)
    }

    let publisher = PassthroughSubject<Event, Never>()

    func emit(_ event: Event) { publisher.send(event) }
}

// 关卡库 — MVP 内置三章每章三关
struct PrimeStageLibrary {
    static let all: [PrimeStage] = makeAll()

    private static func makeAll() -> [PrimeStage] {
        var stages: [PrimeStage] = []
        let chapterTitles = [
            "Awakening Loom", "Shattered Compass", "Hollow Throne",
            "Veiled Mountain", "Crimson Equinox"
        ]
        let waveBuilders: [(_ chapter: Int, _ idx: Int) -> [PrimeEnemyBlueprint]] = [
            { ch, idx in
                [PrimeEnemyBlueprint(archetype: .enemyConscript, count: 2 + ch,
                                     startTurn: 1, hp: 6 + ch * 2, atk: 2 + ch, move: 1, range: 1)]
            },
            { ch, idx in
                [PrimeEnemyBlueprint(archetype: .enemyConscript, count: 2,
                                     startTurn: 1, hp: 6 + ch, atk: 3 + ch, move: 1, range: 1),
                 PrimeEnemyBlueprint(archetype: .enemyOgre, count: 1,
                                     startTurn: 2, hp: 14 + ch * 2, atk: 5 + ch, move: 1, range: 1)]
            },
            { ch, idx in
                [PrimeEnemyBlueprint(archetype: .enemyConscript, count: 3,
                                     startTurn: 1, hp: 8 + ch, atk: 3 + ch, move: 1, range: 1),
                 PrimeEnemyBlueprint(archetype: .enemyOgre, count: 1,
                                     startTurn: 2, hp: 18 + ch * 2, atk: 6 + ch, move: 1, range: 2),
                 PrimeEnemyBlueprint(archetype: .enemyArchfiend, count: 1,
                                     startTurn: 3, hp: 32 + ch * 4, atk: 8 + ch, move: 1, range: 2)]
            }
        ]
        for ch in 0..<5 {
            for idx in 0..<3 {
                let title = chapterTitles[ch] + " · Trial \(idx + 1)"
                let waves = waveBuilders[idx](ch, idx)
                let stage = PrimeStage(
                    id: "ch\(ch + 1)-\(idx + 1)",
                    chapter: ch + 1, index: idx + 1,
                    title: title,
                    flavor: "Lost tile fragments stir at the edge of fate.",
                    cols: PrimeConstants.boardCols,
                    rows: PrimeConstants.boardRows,
                    enemyWaves: waves,
                    rewardShards: 50 + ch * 30 + idx * 10)
                stages.append(stage)
            }
        }
        return stages
    }

    static func makeEndless(seed: UInt64) -> PrimeStage {
        // 无尽模式：固定使用一个高数值蓝图
        let waves: [PrimeEnemyBlueprint] = [
            .init(archetype: .enemyConscript, count: 4, startTurn: 1, hp: 12, atk: 4, move: 1, range: 1),
            .init(archetype: .enemyOgre, count: 2, startTurn: 2, hp: 22, atk: 7, move: 1, range: 2),
            .init(archetype: .enemyArchfiend, count: 1, startTurn: 4, hp: 50, atk: 11, move: 2, range: 2)
        ]
        return PrimeStage(id: "endless-\(seed)",
                          chapter: 99, index: 1,
                          title: "Endless Tide",
                          flavor: "Wave after wave, the loom unwinds.",
                          cols: PrimeConstants.boardCols, rows: PrimeConstants.boardRows,
                          enemyWaves: waves, rewardShards: 0)
    }
}

// MARK: 引擎单例
@MainActor
final class PrimeFateEngine: ObservableObject {

    static let shared = PrimeFateEngine()

    // ---- 持续状态 ----
    @Published private(set) var currentStage: PrimeStage
    @Published private(set) var heroHP: Int
    @Published private(set) var heroPos: PrimeGridPos
    @Published private(set) var hand: [PrimeTileData] = []
    @Published private(set) var deck: [PrimeTileData] = []
    @Published private(set) var discardPile: [PrimeTileData] = []
    @Published private(set) var tilesOnGrid: [PrimeGridPos: PrimeTileData] = [:]
    @Published private(set) var unitsOnGrid: [UUID: PrimeUnitEntity] = [:]
    @Published private(set) var phase: PrimeTurnPhase = .bootstrap
    @Published private(set) var actionsLeft: Int = PrimeConstants.actionsPerTurn
    @Published private(set) var turnNumber: Int = 0
    @Published private(set) var foresightActive: Bool = false   // 中字效果
    @Published private(set) var triggeredFinishers: [PrimeFinisher] = []
    @Published private(set) var legalCells: Set<PrimeGridPos> = []
    @Published private(set) var draggingTile: PrimeTileData? = nil
    @Published private(set) var spawnQueue: [PrimeEnemyBlueprint] = []
    @Published var status: String = ""

    let dispatcher = PrimeEventDispatcher()
    private var ai = PrimeBattleAI(difficulty: .adept)

    // 防止竞态
    private var aiTurnToken = UUID()

    private init() {
        let stage0 = PrimeStageLibrary.all.first!
        self.currentStage = stage0
        self.heroHP = PrimeConstants.baseHeroHP
        self.heroPos = PrimeGridPos(col: stage0.cols / 2, row: stage0.rows - 1)
    }

    // MARK: 启动
    func startStage(_ stage: PrimeStage, difficulty: PrimeDifficulty) {
        cancelTasks()
        currentStage = stage
        ai = PrimeBattleAI(difficulty: difficulty)
        deck = PrimeHandManager.makeStartingDeck(count: 30)
        hand = PrimeHandManager.draw(deck: &deck, n: PrimeConstants.initialHandSize)
        tilesOnGrid.removeAll()
        unitsOnGrid.removeAll()
        triggeredFinishers.removeAll()
        spawnQueue = stage.enemyWaves
        actionsLeft = PrimeConstants.actionsPerTurn
        turnNumber = 1
        foresightActive = false
        heroHP = PrimeConstants.baseHeroHP
        heroPos = PrimeGridPos(col: stage.cols / 2, row: stage.rows - 1)
        legalCells = computeLegalCells()
        phase = .playerAction
        status = "Turn 1 — Place a tile to weave fate."
        dispatcher.emit(.phaseChanged(phase: .playerAction))
        spawnEnemiesIfDue(turn: 1)
    }

    // MARK: 玩家拖拽中：合法格高亮
    func beginDragging(_ tile: PrimeTileData) {
        draggingTile = tile
        legalCells = computeLegalCells()
    }

    func endDragging() {
        draggingTile = nil
        legalCells = []
    }

    func placeTile(_ tile: PrimeTileData, at pos: PrimeGridPos) -> Bool {
        guard phase == .playerAction else { return false }
        guard actionsLeft > 0 else { return false }
        guard isLegal(pos: pos) else { return false }
        guard let idx = hand.firstIndex(of: tile) else { return false }

        hand.remove(at: idx)
        tilesOnGrid[pos] = tile
        let placed = tile
        actionsLeft -= 1
        dispatcher.emit(.tilePlaced(tile: placed, at: pos))

        applyTileEffect(tile: placed, at: pos)

        // 检测大招
        let placedList = Array(tilesOnGrid.values)
        let newFinishers = PrimeSpecialChecker.detect(placedTiles: placedList)
            .filter { f in !triggeredFinishers.contains(where: { $0.kind == f.kind }) }
        for f in newFinishers {
            triggeredFinishers.append(f)
            dispatcher.emit(.finisherTriggered(finisher: f))
            applyFinisherEffect(f)
        }
        legalCells = computeLegalCells()

        if checkVictory() {
            phase = .stageWin
            status = "Victory."
            dispatcher.emit(.stageWin)
            dispatcher.emit(.shardEarned(amount: currentStage.rewardShards))
            return true
        }
        if actionsLeft == 0 { endPlayerTurn() }
        return true
    }

    func discardCurrentHand() {
        // 调试用
        for t in hand { discardPile.append(t) }
        hand.removeAll()
    }

    func endPlayerTurn() {
        guard phase == .playerAction else { return }
        phase = .enemyAction
        status = "Foes weave their thread."
        dispatcher.emit(.phaseChanged(phase: .enemyAction))
        scheduleEnemyTurn()
    }

    // MARK: 法术结算

    private func applyTileEffect(tile: PrimeTileData, at pos: PrimeGridPos) {
        switch tile.suit {
        case .man:
            summonAlly(archetype: archetypeForMan(rank: tile.rank.numeric ?? 1),
                       hp: 4 + (tile.rank.numeric ?? 1),
                       atk: 1 + (tile.rank.numeric ?? 1),
                       range: 1, move: tile.rank.numeric ?? 1 >= 4 ? 2 : 1,
                       at: pos)
        case .sou:
            summonAlly(archetype: archetypeForSou(rank: tile.rank.numeric ?? 1),
                       hp: 3 + (tile.rank.numeric ?? 1),
                       atk: 2 + (tile.rank.numeric ?? 1),
                       range: tile.rank.numeric ?? 1 >= 7 ? 4 : (tile.rank.numeric ?? 1 >= 4 ? 3 : 2),
                       move: 1, at: pos)
        case .pin:
            castPinSpell(at: pos, n: tile.rank.numeric ?? 1)
        case .wind:
            applyWindBuff(rank: tile.rank, at: pos)
        case .dragon:
            applyDragonEffect(rank: tile.rank, at: pos)
        }
    }

    private func archetypeForMan(rank: Int) -> PrimeUnitArchetype {
        switch rank {
        case 1...3: return .footSoldier
        case 4...6: return .cavalry
        default:    return .warMachine
        }
    }
    private func archetypeForSou(rank: Int) -> PrimeUnitArchetype {
        switch rank {
        case 1...3: return .archer
        case 4...6: return .ballista
        default:    return .dragonSinger
        }
    }

    private func summonAlly(archetype: PrimeUnitArchetype,
                            hp: Int, atk: Int, range: Int, move: Int,
                            at pos: PrimeGridPos) {
        let unit = PrimeUnitEntity(archetype: archetype, faction: .ally,
                                   hp: hp, atk: atk, range: range, move: move,
                                   pos: pos, summonedTurn: turnNumber)
        unitsOnGrid[unit.id] = unit
        dispatcher.emit(.unitSummoned(unit: unit))

        if foresightActive {
            // 双倍：再召唤一个相同单位
            let cloned = PrimeUnitEntity(archetype: archetype, faction: .ally,
                                         hp: hp, atk: atk, range: range, move: move,
                                         pos: pos, summonedTurn: turnNumber)
            unitsOnGrid[cloned.id] = cloned
            dispatcher.emit(.unitSummoned(unit: cloned))
            foresightActive = false
        }
    }

    private func castPinSpell(at pos: PrimeGridPos, n: Int) {
        // 1-3 单点；4-6 范围；7-9 连锁
        switch n {
        case 1...3:
            damageEnemiesIn(positions: [pos], amount: n + 2)
        case 4...6:
            let area = ringPositions(center: pos, radius: 1)
            damageEnemiesIn(positions: Array(area), amount: 4)
        default:
            // 链：从 pos 跳 4 次
            chainBolt(start: pos, jumps: 4, dmg: 5)
        }
    }

    private func applyWindBuff(rank: PrimeRank, at pos: PrimeGridPos) {
        // 增益玩家单位：简化为给指定区域单位 +1 ATK 或 -1 敌人 HP
        let allies = unitsOnGrid.values.filter { $0.faction == .ally }
        for u in allies {
            switch rank {
            case .east where u.pos.col >= pos.col: bumpAlly(id: u.id, atk: 1)
            case .south where u.pos.row >= pos.row: bumpAlly(id: u.id, hp: 2)
            case .west where u.pos.col <= pos.col: bumpAlly(id: u.id, move: 1)
            default: break
            }
        }
        if rank == .north {
            // 上方敌人持续掉血 1
            for e in unitsOnGrid.values where e.faction == .foe && e.pos.row <= pos.row {
                damageUnit(id: e.id, amount: 1)
            }
        }
    }

    private func applyDragonEffect(rank: PrimeRank, at pos: PrimeGridPos) {
        switch rank {
        case .chun:
            foresightActive = true
            status = "Foresight primed."
        case .hatsu:
            for e in unitsOnGrid.values where e.faction == .foe
                && e.pos.chebyshev(to: pos) <= 1 {
                stunUnit(id: e.id, turns: 1)
            }
        case .haku:
            // 棋盘随机 3 个空格放置加速 buff（视觉用 status 表达）
            status = "Three blessed cells revealed."
        default: break
        }
    }

    private func damageEnemiesIn(positions: [PrimeGridPos], amount: Int) {
        let posSet = Set(positions)
        for u in unitsOnGrid.values where u.faction == .foe && posSet.contains(u.pos) {
            damageUnit(id: u.id, amount: amount)
        }
    }

    private func ringPositions(center: PrimeGridPos, radius: Int) -> Set<PrimeGridPos> {
        var out = Set<PrimeGridPos>()
        for dc in -radius...radius {
            for dr in -radius...radius {
                let p = PrimeGridPos(col: center.col + dc, row: center.row + dr)
                if p.col >= 0 && p.col < currentStage.cols
                    && p.row >= 0 && p.row < currentStage.rows {
                    out.insert(p)
                }
            }
        }
        return out
    }

    private func chainBolt(start: PrimeGridPos, jumps: Int, dmg: Int) {
        var hit = Set<UUID>()
        var current: PrimeGridPos = start
        for _ in 0..<jumps {
            let candidate = unitsOnGrid.values
                .filter { $0.faction == .foe && !hit.contains($0.id) }
                .min(by: { $0.pos.manhattan(to: current) < $1.pos.manhattan(to: current) })
            guard let next = candidate else { break }
            damageUnit(id: next.id, amount: dmg)
            hit.insert(next.id)
            current = next.pos
        }
    }

    // MARK: 大招效果（极简）
    private func applyFinisherEffect(_ f: PrimeFinisher) {
        switch f.kind {
        case .pingHu:
            for u in unitsOnGrid.values where u.faction == .ally {
                healUnit(id: u.id, amount: max(1, u.maxHP * 15 / 100))
            }
        case .tanyao:
            for u in unitsOnGrid.values where u.faction == .foe {
                damageUnit(id: u.id, amount: max(1, u.maxHP * 15 / 100))
            }
        case .honitsu:
            // 召唤 3 个传说单位
            let spawn = legalCells.prefix(3)
            for cell in spawn {
                summonAlly(archetype: .dragonSinger, hp: 14, atk: 9, range: 3, move: 2, at: cell)
            }
        case .chinitsu:
            for u in unitsOnGrid.values where u.faction == .ally {
                bumpAlly(id: u.id, atk: u.atk)
            }
        case .shousangen, .daisangen:
            for u in unitsOnGrid.values where u.faction == .foe {
                stunUnit(id: u.id, turns: 1)
            }
        case .suuankou:
            for u in unitsOnGrid.values where u.faction == .foe {
                damageUnit(id: u.id, amount: u.hp)   // 直接清场
            }
        case .suukantsu:
            for u in unitsOnGrid.values {
                healUnit(id: u.id, amount: u.maxHP)
            }
        case .kokushi:
            phase = .stageWin
            status = "Decree of Fate — instant victory."
            dispatcher.emit(.stageWin)
        case .chuurenpoutou:
            for u in unitsOnGrid.values where u.faction == .foe {
                damageUnit(id: u.id, amount: max(1, u.hp * 75 / 100))
            }
        case .ryuuiisou:
            for u in unitsOnGrid.values where u.faction == .ally {
                healUnit(id: u.id, amount: u.maxHP)
            }
        default:
            for u in unitsOnGrid.values where u.faction == .foe {
                damageUnit(id: u.id, amount: 4)
            }
        }
    }

    // MARK: 单位增减
    private func bumpAlly(id: UUID, atk: Int = 0, hp: Int = 0, move: Int = 0) {
        guard var u = unitsOnGrid[id] else { return }
        u.atk += atk; u.hp += hp; u.maxHP += hp; u.move += move
        unitsOnGrid[id] = u
    }
    private func damageUnit(id: UUID, amount: Int) {
        guard var u = unitsOnGrid[id] else { return }
        u.hp -= amount
        unitsOnGrid[id] = u
        dispatcher.emit(.unitDamaged(unitID: id, amount: amount))
        if u.hp <= 0 {
            unitsOnGrid.removeValue(forKey: id)
            dispatcher.emit(.unitDied(unitID: id))
        }
    }
    private func healUnit(id: UUID, amount: Int) {
        guard var u = unitsOnGrid[id] else { return }
        u.hp = min(u.maxHP, u.hp + amount)
        unitsOnGrid[id] = u
    }
    private func stunUnit(id: UUID, turns: Int) {
        guard var u = unitsOnGrid[id] else { return }
        u.isStunned = max(u.isStunned, turns)
        unitsOnGrid[id] = u
    }

    // MARK: 敌人回合
    private func scheduleEnemyTurn() {
        let token = UUID()
        aiTurnToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self = self, self.aiTurnToken == token else { return }
            self.runEnemyTurn()
        }
    }

    private func runEnemyTurn() {
        // 敌人移动 + 攻击
        let unitArr = Array(unitsOnGrid.values)
        let plan = ai.planTurn(units: unitArr,
                                heroPos: heroPos,
                                cols: currentStage.cols,
                                rows: currentStage.rows)
        for move in plan {
            guard var enemy = unitsOnGrid[move.unitID] else { continue }
            enemy.pos = move.to
            unitsOnGrid[move.unitID] = enemy
            if let targetID = move.target {
                if var target = unitsOnGrid[targetID] {
                    target.hp -= enemy.atk
                    unitsOnGrid[targetID] = target
                    dispatcher.emit(.enemyAttack(from: move.from, to: move.to, amount: enemy.atk))
                    dispatcher.emit(.unitDamaged(unitID: targetID, amount: enemy.atk))
                    if target.hp <= 0 {
                        unitsOnGrid.removeValue(forKey: targetID)
                        dispatcher.emit(.unitDied(unitID: targetID))
                    }
                } else if move.to == heroPos {
                    heroHP -= enemy.atk
                    dispatcher.emit(.heroDamaged(amount: enemy.atk))
                }
            }
            // 接近英雄就直接打英雄
            if move.to.chebyshev(to: heroPos) <= 1 {
                heroHP = max(0, heroHP - enemy.atk)
                dispatcher.emit(.heroDamaged(amount: enemy.atk))
            }
        }
        // 解眩晕一回合
        for (id, var u) in unitsOnGrid where u.isStunned > 0 {
            u.isStunned -= 1
            unitsOnGrid[id] = u
        }
        if heroHP <= 0 {
            phase = .stageLose
            status = "Spellbinder falls."
            dispatcher.emit(.stageLose)
            return
        }
        beginNextPlayerTurn()
    }

    private func beginNextPlayerTurn() {
        turnNumber += 1
        phase = .playerAction
        actionsLeft = PrimeConstants.actionsPerTurn
        // 自动抽 2
        let drawn = PrimeHandManager.draw(deck: &deck, n: 2)
        for t in drawn { dispatcher.emit(.tileDrawn(tile: t)) }
        hand.append(contentsOf: drawn)
        // 检查刷怪
        spawnEnemiesIfDue(turn: turnNumber)
        legalCells = computeLegalCells()
        status = "Turn \(turnNumber) — your move."
        dispatcher.emit(.phaseChanged(phase: .playerAction))
    }

    private func spawnEnemiesIfDue(turn: Int) {
        let due = spawnQueue.filter { $0.startTurn <= turn }
        for bp in due {
            for i in 0..<bp.count {
                let row = max(0, min(currentStage.rows - 1, i % 2))
                let col = (i + turn) % currentStage.cols
                let unit = PrimeUnitEntity(archetype: bp.archetype,
                                           faction: .foe,
                                           hp: bp.hp, atk: bp.atk,
                                           range: bp.range, move: bp.move,
                                           pos: PrimeGridPos(col: col, row: row),
                                           summonedTurn: turn)
                unitsOnGrid[unit.id] = unit
                dispatcher.emit(.unitSummoned(unit: unit))
            }
        }
        spawnQueue.removeAll(where: { $0.startTurn <= turn })
    }

    private func computeLegalCells() -> Set<PrimeGridPos> {
        var legal: Set<PrimeGridPos> = []
        for c in 0..<currentStage.cols {
            for r in 0..<currentStage.rows {
                let p = PrimeGridPos(col: c, row: r)
                if tilesOnGrid[p] == nil && p != heroPos {
                    legal.insert(p)
                }
            }
        }
        return legal
    }

    private func isLegal(pos: PrimeGridPos) -> Bool {
        legalCells.contains(pos)
    }

    private func checkVictory() -> Bool {
        // 空怪 + 没有未生成的波次
        unitsOnGrid.values.allSatisfy { $0.faction != .foe } && spawnQueue.isEmpty && turnNumber >= 2
    }

    private func cancelTasks() {
        aiTurnToken = UUID()
    }
}
