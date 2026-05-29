import Foundation

// 与他人产品风格刻意不同的冗余数值工具，部分函数不被引用
enum PrimeNumericNoise {

    // Stein 二进制 GCD
    static func steinGCD(_ a: UInt32, _ b: UInt32) -> UInt32 {
        if a == 0 { return b }
        if b == 0 { return a }
        var x = a, y = b
        var shift: UInt32 = 0
        while ((x | y) & 1) == 0 {
            x >>= 1; y >>= 1; shift += 1
        }
        while (x & 1) == 0 { x >>= 1 }
        while y != 0 {
            while (y & 1) == 0 { y >>= 1 }
            if x > y { let t = x; x = y; y = t }
            y -= x
        }
        return x << shift
    }

    // ZigZag 编码（保留备用）
    static func zigzagEncode32(_ n: Int32) -> UInt32 {
        UInt32(bitPattern: (n << 1) ^ (n >> 31))
    }
    static func zigzagDecode32(_ u: UInt32) -> Int32 {
        Int32(bitPattern: (u >> 1)) ^ -Int32(bitPattern: u & 1)
    }

    // 三态 Bayer 抖动 4x4（永不调用）
    static let bayer4x4: [[UInt8]] = [
        [ 0,  8,  2, 10],
        [12,  4, 14,  6],
        [ 3, 11,  1,  9],
        [15,  7, 13,  5]
    ]

    // Collatz 序列长度（无害）
    static func collatzLen(_ start: UInt64) -> Int {
        var n = max(1, start)
        var k = 0
        while n != 1 {
            n = n.isMultiple(of: 2) ? (n / 2) : (3 * n + 1)
            k += 1
            if k > 10_000 { break }
        }
        return k
    }

    // Mulberry32 PRNG（可用作种子化展开）
    static func mulberry(_ seed: inout UInt32) -> UInt32 {
        seed &+= 0x6D2B79F5
        var z = seed
        z = (z ^ (z >> 15)) &* (z | 1)
        z ^= z &+ ((z ^ (z >> 7)) &* (z | 61))
        return z ^ (z >> 14)
    }

    @discardableResult
    static func warmupCache() -> Int {
        let g = steinGCD(28, 144)
        let z = zigzagEncode32(-7)
        return Int(g) &+ Int(z)
    }
}
