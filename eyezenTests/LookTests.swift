import AppKit
import SwiftUI
import Testing
@testable import eyezen

/// The dot pictures and the inks they're drawn in.
@MainActor
@Suite("Look")
struct LookTests {
    // MARK: Pictures

    @Test func picturesLoadAndUseOnlyKnownInks() {
        for art in [DotArt.cat, .peekingCat, .questionCat, .faraway, .padlock] {
            #expect(art.rows.count > 1)
            #expect(Set(art.rows.map(\.count)).count == 1)
            #expect(Set(art.rows.joined()).isSubset(of: Set(".kcspgdy")))
        }
    }

    @Test func stampingShowsWhatsUnderneathOrClearsIt() {
        let rows = ["kkkk", "kkkk", "kkkk"]
        let stamped = Dots.stamp(rows, DotArt.Patch(x: 1, y: 1, rows: ["y._", "s"]))
        #expect(stamped == ["kkkk", "kyk.", "kskk"])
    }

    @Test func aPatchThatRunsOffTheEdgeIsCutOff() {
        #expect(Dots.stamp(["kk", "kk"], DotArt.Patch(x: 1, y: 1, rows: ["yyy", "yyy"])) == ["kk", "ky"])
    }

    @Test func digitsAreADotApart() {
        #expect(Dots.lit("8").width == 5)
        #expect(Dots.lit("12:18").width == 25)
        #expect(Dots.lit("").width == 0)
        #expect(Dots.lit("88").dots.allSatisfy { $0.x < 11 && $0.y < 7 })
    }

    // MARK: The hour, a dot a minute

    @Test func anHourIsSixtyDotsWhateverTheRhythm() {
        for config in [TimerConfig(focus: 20 * 60, shortBreak: 20, longBreak: 300, longBreakEvery: 3),
                       TimerConfig(focus: 25 * 60, shortBreak: 300, longBreak: 900, longBreakEvery: 4),
                       TimerConfig(focus: 180 * 60, shortBreak: 600, longBreak: nil, longBreakEvery: 1),
                       TimerConfig(focus: 60, shortBreak: 5, longBreak: nil, longBreakEvery: 1)] {
            #expect(HourOfDots.minutes(config).count == 60)
        }
    }

    @Test func anHourShowsWhenTheBreaksFall() {
        // 25 minutes on and 5 off, twice.
        let pomodoro = HourOfDots.minutes(TimerConfig(focus: 25 * 60, shortBreak: 300, longBreak: 900, longBreakEvery: 4))
        #expect(pomodoro.indices.filter { pomodoro[$0] } == Array(25..<30) + Array(55..<60))
        // A break too short for a dot of its own still marks its minute.
        let eyeCare = HourOfDots.minutes(TimerConfig(focus: 20 * 60, shortBreak: 20, longBreak: 300, longBreakEvery: 3))
        #expect(eyeCare.indices.filter { eyeCare[$0] } == [19, 39])
    }

    // MARK: The exercises

    @Test(arguments: LookTests.styles)
    func anExerciseIsNeverABlankScreen(style: GuideStyle) {
        for t in stride(from: 0.0, to: 40, by: 0.5) + [CalmGuides.stillMoment(style)] {
            #expect(dots(style, t).contains { $0.size > 0.06 }, "\(style) at \(t) seconds")
        }
    }

    @Test func theEyeToFollowReachesEveryCorner() {
        var seen: Set<String> = []
        for t in stride(from: 0.0, to: 60, by: 0.25) {
            let dot = dots(.movement, t).filter { $0.color == CalmInks.onDark.accent }
            guard !dot.isEmpty else { continue }
            let x = dot.map { Double($0.x) }.reduce(0, +) / Double(dot.count), y = dot.map { Double($0.y) }.reduce(0, +) / Double(dot.count)
            if abs(x - Self.columns / 2) > 12 { seen.insert(x < Self.columns / 2 ? "left" : "right") }
            if abs(y - Double(ExerciseGuideView.rows) / 2) > 8 { seen.insert(y < Double(ExerciseGuideView.rows) / 2 ? "up" : "down") }
        }
        #expect(seen == ["left", "right", "up", "down"])
    }

