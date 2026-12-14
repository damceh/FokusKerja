/// A square sprite written as rows of characters. `.` is transparent; every other character is
/// a palette key.
struct PixelSprite: Equatable {
    /// Cells per side. Every sprite is `side` rows of `side` characters.
    static let side = 12

    /// A horizontal run of one palette key, so the renderer fills it with one rectangle.
    struct Run: Equatable {
        let row: Int
        let column: Int
        let length: Int
        let key: Character
    }

    let rows: [String]

    init(_ rows: [String]) {
        self.rows = rows
    }

    var isWellFormed: Bool {
        rows.count == Self.side && rows.allSatisfy { $0.count == Self.side }
    }

    /// Every character the sprite uses, transparent cells excluded.
    var keys: Set<Character> {
        Set(rows.joined()).subtracting(["."])
    }

    /// Adjacent cells of the same key merged into runs, in reading order.
    var runs: [Run] {
        var runs: [Run] = []
        for (rowIndex, row) in rows.enumerated() {
            var start = 0
            let cells = Array(row)
            while start < cells.count {
                let key = cells[start]
                var end = start
                while end + 1 < cells.count, cells[end + 1] == key { end += 1 }
                if key != "." {
                    runs.append(Run(row: rowIndex, column: start, length: end - start + 1, key: key))
                }
                start = end + 1
            }
        }
        return runs
    }
}
