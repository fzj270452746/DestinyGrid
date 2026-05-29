import Foundation

// 手牌管理：抽牌/弃牌/选中
struct PrimeHandManager {

    // 创建一个起始牌池：从 144 张随机抽取，但保证花色均衡
    static func makeStartingDeck(count: Int = 24, seed: UInt64? = nil) -> [PrimeTileData] {
        var pool: [PrimeTileData] = []
        for code in 0..<34 {
            let copies = (code >= 27) ? 2 : 4   // 字牌略减
            for _ in 0..<copies {
                if let t = makeTileFromCode(code) {
                    pool.append(t)
                }
            }
        }
        var rng: any RandomNumberGenerator =
            seed.map { PrimeXorShift(seed: $0) } ?? SystemRandomNumberGenerator()
        // Fisher-Yates
        for i in stride(from: pool.count - 1, through: 1, by: -1) {
            let j = Int(rng.next(upperBound: UInt64(i + 1)))
            pool.swapAt(i, j)
        }
        return Array(pool.prefix(count))
    }

    static func draw(deck: inout [PrimeTileData], n: Int) -> [PrimeTileData] {
        var drawn: [PrimeTileData] = []
        for _ in 0..<n {
            guard !deck.isEmpty else { break }
            drawn.append(deck.removeFirst())
        }
        return drawn
    }

    static func discard(_ tile: PrimeTileData, hand: inout [PrimeTileData]) {
        if let i = hand.firstIndex(of: tile) { hand.remove(at: i) }
    }

    private static func makeTileFromCode(_ code: Int) -> PrimeTileData? {
        switch code {
        case 0...8:   return PrimeTileData(suit: .man, rank: PrimeRank.numeric(code + 1))
        case 9...17:  return PrimeTileData(suit: .sou, rank: PrimeRank.numeric(code - 9 + 1))
        case 18...26: return PrimeTileData(suit: .pin, rank: PrimeRank.numeric(code - 18 + 1))
        case 27:      return PrimeTileData(suit: .wind,   rank: .east)
        case 28:      return PrimeTileData(suit: .wind,   rank: .south)
        case 29:      return PrimeTileData(suit: .wind,   rank: .west)
        case 30:      return PrimeTileData(suit: .wind,   rank: .north)
        case 31:      return PrimeTileData(suit: .dragon, rank: .haku)
        case 32:      return PrimeTileData(suit: .dragon, rank: .hatsu)
        case 33:      return PrimeTileData(suit: .dragon, rank: .chun)
        default:      return nil
        }
    }
}

// 简单 xorshift，用于可重复的初始牌池洗法
struct PrimeXorShift: RandomNumberGenerator {
    private var s: UInt64
    init(seed: UInt64) { s = seed == 0 ? 0xDA66_F00D : seed }
    mutating func next() -> UInt64 {
        s ^= s &<< 13
        s ^= s &>> 7
        s ^= s &<< 17
        return s
    }
}
