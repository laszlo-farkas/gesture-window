import Foundation

/// Explicit top-left global logical points. No AppKit/AX/display handles.
public struct LayoutRect: Equatable {
    public let x, y, width, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }

    fileprivate var valid: Bool {
        [x,y,width,height,maxX,maxY].allSatisfy(\.isFinite) &&
            abs(x) <= 100_000 && abs(y) <= 100_000 &&
            abs(maxX) <= 100_000 && abs(maxY) <= 100_000 &&
            width > 0 && height > 0 && width <= 100_000 && height <= 100_000
    }

    fileprivate func contains(_ other: Self) -> Bool {
        other.x >= x && other.y >= y && other.maxX <= maxX && other.maxY <= maxY
    }

    fileprivate func overlapArea(_ other: Self) -> Double {
        max(0, min(maxX, other.maxX) - max(x, other.x)) *
        max(0, min(maxY, other.maxY) - max(y, other.y))
    }
}

public struct LayoutDisplay: Equatable {
    public let id: String
    public let frame: LayoutRect
    public let visible: LayoutRect
    public let scale: Int
    public init(id: String, frame: LayoutRect, visible: LayoutRect, scale: Int) {
        self.id = id; self.frame = frame; self.visible = visible; self.scale = scale
    }
}

public struct LayoutGrid: Equatable {
    public let columns: [Int]
    public let rows: [Int]
    public let gap: Int
    public init(columns: [Int], rows: [Int], gap: Int = 0) {
        self.columns = columns; self.rows = rows; self.gap = gap
    }
}

public struct LayoutCell: Equatable {
    public let column, row, columnSpan, rowSpan: Int
    public init(column: Int, row: Int, columnSpan: Int = 1, rowSpan: Int = 1) {
        self.column = column; self.row = row; self.columnSpan = columnSpan; self.rowSpan = rowSpan
    }
}

public struct LayoutConstraint: Equatable {
    public let minWidth, minHeight: Double
    public let maxWidth, maxHeight: Double?
    public init(minWidth: Double = 1, minHeight: Double = 1,
                maxWidth: Double? = nil, maxHeight: Double? = nil) {
        self.minWidth = minWidth; self.minHeight = minHeight
        self.maxWidth = maxWidth; self.maxHeight = maxHeight
    }
    fileprivate var valid: Bool {
        (1...100_000).contains(minWidth) && (1...100_000).contains(minHeight) &&
        (maxWidth.map { (minWidth...100_000).contains($0) } ?? true) &&
        (maxHeight.map { (minHeight...100_000).contains($0) } ?? true)
    }
    fileprivate func accepts(_ r: LayoutRect) -> Bool {
        r.width >= minWidth && r.height >= minHeight &&
            (maxWidth.map { r.width <= $0 } ?? true) &&
            (maxHeight.map { r.height <= $0 } ?? true)
    }
}

public struct LayoutMember: Equatable {
    public let id, displayID: String
    public let original: LayoutRect
    public let cell: LayoutCell
    public let constraint: LayoutConstraint
    public init(id: String, displayID: String, original: LayoutRect, cell: LayoutCell,
                constraint: LayoutConstraint = .init()) {
        self.id = id; self.displayID = displayID; self.original = original
        self.cell = cell; self.constraint = constraint
    }
}

public struct LayoutPosition: Equatable {
    public let id: String
    public let frame: LayoutRect
    public init(id: String, frame: LayoutRect) { self.id = id; self.frame = frame }
}

public enum LayoutIssue: Error, Equatable {
    case invalidDisplay, overlappingDisplays, ambiguousDisplay, invalidGrid, invalidCell
    case insufficientSpace, invalidMember, unknownDisplay, constraint(String), overlap(String, String)
    case staleTopology, staleGroup

    public var title: String {
        switch self {
        case .invalidDisplay: "Invalid example display"
        case .overlappingDisplays: "Overlapping display geometry"
        case .ambiguousDisplay: "No unique display"
        case .invalidGrid: "Invalid grid"
        case .invalidCell: "Cell outside the grid"
        case .insufficientSpace: "Not enough drawable space"
        case .invalidMember: "Invalid group member"
        case .unknownDisplay: "Target display unavailable"
        case .constraint(let id): "Size constraint: " + id
        case .overlap(let a, let b): "Overlapping targets: " + a + ", " + b
        case .staleTopology: "Example display topology changed"
        case .staleGroup: "Example group changed; no restore plan"
        }
    }
}

public struct GroupLayoutPlan: Equatable {
    public let displays: [LayoutDisplay]
    public let original: [LayoutPosition]
    public let targets: [LayoutPosition]
    /// Pure optimistic restore proposal; no window mutation or rollback.
    public func restore(current: [LayoutPosition], displays latest: [LayoutDisplay]) -> Result<[LayoutPosition], LayoutIssue> {
        guard latest.count == displays.count, latest.sorted(by: { $0.id < $1.id }) == displays else { return .failure(.staleTopology) }
        guard current.count == targets.count, current.sorted(by: { $0.id < $1.id }) == targets else { return .failure(.staleGroup) }
        return .success(original)
    }
}

public enum LayoutPlanner {
    private static func validID(_ value: String) -> Bool {
        !value.isEmpty && value.utf8.count <= 64 &&
            value.utf8.allSatisfy { (65...90).contains($0) || (97...122).contains($0) ||
                                   (48...57).contains($0) || $0 == 45 || $0 == 95 }
    }

