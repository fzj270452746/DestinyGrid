import Foundation

// 麻将花色：万 (man) / 索 (sou) / 筒 (pin) / 风 (wind) / 三元 (dragon)
enum PrimeSuit: String, CaseIterable, Codable {
    case man, sou, pin, wind, dragon

    var isNumeric: Bool { self == .man || self == .sou || self == .pin }

    var label: String {
        switch self {
        case .man:    return "Wan"
        case .sou:    return "Sou"
        case .pin:    return "Pin"
        case .wind:   return "Wind"
        case .dragon: return "Dragon"
        }
    }
}

enum PrimeRank: String, CaseIterable, Codable {
    case n1, n2, n3, n4, n5, n6, n7, n8, n9
    case east, south, west, north
    case haku, hatsu, chun

    var numeric: Int? {
        switch self {
        case .n1: return 1; case .n2: return 2; case .n3: return 3
        case .n4: return 4; case .n5: return 5; case .n6: return 6
        case .n7: return 7; case .n8: return 8; case .n9: return 9
        default: return nil
        }
    }

    static func numeric(_ n: Int) -> PrimeRank {
        [.n1,.n2,.n3,.n4,.n5,.n6,.n7,.n8,.n9][max(1, min(9, n)) - 1]
    }
}

enum PrimeRarity: String, Codable, CaseIterable {
    case common
    case uncommon
    case rare
    case legendary

    var glow: Double {
        switch self {
        case .common:    return 0.0
        case .uncommon:  return 0.3
        case .rare:      return 0.55
        case .legendary: return 0.85
        }
    }
}

enum PrimeFaction: String, Codable {
    case ally, foe, neutral
}

enum PrimeUnitArchetype: String, Codable {
    case footSoldier      // 1-3 万
    case cavalry          // 4-6 万
    case warMachine       // 7-9 万
    case archer           // 1-3 索
    case ballista         // 4-6 索
    case dragonSinger     // 7-9 索
    case enemyConscript   // 普通敌
    case enemyOgre        // 精英
    case enemyArchfiend   // Boss
    case spellbinder      // 玩家英雄
}

// 棋盘上的格子坐标
struct PrimeGridPos: Hashable, Codable {
    let col: Int
    let row: Int

    static let zero = PrimeGridPos(col: 0, row: 0)

    func neighbors4() -> [PrimeGridPos] {
        [.init(col: col - 1, row: row),
         .init(col: col + 1, row: row),
         .init(col: col, row: row - 1),
         .init(col: col, row: row + 1)]
    }

    func chebyshev(to other: PrimeGridPos) -> Int {
        max(abs(col - other.col), abs(row - other.row))
    }

    func manhattan(to other: PrimeGridPos) -> Int {
        abs(col - other.col) + abs(row - other.row)
    }
}

// 牌的运行时数据（含稀有度、唯一 ID、是否升级）
struct PrimeTileData: Identifiable, Hashable, Codable {
    let id: UUID
    let suit: PrimeSuit
    let rank: PrimeRank
    var rarity: PrimeRarity
    var upgrades: Int               // 用碎片升级的次数

    init(suit: PrimeSuit,
         rank: PrimeRank,
         rarity: PrimeRarity = .common,
         upgrades: Int = 0,
         id: UUID = UUID()) {
        self.id = id
        self.suit = suit
        self.rank = rank
        self.rarity = rarity
        self.upgrades = upgrades
    }

    // 紧凑 code 0..33（万9, 索9, 筒9, 风4, 三元3）
    var code: Int {
        switch suit {
        case .man: return (rank.numeric ?? 1) - 1
        case .sou: return 9 + (rank.numeric ?? 1) - 1
        case .pin: return 18 + (rank.numeric ?? 1) - 1
        case .wind:
            switch rank {
            case .east:  return 27
            case .south: return 28
            case .west:  return 29
            case .north: return 30
            default:     return 27
            }
        case .dragon:
            switch rank {
            case .haku:  return 31
            case .hatsu: return 32
            case .chun:  return 33
            default:     return 31
            }
        }
    }

    var isYaochuu: Bool {
        if suit == .wind || suit == .dragon { return true }
        if let n = rank.numeric { return n == 1 || n == 9 }
        return false
    }

    var displayKanji: String {
        switch suit {
        case .man:
            let arr = ["一","二","三","四","五","六","七","八","九"]
            return arr[(rank.numeric ?? 1) - 1]
        case .sou: return "\(rank.numeric ?? 0)"
        case .pin: return "\(rank.numeric ?? 0)"
        case .wind:
            switch rank {
            case .east: return "東"; case .south: return "南"
            case .west: return "西"; case .north: return "北"
            default: return "?"
            }
        case .dragon:
            switch rank {
            case .haku:  return "□"
            case .hatsu: return "發"
            case .chun:  return "中"
            default: return "?"
            }
        }
    }

    var englishName: String {
        switch suit {
        case .man: return "\(rank.numeric ?? 0) Wan"
        case .sou: return "\(rank.numeric ?? 0) Sou"
        case .pin: return "\(rank.numeric ?? 0) Pin"
        case .wind:
            switch rank {
            case .east:  return "East Wind"
            case .south: return "South Wind"
            case .west:  return "West Wind"
            case .north: return "North Wind"
            default:     return "Wind"
            }
        case .dragon:
            switch rank {
            case .haku:  return "Haku Dragon"
            case .hatsu: return "Hatsu Dragon"
            case .chun:  return "Chun Dragon"
            default:     return "Dragon"
            }
        }
    }

