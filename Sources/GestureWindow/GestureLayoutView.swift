import SwiftUI
import GestureCore

enum RehearsalGridPreset: String, CaseIterable, Identifiable {
    case two = "2×2", threeByTwo = "3×2", three = "3×3", custom = "Custom"
    var id: Self { self }
    func grid(gap: Int, center: Int) -> LayoutGrid {
        switch self {
        case .two: .init(columns: [1,1], rows: [1,1], gap: gap)
        case .threeByTwo: .init(columns: [1,1,1], rows: [1,1], gap: gap)
        case .three: .init(columns: [1,1,1], rows: [1,1,1], gap: gap)
        case .custom: .init(columns: [1,center,1], rows: [1,2], gap: gap)
        }
    }
}

enum LayoutRehearsalScenario: String, CaseIterable, Identifiable {
    case normal = "Valid group", constraint = "Size constraint", overlap = "Overlap"
    var id: Self { self }
}

/// Pure invented geometry, never querying screens or AX windows.
struct GestureLayoutView: View {
    @State private var preset: RehearsalGridPreset
    @State private var scenario: LayoutRehearsalScenario
    @State private var gap = 16
    @State private var center = 2

    init(preset: RehearsalGridPreset = .threeByTwo, scenario: LayoutRehearsalScenario = .normal) {
        _preset = State(initialValue: preset)
        _scenario = State(initialValue: scenario)
    }

    private let displays: [LayoutDisplay] = [
        .init(id: "Secondary", frame: .init(x: -1440, y: 160, width: 1440, height: 900),
              visible: .init(x: -1440, y: 184, width: 1440, height: 852), scale: 2),
        .init(id: "Wide", frame: .init(x: 0, y: 0, width: 2560, height: 1440),
              visible: .init(x: 0, y: 48, width: 2560, height: 1350), scale: 1)
    ]
    private var grid: LayoutGrid { preset.grid(gap: gap, center: center) }

    private var outcome: Result<GroupLayoutPlan, LayoutIssue> {
        let g = grid
        let a = LayoutCell(column: 0, row: 0, rowSpan: g.rows.count)
        let b = scenario == .overlap ? a : LayoutCell(column: 1, row: 0, columnSpan: g.columns.count-1, rowSpan: g.rows.count)
        let members: [LayoutMember] = [
            .init(id: "A", displayID: "Wide", original: .init(x: 200,y: 180,width: 600,height: 500),
                  cell: a, constraint: .init(minWidth: scenario == .constraint ? 2200 : 240, minHeight: 180)),
            .init(id: "B", displayID: "Wide", original: .init(x: 920,y: 220,width: 880,height: 600),
                  cell: b, constraint: .init(minWidth: 240, minHeight: 180)),
            .init(id: "C", displayID: "Secondary", original: .init(x: -1300,y: 260,width: 540,height: 400),
                  cell: .init(column: 0, row: 0, columnSpan: g.columns.count, rowSpan: 1),
                  constraint: .init(minWidth: 240, minHeight: 180))
        ]
        do { return .success(try LayoutPlanner.plan(displays: displays, grid: g, members: members)) }
        catch let issue as LayoutIssue { return .failure(issue) }
        catch { return .failure(.invalidGrid) }
    }

    var body: some View {
        let result = outcome
        let targets = (try? result.get())?.targets ?? []
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Layout rehearsal", systemImage: "rectangle.split.3x3").font(.headline)
                Spacer()
                Text("Preview only").font(.caption.weight(.medium))
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(.primary.opacity(0.06), in: Capsule())
            }
            Text("Explore custom grids and a three-window group across two invented displays. No real window, display, or saved layout is read or changed.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Picker("Grid", selection: $preset) {
                ForEach(RehearsalGridPreset.allCases) { Text($0.rawValue).tag($0) }
            }
            .labelsHidden().pickerStyle(.segmented)
            Stepper("Gap: \(gap) pt", value: $gap, in: 0...64, step: 4)
            if preset == .custom {
                Stepper("Column weights: 1 : \(center) : 1", value: $center, in: 1...4)
                Text("Row weights: 1 : 2").font(.caption).foregroundStyle(.secondary)
            }
            Picker("Example group", selection: $scenario) {
                ForEach(LayoutRehearsalScenario.allCases) { Text($0.rawValue).tag($0) }
            }
            LayoutMiniature(displays: displays, grid: grid, targets: targets)
                .frame(height: 182)
            HStack {
                Label("Secondary · 2×", systemImage: "display")
                Spacer()
                Label("Wide · 1×", systemImage: "display")
            }.font(.caption).foregroundStyle(.secondary)
            Divider()
            switch result {
            case .success(let plan):
                Label("3-window proposal ready", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(.green)
                Text("All target rectangles fit the invented constraints. Restore rehearsal checks the exact group and topology before proposing original frames.")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if case .success = plan.restore(current: plan.targets, displays: displays) {
                    Text("Unchanged sample restore: accepted").font(.caption).foregroundStyle(.secondary)
                }
            case .failure(let issue):
                Label(issue.title, systemImage: "exclamationmark.triangle.fill")
                    .font(.headline).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                Text("No partial group proposal. Change the example to inspect a valid plan.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text("Illustrative geometry only. Actual app constraints, screen configuration, movement, animation and rollback need separate verification.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.08)))
    }
}

private struct LayoutMiniature: View {
    let displays: [LayoutDisplay]
    let grid: LayoutGrid
    let targets: [LayoutPosition]
    var body: some View {
        GeometryReader { proxy in
            let factor = min((proxy.size.width - 24) / 4000, (proxy.size.height - 24) / 1440)
            let baseX = (proxy.size.width - 4000 * factor) / 2
            let baseY = (proxy.size.height - 1440 * factor) / 2
            let transform: (LayoutRect) -> CGRect = { r in
                CGRect(x: baseX + (r.x + 1440) * factor, y: baseY + r.y * factor,
                       width: r.width * factor, height: r.height * factor)
            }
            ZStack(alignment: .topLeading) {
                ForEach(displays, id: \.id) { display in
                    let outer = transform(display.frame), visible = transform(display.visible)
                    RoundedRectangle(cornerRadius: 5).fill(.primary.opacity(0.07))
                        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.primary.opacity(0.25)))
                        .frame(width: outer.width, height: outer.height).position(x: outer.midX, y: outer.midY)
                    Rectangle().strokeBorder(.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3,3]))
                        .frame(width: visible.width, height: visible.height).position(x: visible.midX, y: visible.midY)
                    ForEach(0..<(grid.columns.count * grid.rows.count), id: \.self) { i in
                        if let rect = try? LayoutPlanner.frame(on: display, grid: grid,
                                                               cell: .init(column: i % grid.columns.count, row: i / grid.columns.count)) {
                            let cell = transform(rect)
                            Rectangle().strokeBorder(.secondary.opacity(0.28))
                                .frame(width: cell.width, height: cell.height).position(x: cell.midX, y: cell.midY)
                        }
                    }
                }
                ForEach(targets, id: \.id) { target in
                    let rect = transform(target.frame)
                    let color: Color = target.id == "A" ? .blue : target.id == "B" ? .teal : .purple
                    RoundedRectangle(cornerRadius: 4).fill(color.opacity(0.45))
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(color.opacity(0.9), lineWidth: 1))
                        .overlay(Text(target.id).font(.caption.weight(.bold)).foregroundStyle(.primary))
                        .frame(width: rect.width, height: rect.height).position(x: rect.midX, y: rect.midY)
                }
            }
        }
        .background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel("Illustrative mixed-scale layout proposal")
    }
}
