import AppKit
import SwiftData
import SwiftUI
import Testing
@testable import eyezen

/// The real dashboard in a window that's never shown, resized the way a person would.
@MainActor
@Suite("Dashboard window", .serialized)
struct DashboardWindowTests {
    private struct Layout {
        var sidebar: NSRect
        /// How far the page's content sticks out past the space it has.
        var overflow: CGFloat
        var window: CGFloat
    }

    /// One sample store for every case. Pages refresh in the background and can outlive their
    /// window for a moment, so it has to outlive them.
    private static let container = {
        let container = SharedModelContainer.make(inMemory: true)
        DemoMode.seed(container.mainContext)
        return container
    }()

    private func makeModel() -> AppModel {
        let model = AppModel(container: Self.container, defaults: UserDefaults(suiteName: "eyezen.tests.\(UUID().uuidString)")!,
                             claudeRoot: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        model.license.forcedAccess = .licensed
        model.rings.reload()
        return model
    }

    private func makeWindow(_ model: AppModel, width: CGFloat) -> NSWindow {
        let controller = NSHostingController(rootView: DashboardView().environment(model))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 800),
                              styleMask: [.titled, .resizable, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = controller
        window.setContentSize(NSSize(width: width, height: 800))
        return window
    }

    /// Lets SwiftUI load the page and settle, then measures.
    private func measure(_ window: NSWindow) async throws -> Layout {
        for _ in 0..<8 {
            window.contentView?.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(60))
        }
        let content = try #require(window.contentView)
        let split = try #require(content.descendants(of: NSSplitView.self).first { $0.arrangedSubviews.count >= 2 })
        let sidebar = split.arrangedSubviews[0]
        let overflow = content.descendants(of: NSScrollView.self).map { scroll in
            (scroll.documentView?.frame.width ?? 0) - scroll.contentView.bounds.width
        }.max() ?? 0
        return Layout(sidebar: sidebar.convert(sidebar.bounds, to: nil), overflow: overflow, window: content.frame.width)
    }

    /// With and without the margin macOS 26 puts around it.
    private static let sidebarWidths = [DashboardView.sidebarWidth, DashboardView.sidebarWidth + DashboardView.sidebarMargin]

    nonisolated private static let routes = DashboardView.Page.allCases.map(DashboardRoute.page)
        + SettingsPane.allCases.map(DashboardRoute.settings)

    @Test(arguments: routes)
    func shrinkingTheWindowLeavesTheSidebarAlone(route: DashboardRoute) async throws {
        let model = makeModel()
        model.dashboardRoute = route
        let window = makeWindow(model, width: 1400)
        defer { window.close() }
        let widest = try await measure(window).sidebar
        #expect(widest.minX == 0)
        #expect(Self.sidebarWidths.contains(widest.width))
        for width in [DashboardView.minimumWidth, 1100] {
            window.setContentSize(NSSize(width: width, height: 800))
            let layout = try await measure(window)
            #expect(layout.window == width)
            #expect(layout.sidebar == widest, "at \(Int(width))")
            #expect(layout.overflow <= 0.5, "at \(Int(width))")
        }
    }

    /// Down to the room a card has in the narrowest window, less a scroll bar that's always shown.
    @Test func theYearAndTheDayFitTheirCards() {
        let page: CGFloat = 2 * 28, card: CGFloat = 2 * 16, scrollBar: CGFloat = 17
        let narrowest = DashboardView.minimumPageWidth - page - card - scrollBar
        for width in stride(from: narrowest, through: 1100, by: 1) {
            for columns in [53, 54] {
                let (cell, gap) = YearCalendar.metrics(width: width, columns: columns)
                #expect(30 + CGFloat(columns) * (cell + gap) <= width, "a year of \(columns) weeks in \(width)")
            }
            #expect(192 + 24 * (FittedDayPrint.cell(width: width) + 3) <= width, "a day in \(width)")
        }
    }

    /// The close button's centre, down from the window's top, which moves if the toolbar collapses.
    private func closeButtonDrop(_ window: NSWindow) async throws -> CGFloat {
        _ = try await measure(window)
        let button = try #require(window.standardWindowButton(.closeButton))
        let frame = button.convert(button.bounds, to: nil)
        return window.frame.height - frame.midY
    }

    /// Pages without toolbar items used to collapse the toolbar to a plain title bar, and the
    /// window buttons jumped up.
    @Test func theTitleBarIsTheSameHeightOnEveryPage() async throws {
        let model = makeModel()
        let window = makeWindow(model, width: 1100)
        defer { window.close() }
        var drops: [String: CGFloat] = [:]
        for route in Self.routes {
            model.dashboardRoute = route
            drops["\(route)"] = try await closeButtonDrop(window)
        }
        let first = try #require(drops["page(eyezen.DashboardView.Page.today)"])
        for (route, drop) in drops { #expect(abs(drop - first) < 0.5, "\(route): \(drop) against \(first)") }
    }

    @Test func theSidebarCantBeDraggedShutOrResized() async throws {
        let model = makeModel()
        let window = makeWindow(model, width: 1200)
        defer { window.close() }
        let width = try await measure(window).sidebar.width
        // Going to Settings and back swaps what's in the sidebar.
        for route in [DashboardRoute.page(.today), .settings(.general), .page(.activity)] {
            model.dashboardRoute = route
            _ = try await measure(window)
            let split = try #require(window.contentView?.descendants(of: NSSplitView.self).first { $0.arrangedSubviews.count >= 2 })
            let sidebar = try #require((split.delegate as? NSSplitViewController)?.splitViewItems.first)
            #expect(!sidebar.canCollapse, "\(route)")
            #expect(!sidebar.canCollapseFromWindowResize, "\(route)")

            split.setPosition(40, ofDividerAt: 0)
            #expect(try await measure(window).sidebar.width == width)
            split.setPosition(400, ofDividerAt: 0)
            #expect(try await measure(window).sidebar.width == width)
        }
    }
}

private extension NSView {
    func descendants<V: NSView>(of type: V.Type) -> [V] {
        subviews.flatMap { [$0 as? V].compactMap(\.self) + $0.descendants(of: type) }
    }
}
