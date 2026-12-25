import XCTest
@testable import CohereMetal

/// Tokens: 0 end, 1 "_", 2 "service", 3 "port", 4 "no", 5 "-".
final class SymbolRunTests: XCTestCase {
    private let isSymbol: (Int) -> Bool = { $0 == 1 || $0 == 5 }

    func testOnlyALongRunOfOneSymbolIsStuck() {
        func start(_ tokens: [Int32]) -> Int? { SymbolRun.start(in: tokens, 0..<tokens.count, isSymbol: isSymbol) }
        let most = SymbolRun.longest
        XCTAssertEqual(start([2] + Array(repeating: 1, count: most + 1)), 1)
        XCTAssertEqual(start([2] + Array(repeating: 1, count: most + 1) + [3]), 1)
        XCTAssertNil(start([2] + Array(repeating: 1, count: most) + [3]))
        XCTAssertNil(start([2] + Array(repeating: 4, count: most * 3)))
    }

    func testTheWayOutIsAWordWhereTheSymbolWonByLess() {
        func way(_ before: [Float], _ after: [Float]) -> (keepsOne: Bool, token: Int) {
            before.withUnsafeBufferPointer { b in
                after.withUnsafeBufferPointer { SymbolRun.wayOut(of: 1, before: b, after: $0, isSymbol: isSymbol) }
            }
        }
        // "service_" and then nearly "port": keep one "_". The "-" that scores even higher is no way out.
        XCTAssertTrue(way([0, 9, 0, 2, 1, 0], [0, 9, 0, 7, 1, 8]) == (true, 3))
        // Nearly "port" at once: no "_" at all.
        XCTAssertTrue(way([0, 9, 0, 8, 1, 0], [0, 9, 0, 2, 1, 0]) == (false, 3))
    }
}