    /// A guide never jumps: a thirtieth of a second later, about as much is lit, as a share of the most it ever lights.
    /// The blink may change more as the lids snap shut, and so may the disc that shrinks to a point.
    @Test(arguments: LookTests.styles)
    func aGuideHoldsStillFromOneFrameToTheNext(style: GuideStyle) {
        let allowed = switch style {
        case .blink: 0.12
        case .nearFar: 0.06
        default: 0.04
        }
        let times = Array(stride(from: 0.0, to: 60, by: 0.1))
        let most = times.map { litArea(style, $0) }.max() ?? 1
        for t in times {
            let change = abs(litArea(style, t + 1 / 30) - litArea(style, t))
            #expect(change < allowed * most, "\(style) at \(t) seconds changed by \(change / most)")
        }
    }

    // MARK: The cat

    @Test func theCatsEyesFollowAndShut() {
        let left = CatEyes.stamped(look: CGPoint(x: -1, y: 0), lid: 0), right = CatEyes.stamped(look: CGPoint(x: 1, y: 0), lid: 0)
        #expect(left != right)
        #expect(left.joined().contains("y"))
        let shut = CatEyes.stamped(look: .zero, lid: 1)
        #expect(!shut.joined().contains("y"))
        #expect(shut.map(\.count) == DotArt.peekingCat.rows.map(\.count))
    }

    // MARK: Inks

    @Test func supportingTextIsReadableOnEveryGround() {
        for paint in [Paint.cream, Paint.sky, Paint.pale, Paint.leaf, Paint.sun] {
            #expect(contrast(Paint.ink, on: paint, strength: QuietInk.softStrength) >= 4.5)
        }
        for paint in [Paint.cream, Paint.sky, Paint.pale, Paint.sun] {
            #expect(contrast(Paint.ink, on: paint, strength: QuietInk.faintStrength) >= 4.5)
        }
        #expect(contrast(Paint.cream, on: Paint.ink, strength: QuietInk.faintStrength) >= 4.5)
        #expect(contrast(Paint.leafText, on: Paint.cream, strength: 1) >= 4.5)
    }

    // MARK: Shared pictures

    /// An HDR app icon in a card once made the whole picture HDR, and dim in most other apps.
    @Test func sharedPicturesArePlainColour() throws {
        let card = AppIcon(bundleID: "com.apple.finder", size: 20).frame(width: 60, height: 40).background(Paint.cream)
        let image = try #require(FocusCardRenderer.picture(card, size: CGSize(width: 60, height: 40), scale: 2))
        let data = try #require(FocusCardRenderer.png(image))
        let picture = try #require(NSBitmapImageRep(data: data))
        #expect(picture.pixelsWide == 120)
        #expect(picture.bitsPerSample == 8)
        #expect(picture.colorSpace == .sRGB)
        // The cream behind the icon, as it's written in the file.
        var corner = [Int](repeating: 0, count: picture.samplesPerPixel)
        picture.getPixel(&corner, atX: 1, y: 1)
        for (written, cream) in zip(corner, [0xFF, 0xF9, 0xEC]) { #expect(abs(written - cream) <= 1) }
    }

    // MARK: Helpers

    nonisolated static let styles: [GuideStyle] = [.distance, .blink, .movement, .nearFar, .breathe, .stretch, .hydrate, .walk]
    private static let columns = 64.0

    private func dots(_ style: GuideStyle, _ t: Double) -> [DotField.Dot] {
        ExerciseGuideView.dots(style, at: t, columns: Int(Self.columns), rows: ExerciseGuideView.rows, inks: .onDark).dots
    }

    /// How much of the picture is lit, in cells.
    private func litArea(_ style: GuideStyle, _ t: Double) -> Double {
        dots(style, t).reduce(0) { $0 + Double($1.size * $1.size) }
    }

    /// WCAG contrast of an ink, thinned, on a flat colour.
    private func contrast(_ ink: Color, on paint: Color, strength: Double) -> Double {
        func channels(_ color: Color) -> [Double] {
            let c = NSColor(color).usingColorSpace(.sRGB)!
            return [c.redComponent, c.greenComponent, c.blueComponent].map(Double.init)
        }
        func luminance(_ c: [Double]) -> Double {
            let l = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
        }
        let ground = channels(paint)
        let text = zip(channels(ink), ground).map { $0 * strength + $1 * (1 - strength) }
        let pair = [luminance(text), luminance(ground)].sorted()
        return (pair[1] + 0.05) / (pair[0] + 0.05)
    }
}
