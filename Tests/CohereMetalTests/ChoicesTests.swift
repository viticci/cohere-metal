import XCTest
@testable import CohereMetal

final class ChoicesTests: XCTestCase {
    func testTheBestPairsComeOutInOrderAndTiesGoToTheLowerToken() {
        let pairs: [(score: Float, token: Int32)] = [(1, 5), (7, 40), (3, 70), (9, 100), (7, 130), (2, 170), (3, 200)]
        let best = pairs.withUnsafeBufferPointer { Engine.best(4, of: $0) }
        XCTAssertEqual(best.map(\.token), [100, 40, 130, 70])
        XCTAssertEqual(best.map(\.score), [9, 7, 7, 3])
        XCTAssertEqual(pairs.prefix(2).withUnsafeBufferPointer { Engine.best(4, of: $0) }.map(\.token), [40, 5])
    }
}
