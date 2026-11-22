import Foundation
import Testing
@testable import eyezen

@Suite("Activity insights")
struct ActivityInsightsTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: hour, minute: minute))!
    }

    @Test func aggregatesAppsSitesAndCategories() {
        let records = [
            SegmentRecord(start: at(9), end: at(9, 30), bundleID: "com.apple.dt.Xcode", appName: "Xcode",
                          title: "TimerEngine.swift", category: .coding),
            SegmentRecord(start: at(9, 30), end: at(9, 50), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "PR #12", domain: "github.com", category: .coding),
            SegmentRecord(start: at(9, 50), end: at(10), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "Lo-fi", domain: "youtube.com", category: .entertainment),
            SegmentRecord(start: at(10), end: at(10, 5), bundleID: "com.google.Chrome", appName: "Chrome",
                          title: "PR #13", domain: "github.com", category: .coding),
        ]
        let summary = ActivitySummary.make(from: records, calendar: calendar)

        #expect(summary.total == 65 * 60)
        #expect(summary.apps.map(\.appName) == ["Chrome", "Xcode"])
        #expect(summary.apps[0].duration == 35 * 60)
        #expect(summary.apps[0].details.first?.label == "github.com")
        #expect(summary.domains.map(\.domain) == ["github.com", "youtube.com"])
        #expect(summary.domains[0].duration == 25 * 60)
        #expect(summary.domains[0].topTitle == "PR #12")
        #expect(summary.categories.first?.category == .coding)
        #expect(summary.firstActivity == at(9))
        #expect(summary.lastActivity == at(10, 5))
    }

    @Test func splitsSegmentsAcrossHourBoundaries() {
        let records = [
            SegmentRecord(start: at(9, 40), end: at(11, 10), bundleID: "a", appName: "A", category: .writing),
        ]
        let summary = ActivitySummary.make(from: records, calendar: calendar)
        let byHour = Dictionary(uniqueKeysWithValues: summary.hours.map { ($0.hour, $0.duration) })
        #expect(byHour == [9: 20 * 60, 10: 60 * 60, 11: 10 * 60])
    }

    @Test func emptyInputGivesEmptySummary() {
        let summary = ActivitySummary.make(from: [])
        #expect(summary.total == 0)
        #expect(summary.apps.isEmpty)
    }

    @Test func detailPrefersContextThenDomainThenTitle() {
        var r = SegmentRecord(start: at(9), end: at(10), bundleID: "x", appName: "X", title: "t", category: .other)
        #expect(r.detail == "t")
        r.domain = "github.com"
        #expect(r.detail == "github.com")
        r.context = "Claude Code · eyezen"
        #expect(r.detail == "Claude Code · eyezen")
    }
}

@Suite("App catalog")
struct AppCatalogTests {
    @Test func extractsDomains() {
        #expect(AppCatalog.domain(from: "https://www.github.com/christyjacob4/eyezen") == "github.com")
        #expect(AppCatalog.domain(from: "http://localhost:3000/") == "localhost")
        #expect(AppCatalog.domain(from: "https://Docs.Google.com/document") == "docs.google.com")
        #expect(AppCatalog.domain(from: "chrome://settings") == nil)
        #expect(AppCatalog.domain(from: "") == nil)
        #expect(AppCatalog.domain(from: nil) == nil)
    }

    @Test func categorizesBySiteThenApp() {
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "youtube.com") == .entertainment)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "gist.github.com") == .coding)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: "example.org") == .research)
        #expect(AppCatalog.category(bundleID: "com.google.Chrome", domain: nil) == .research)
        #expect(AppCatalog.category(bundleID: "com.apple.dt.Xcode", domain: nil) == .coding)
        #expect(AppCatalog.category(bundleID: "com.unknown.app", domain: nil) == .other)
    }

    @Test func cleansTitles() {
        #expect(AppCatalog.cleanTitle("Pull requests - Google Chrome", appName: "Google Chrome") == "Pull requests")
        #expect(AppCatalog.cleanTitle("✳ Redesign the menu bar", appName: "Ghostty") == "Redesign the menu bar")
        #expect(AppCatalog.cleanTitle("   ", appName: "X") == nil)
        #expect(AppCatalog.cleanTitle(nil, appName: "X") == nil)
    }

    @Test func knowsBrowserFamilies() {
        #expect(AppCatalog.browsers["com.apple.Safari"] == .safari)
        #expect(AppCatalog.browsers["company.thebrowser.Browser"] == .chromium)
        #expect(AppCatalog.browsers["org.mozilla.firefox"] == .titleOnly)
    }
}
