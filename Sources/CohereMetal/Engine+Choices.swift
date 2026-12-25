import Metal

extension Engine {
    /// A token the decoder considered at some place, and how much lower it scored than the best one there (in logits).
    public struct Choice: Equatable, Sendable {
        public let token: Int
        public let gap: Float
        public init(token: Int, gap: Float) { self.token = token; self.gap = gap }
    }

    /// One decoded stretch of the audio (35 s at most), while the decoder can still go on from any place in it.
    /// Valid only inside the `revise` closure that receives it.
    public struct Decoded {
        /// The text's tokens, without the end token.
        public let tokens: [Int]
        /// The token that ends a text.
        public let end: Int
        let engine: Engine, prompt: Int, audioRows: Int

        /// The close second choices for `tokens[place]`, best first: up to three. The output layer reports only the best
        /// token of each of its threadgroups (32 neighbours), so two close tokens with neighbouring ids count as one.
        public func choices(at place: Int) -> [Choice] { engine.choices(for: tokens[place], at: prompt + place) }

        /// The text of any tokens.
        public func text(_ tokens: [Int]) -> String { engine.detok.decode(tokens) }

        /// The best token after `token`, were `token` written at `place` instead. The text before `place` must be the one
        /// written last: ask for places from the end of the text to its start, or one after another.
        public func next(after token: Int, at place: Int) throws -> Int {
            let position = prompt + place
            guard position + 1 < engine.maxLen else { return end }
            return try engine.step(token, at: position, S: audioRows)
        }
    }

    /// Turns a decoded stretch into its text. It may ask for the close second choices and try them.
    public typealias Revision = (Decoded) throws -> String

    /// Bytes of the output layer's (score, token) pairs for one step: the best token of each of its threadgroups.
    var pairBytes: Int { (cfg.decoder.vocab + dec.head.perGroup - 1) / dec.head.perGroup * MemoryLayout<(Float, Int32)>.stride }

    private func choices(for token: Int, at position: Int) -> [Choice] {
        guard let kept = keptPairs else { return [] }
        let pairs = UnsafeBufferPointer(
            start: (kept.contents() + position * pairBytes).assumingMemoryBound(to: (score: Float, token: Int32).self),
            count: pairBytes / 8)
        let best = Self.best(4, of: pairs)
        // Another token was written than the best one: this place was a way out of a symbol run.
        guard Int(best[0].token) == token else { return [] }
        return best.dropFirst().map { Choice(token: Int($0.token), gap: best[0].score - $0.score) }
    }

    /// The `count` best pairs, best first; a tie goes to the lower token, as in dec_next.
    static func best(_ count: Int, of pairs: UnsafeBufferPointer<(score: Float, token: Int32)>) -> ArraySlice<(score: Float, token: Int32)> {
        var best: [(score: Float, token: Int32)] = []
        for pair in pairs {
            func beats(_ other: (score: Float, token: Int32)) -> Bool {
                pair.score > other.score || pair.score == other.score && pair.token < other.token
            }
            if best.count == count, !beats(best[count - 1]) { continue }
            best.insert(pair, at: best.firstIndex(where: beats) ?? best.count)
            if best.count > count { best.removeLast() }
        }
        return best[...]
    }
}