    // 牌面预览：放置后做什么
    var abilityBlurb: String {
        switch suit {
        case .man:
            let n = rank.numeric ?? 0
            switch n {
            case 1...3: return "Summon foot soldier (\(n) ATK)"
            case 4...6: return "Summon cavalry (\(n) ATK / charge)"
            default:    return "Summon war chariot (\(n) ATK / siege)"
            }
        case .sou:
            let n = rank.numeric ?? 0
            switch n {
            case 1...3: return "Summon archer, range 2"
            case 4...6: return "Summon ballista, range 3"
            default:    return "Summon dragon singer, range 4"
            }
        case .pin:
            let n = rank.numeric ?? 0
            switch n {
            case 1...3: return "Cast bolt: 1 target, \(n + 2) dmg"
            case 4...6: return "Cast nova: 3×3 burst"
            default:    return "Cast chain: 4 jumps"
            }
        case .wind:
            switch rank {
            case .east:  return "Bless right column with +ATK"
            case .south: return "Bless bottom row with +DEF"
            case .west:  return "Grant +1 movement to left units"
            case .north: return "Curse top enemies with bleed"
            default:     return "Wind sigil"
            }
        case .dragon:
            switch rank {
            case .chun:  return "Activate Foresight: next placement doubles"
            case .hatsu: return "Stun enemies in 8 surrounding cells"
            case .haku:  return "Bless 3 random empty cells"
            default:     return "Dragon sigil"
            }
        }
    }
}

// 棋盘上的单位实体
struct PrimeUnitEntity: Identifiable, Hashable, Codable {
    let id: UUID
    let archetype: PrimeUnitArchetype
    var faction: PrimeFaction
    var hp: Int
    var maxHP: Int
    var atk: Int
    var range: Int
    var move: Int
    var pos: PrimeGridPos
    var isStunned: Int           // 剩余眩晕回合
    var charged: Bool
    var summonedTurn: Int

    init(id: UUID = UUID(),
         archetype: PrimeUnitArchetype,
         faction: PrimeFaction,
         hp: Int, atk: Int, range: Int, move: Int,
         pos: PrimeGridPos,
         summonedTurn: Int = 0) {
        self.id = id
        self.archetype = archetype
        self.faction = faction
        self.hp = hp
        self.maxHP = hp
        self.atk = atk
        self.range = range
        self.move = move
        self.pos = pos
        self.isStunned = 0
        self.charged = false
        self.summonedTurn = summonedTurn
    }
}

enum PrimeTurnPhase: String, Codable {
    case bootstrap
    case playerAction        // 等玩家操作
    case resolveEffect       // 法术结算
    case enemyAction         // 敌人 AI 行动
    case roundEnd
    case stageWin
    case stageLose
}

enum PrimeDifficulty: String, CaseIterable, Codable {
    case novice
    case adept
    case master

    var label: String {
        switch self {
        case .novice: return "Novice"
        case .adept:  return "Adept"
        case .master: return "Master"
        }
    }
}

// 关卡定义
struct PrimeStage: Codable, Identifiable {
    let id: String
    let chapter: Int
    let index: Int
    let title: String
    let flavor: String
    let cols: Int
    let rows: Int
    let enemyWaves: [PrimeEnemyBlueprint]
    let rewardShards: Int

    var displayLabel: String { "Ch.\(chapter)-\(index)  \(title)" }
}

struct PrimeEnemyBlueprint: Codable, Hashable {
    let archetype: PrimeUnitArchetype
    let count: Int
    let startTurn: Int
    let hp:   Int
    let atk:  Int
    let move: Int
    let range: Int
}

// 大招触发记录
struct PrimeFinisher: Identifiable, Hashable {
    let id: UUID
    let kind: PrimeFinisherKind
    let title: String
    let blurb: String
    init(id: UUID = UUID(), kind: PrimeFinisherKind, title: String, blurb: String) {
        self.id = id; self.kind = kind; self.title = title; self.blurb = blurb
    }
}

enum PrimeFinisherKind: String, Codable, CaseIterable {
    case pingHu
    case tanyao
    case honitsu
    case chinitsu
    case shousangen
    case daisangen
    case suuankou
    case suukantsu
    case kokushi
    case chuurenpoutou
    case shousuushii
    case daisuushii
    case ittsuu
    case sanshoku
    case toitoi
    case ryuuiisou
    case chinroutou
    case sanankou
    case iipeiko
    case ryanpeikou
    case junchan

    var displayName: String {
        switch self {
        case .pingHu:        return "Ping Hu"
        case .tanyao:        return "Tanyao"
        case .honitsu:       return "Half Flush"
        case .chinitsu:      return "Full Flush"
        case .shousangen:    return "Little Three Dragons"
        case .daisangen:     return "Big Three Dragons"
        case .suuankou:      return "Four Concealed Triplets"
        case .suukantsu:     return "Four Kongs"
        case .kokushi:       return "Thirteen Orphans"
        case .chuurenpoutou: return "Nine Gates"
        case .shousuushii:   return "Little Four Winds"
        case .daisuushii:    return "Big Four Winds"
        case .ittsuu:        return "Pure Straight"
        case .sanshoku:      return "Three Color"
        case .toitoi:        return "All Pungs"
        case .ryuuiisou:     return "All Green"
        case .chinroutou:    return "All Terminals"
        case .sanankou:      return "Three Concealed"
        case .iipeiko:       return "Pure Double"
        case .ryanpeikou:    return "Twice Pure Double"
        case .junchan:       return "Pure Outside"
        }
    }
}
