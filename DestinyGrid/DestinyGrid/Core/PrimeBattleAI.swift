import Foundation

// 战棋 AI：根据难度选取动作（移动 + 攻击）
struct PrimeBattleAI {

    let difficulty: PrimeDifficulty

    init(difficulty: PrimeDifficulty = .adept) {
        self.difficulty = difficulty
    }

    struct Move {
        let unitID: UUID
        let from: PrimeGridPos
        let to: PrimeGridPos
        let target: UUID?    // 攻击目标
    }

    // 给定棋盘上所有单位 + 玩家英雄位置，返回敌方本回合行动序列
    func planTurn(units: [PrimeUnitEntity],
                  heroPos: PrimeGridPos,
                  cols: Int, rows: Int) -> [Move] {

        let enemies = units.filter { $0.faction == .foe && $0.isStunned == 0 }
        let allies  = units.filter { $0.faction == .ally }

        var board: [PrimeGridPos: PrimeUnitEntity] = [:]
        for u in units { board[u.pos] = u }

        var moves: [Move] = []
        for enemy in enemies {
            let target: PrimeUnitEntity? = pickTarget(enemy: enemy, allies: allies, hero: heroPos)
            let dest = chooseStep(enemy: enemy,
                                  target: target?.pos ?? heroPos,
                                  cols: cols, rows: rows,
                                  occupied: Set(board.keys))
            board[enemy.pos] = nil
            if dest != enemy.pos { board[dest] = enemy }

            // 是否能攻击
            let attackTargetID: UUID? = {
                if let t = target, dest.chebyshev(to: t.pos) <= max(1, enemy.range) {
                    return t.id
                }
                return nil
            }()
            moves.append(Move(unitID: enemy.id, from: enemy.pos, to: dest, target: attackTargetID))
        }
        return moves
    }

    // MARK: 选择目标
    private func pickTarget(enemy: PrimeUnitEntity,
                            allies: [PrimeUnitEntity],
                            hero: PrimeGridPos) -> PrimeUnitEntity? {
        switch difficulty {
        case .novice:
            // 最近的单位
            return allies.min(by: { $0.pos.manhattan(to: enemy.pos) < $1.pos.manhattan(to: enemy.pos) })
        case .adept:
            // 优先低 HP
            return allies.sorted {
                if $0.hp != $1.hp { return $0.hp < $1.hp }
                return $0.pos.manhattan(to: enemy.pos) < $1.pos.manhattan(to: enemy.pos)
            }.first
        case .master:
            // 优先高威胁（高攻击力）+ 低 HP
            return allies.sorted {
                let s0 = $0.atk * 2 - $0.hp - $0.pos.manhattan(to: enemy.pos)
                let s1 = $1.atk * 2 - $1.hp - $1.pos.manhattan(to: enemy.pos)
                return s0 > s1
            }.first
        }
    }

    private func chooseStep(enemy: PrimeUnitEntity,
                            target: PrimeGridPos,
                            cols: Int, rows: Int,
                            occupied: Set<PrimeGridPos>) -> PrimeGridPos {
        var current = enemy.pos
        var stepsLeft = max(1, enemy.move)
        while stepsLeft > 0 {
            let candidates = current.neighbors4().filter {
                $0.col >= 0 && $0.col < cols && $0.row >= 0 && $0.row < rows
            }
            // 选距离目标最近的
            let next = candidates.min(by: {
                $0.manhattan(to: target) < $1.manhattan(to: target)
            }) ?? current
            if next == current { break }
            if occupied.contains(next) && next != enemy.pos { break }
            current = next
            stepsLeft -= 1
            if current.chebyshev(to: target) <= max(1, enemy.range) { break }
        }
        return current
    }
}
