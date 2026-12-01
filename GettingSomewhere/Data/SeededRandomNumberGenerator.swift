//
//  SeededRandomNumberGenerator.swift
//  GettingSomewhere
//

import Foundation

/// A deterministic random number generator.
///
/// Uses SplitMix64, which is small enough to read in one sitting and produces
/// the same stream on every platform and OS version — unlike `SystemRandomNumberGenerator`,
/// which makes reproducible fixtures impossible.
nonisolated struct SeededRandomNumberGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

nonisolated extension RandomNumberGenerator {
    /// A normally distributed value, via the Box–Muller transform.
    mutating func nextGaussian(mean: Double = 0, standardDeviation: Double = 1) -> Double {
        let u1 = Double.random(in: Double.leastNormalMagnitude..<1, using: &self)
        let u2 = Double.random(in: 0..<1, using: &self)
        let magnitude = (-2 * log(u1)).squareRoot()
        return mean + standardDeviation * magnitude * cos(2 * .pi * u2)
    }
}
