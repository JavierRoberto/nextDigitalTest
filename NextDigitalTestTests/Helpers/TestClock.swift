import Foundation
import os

final class TestClock: Sendable {
    private let currentDate: OSAllocatedUnfairLock<Date>

    init(initialDate: Date = Date(timeIntervalSince1970: 1_700_000_000)) {
        self.currentDate = OSAllocatedUnfairLock(initialState: initialDate)
    }

    func now() -> Date {
        currentDate.withLock { $0 }
    }

    func advance(by seconds: TimeInterval) {
        currentDate.withLock { date in
            date = date.addingTimeInterval(seconds)
        }
    }
}
