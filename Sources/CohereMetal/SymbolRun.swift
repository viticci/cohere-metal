import Foundation

/// A decoder can get stuck on a symbol: it writes "_" until its steps run out, and the words that follow are lost.
/// These find such a run in a chunk's tokens and choose how to leave it (Engine.decode does the rest).
enum SymbolRun {
    /// The most times in a row the text may have the same symbol. In 87,000 public clips, the longest run that wasn't a
    /// stuck decoder was 6, and the shortest stuck one 427.
    static let longest = 16
    /// After this many ways out in one chunk, the decoder runs on, to its length cap if need be.
    static let maxWaysOut = 8

    /// Where the first run longer than `longest` starts, looking only at `tokens[range]`.
    static func start(in tokens: UnsafePointer<Int32>, _ range: Range<Int>, isSymbol: (Int) -> Bool) -> Int? {
        var start = range.lowerBound
        for i in range {
            if tokens[i] != tokens[start] {
                start = i
            } else if i - start == longest, isSymbol(Int(tokens[i])) {
                return start
            }
        }
        return nil
    }

    /// How to leave a run of `symbol`: write a word (or the end token) in place of the first one, or after it. `before`
    /// and `after` are the scores at those two places. It takes the place where the symbol won by less, which keeps the
    /// "_" of "service_port". Another symbol is no way out: the decoder gets stuck again right after it.
    static func wayOut(of symbol: Int, before: UnsafeBufferPointer<Float>, after: UnsafeBufferPointer<Float>,
                       isSymbol: (Int) -> Bool) -> (keepsOne: Bool, token: Int) {
        func bestWord(_ scores: UnsafeBufferPointer<Float>) -> (token: Int, behind: Float) {
            var best = (token: symbol, score: -Float.infinity)
            for (token, score) in scores.enumerated() where score > best.score && !isSymbol(token) { best = (token, score) }
            return (best.token, scores[symbol] - best.score)
        }
        let first = bestWord(before), second = bestWord(after)
        return first.behind < second.behind ? (false, first.token) : (true, second.token)
    }
}