    private static func validate(_ displays: [LayoutDisplay]) throws {
        guard (1...8).contains(displays.count), Set(displays.map(\.id)).count == displays.count else {
            throw LayoutIssue.invalidDisplay
        }
        for d in displays {
            guard validID(d.id), d.frame.valid, d.visible.valid, d.frame.contains(d.visible), [1,2].contains(d.scale)
            else { throw LayoutIssue.invalidDisplay }
        }
        for i in displays.indices {
            for j in displays.indices where j > i {
                guard displays[i].frame.overlapArea(displays[j].frame) == 0 else { throw LayoutIssue.overlappingDisplays }
            }
        }
    }

    /// Largest positive overlap only. Ties and offscreen frames have no guessed display.
    public static func display(containing frame: LayoutRect, in displays: [LayoutDisplay]) throws -> String {
        try validate(displays)
        guard frame.valid else { throw LayoutIssue.invalidMember }
        let overlaps = displays.map { ($0.id, $0.frame.overlapArea(frame)) }
        guard let best = overlaps.map(\.1).max(), best > 0 else { throw LayoutIssue.ambiguousDisplay }
        let winners = overlaps.filter { $0.1 == best }
        guard winners.count == 1 else { throw LayoutIssue.ambiguousDisplay }
        return winners[0].0
    }

    private static func validate(_ grid: LayoutGrid) throws {
        guard (1...6).contains(grid.columns.count), (1...6).contains(grid.rows.count),
              grid.columns.allSatisfy({ (1...100).contains($0) }),
              grid.rows.allSatisfy({ (1...100).contains($0) }), (0...64).contains(grid.gap)
        else { throw LayoutIssue.invalidGrid }
    }

    /// Cumulative weighted integer backing-pixel partition. Inward rounding
    /// stays inside the visible frame including fractional/negative origins.
    private static func segments(start: Double, end: Double, scale: Int,
                                 weights: [Int], gap: Int) throws -> [(Int, Int)] {
        let factor = Double(scale)
        let first = Int(ceil(start * factor)), last = Int(floor(end * factor))
        let padding = gap * scale
        let usable = last - first - padding * (weights.count - 1)
        guard usable >= weights.count else { throw LayoutIssue.insufficientSpace }
        let total = weights.reduce(0, +)
        var prefix = 0
        return try weights.enumerated().map { index, weight in
            let low = first + usable * prefix / total + index * padding
            prefix += weight
            let high = first + usable * prefix / total + index * padding
            guard high > low else { throw LayoutIssue.insufficientSpace }
            return (low, high)
        }
    }

    public static func frame(on display: LayoutDisplay, grid: LayoutGrid, cell: LayoutCell) throws -> LayoutRect {
        try validate([display]); try validate(grid)
        guard cell.column >= 0, cell.row >= 0, cell.column < grid.columns.count, cell.row < grid.rows.count,
              cell.columnSpan > 0, cell.rowSpan > 0,
              cell.columnSpan <= grid.columns.count - cell.column, cell.rowSpan <= grid.rows.count - cell.row
        else { throw LayoutIssue.invalidCell }
        let x = try segments(start: display.visible.x, end: display.visible.maxX,
                             scale: display.scale, weights: grid.columns, gap: grid.gap)
        let y = try segments(start: display.visible.y, end: display.visible.maxY,
                             scale: display.scale, weights: grid.rows, gap: grid.gap)
        let left = x[cell.column].0, top = y[cell.row].0
        let right = x[cell.column + cell.columnSpan - 1].1, bottom = y[cell.row + cell.rowSpan - 1].1
        let scale = Double(display.scale)
        return .init(x: Double(left) / scale, y: Double(top) / scale,
                     width: Double(right-left) / scale, height: Double(bottom-top) / scale)
    }

    /// Atomic calculation only: an invalid or overlapping member produces no
    /// partial target group. Existing actions remain entirely separate.
    public static func plan(displays: [LayoutDisplay], grid: LayoutGrid, members: [LayoutMember]) throws -> GroupLayoutPlan {
        try validate(displays); try validate(grid)
        guard (1...36).contains(members.count), Set(members.map(\.id)).count == members.count else { throw LayoutIssue.invalidMember }
        let sorted = members.sorted { $0.id < $1.id }
        var original: [LayoutPosition] = [], targets: [LayoutPosition] = []
        for m in sorted {
            guard validID(m.id), m.original.valid, m.constraint.valid,
                  displays.contains(where: { $0.frame.overlapArea(m.original) > 0 }) else { throw LayoutIssue.invalidMember }
            guard let display = displays.first(where: { $0.id == m.displayID }) else { throw LayoutIssue.unknownDisplay }
            let target = try frame(on: display, grid: grid, cell: m.cell)
            guard m.constraint.accepts(target) else { throw LayoutIssue.constraint(m.id) }
            for previous in targets where previous.frame.overlapArea(target) > 0 {
                throw LayoutIssue.overlap(previous.id, m.id)
            }
            original.append(.init(id: m.id, frame: m.original))
            targets.append(.init(id: m.id, frame: target))
        }
        return .init(displays: displays.sorted(by: { $0.id < $1.id }), original: original, targets: targets)
    }
}
