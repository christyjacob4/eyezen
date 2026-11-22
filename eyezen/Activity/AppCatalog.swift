import Foundation
import SwiftUI

enum ActivityCategory: String, CaseIterable, Identifiable, Sendable {
    case coding, writing, design, communication, meetings, research, entertainment, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coding: "Coding"
        case .writing: "Writing"
        case .design: "Design"
        case .communication: "Communication"
        case .meetings: "Meetings"
        case .research: "Browsing"
        case .entertainment: "Entertainment"
        case .other: "Other"
        }
    }

    var symbol: String {
        switch self {
        case .coding: "chevron.left.forwardslash.chevron.right"
        case .writing: "pencil.line"
        case .design: "paintpalette"
        case .communication: "bubble.left.and.bubble.right"
        case .meetings: "video"
        case .research: "safari"
        case .entertainment: "play.rectangle"
        case .other: "square.grid.2x2"
        }
    }

    var color: Color {
        switch self {
        case .coding: Color(hex: 0x22C55E)
        case .writing: Color(hex: 0xF59E0B)
        case .design: Color(hex: 0xEC4899)
        case .communication: Color(hex: 0x3B82F6)
        case .meetings: Color(hex: 0x8B5CF6)
        case .research: Color(hex: 0x06B6D4)
        case .entertainment: Color(hex: 0xEF4444)
        case .other: Color(hex: 0x94A3B8)
        }
    }
}

enum BrowserFamily: Sendable {
    /// Chromium-based browsers share Chrome's AppleScript dictionary.
    case chromium
    case safari
    /// Not scriptable for URLs; we fall back to the window title.
    case titleOnly
}

enum AppCatalog {
    static let browsers: [String: BrowserFamily] = [
        "com.google.Chrome": .chromium,
        "com.google.Chrome.beta": .chromium,
        "com.google.Chrome.dev": .chromium,
        "com.google.Chrome.canary": .chromium,
        "org.chromium.Chromium": .chromium,
        "com.brave.Browser": .chromium,
        "com.brave.Browser.beta": .chromium,
        "com.microsoft.edgemac": .chromium,
        "com.vivaldi.Vivaldi": .chromium,
        "com.operasoftware.Opera": .chromium,
        "company.thebrowser.Browser": .chromium,
        "company.thebrowser.dia": .chromium,
        "com.apple.Safari": .safari,
        "com.apple.SafariTechnologyPreview": .safari,
        "org.mozilla.firefox": .titleOnly,
        "org.mozilla.firefoxdeveloperedition": .titleOnly,
        "app.zen-browser.zen": .titleOnly,
    ]

    static let terminals: Set<String> = [
        "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "dev.warp.Warp-Stable",
        "net.kovidgoyal.kitty", "com.github.wez.wezterm", "org.alacritty", "io.alacritty", "co.zeit.hyper",
        "com.raphaelamorim.rio", "dev.zed.Zed",
    ]

    static let editors: Set<String> = [
        "com.apple.dt.Xcode", "com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.todesktop.230313mzl4w4u92",
        "dev.zed.Zed", "com.jetbrains.intellij", "com.jetbrains.pycharm", "com.jetbrains.goland", "com.jetbrains.WebStorm",
        "com.sublimetext.4", "com.panic.Nova", "com.exafunction.windsurf",
    ]

    /// Bundle identifiers whose window titles are useful context.
    static func wantsTitle(_ bundleID: String) -> Bool {
        terminals.contains(bundleID) || editors.contains(bundleID) || browsers[bundleID] != nil
            || bundleCategories[bundleID] == .writing || bundleCategories[bundleID] == .design
    }

    static let bundleCategories: [String: ActivityCategory] = [
        "com.apple.dt.Xcode": .coding, "com.microsoft.VSCode": .coding, "com.microsoft.VSCodeInsiders": .coding,
        "com.todesktop.230313mzl4w4u92": .coding, "dev.zed.Zed": .coding, "com.jetbrains.intellij": .coding,
        "com.jetbrains.pycharm": .coding, "com.jetbrains.goland": .coding, "com.jetbrains.WebStorm": .coding,
        "com.sublimetext.4": .coding, "com.panic.Nova": .coding, "com.exafunction.windsurf": .coding,
        "com.apple.Terminal": .coding, "com.googlecode.iterm2": .coding, "com.mitchellh.ghostty": .coding,
        "dev.warp.Warp-Stable": .coding, "net.kovidgoyal.kitty": .coding, "com.github.wez.wezterm": .coding,
        "org.alacritty": .coding, "io.alacritty": .coding, "com.github.GitHubClient": .coding,
        "com.anthropic.claudefordesktop": .coding, "com.openai.chat": .research,
        "com.apple.Notes": .writing, "notion.id": .writing, "md.obsidian": .writing, "com.apple.iWork.Pages": .writing,
        "com.microsoft.Word": .writing, "com.ulyssesapp.mac": .writing, "pro.writer.mac": .writing,
        "com.linear": .writing, "com.apple.TextEdit": .writing, "net.shinyfrog.bear": .writing,
        "com.figma.Desktop": .design, "com.bohemiancoding.sketch3": .design, "com.adobe.Photoshop": .design,
        "com.adobe.illustrator": .design, "com.pixelmatorteam.pixelmator.x": .design, "com.apple.iWork.Keynote": .design,
        "com.tinyspeck.slackmacgap": .communication, "com.apple.mail": .communication, "com.apple.MobileSMS": .communication,
        "com.hnc.Discord": .communication, "ru.keepcoder.Telegram": .communication, "net.whatsapp.WhatsApp": .communication,
        "com.superhuman.electron": .communication, "com.microsoft.Outlook": .communication,
        "us.zoom.xos": .meetings, "com.microsoft.teams2": .meetings, "com.apple.FaceTime": .meetings,
        "com.cisco.webexmeetingsapp": .meetings,
        "com.spotify.client": .entertainment, "com.apple.Music": .entertainment, "com.apple.TV": .entertainment,
        "com.apple.QuickTimePlayerX": .entertainment, "org.videolan.vlc": .entertainment,
    ]

    static let domainCategories: [String: ActivityCategory] = [
        "github.com": .coding, "gitlab.com": .coding, "stackoverflow.com": .coding, "developer.apple.com": .coding,
        "localhost": .coding, "vercel.com": .coding, "npmjs.com": .coding, "claude.ai": .coding, "linear.app": .coding,
        "docs.google.com": .writing, "notion.so": .writing, "medium.com": .writing,
        "figma.com": .design, "dribbble.com": .design,
        "mail.google.com": .communication, "slack.com": .communication, "app.slack.com": .communication,
        "x.com": .communication, "twitter.com": .communication, "linkedin.com": .communication,
        "meet.google.com": .meetings, "zoom.us": .meetings, "teams.microsoft.com": .meetings,
        "youtube.com": .entertainment, "netflix.com": .entertainment, "twitch.tv": .entertainment,
        "reddit.com": .entertainment, "open.spotify.com": .entertainment, "primevideo.com": .entertainment,
    ]

    static func category(bundleID: String, domain: String?) -> ActivityCategory {
        if let domain {
            if let c = domainCategories[domain] { return c }
            // Try the parent domain, e.g. "gist.github.com" -> "github.com".
            let parts = domain.split(separator: ".")
            if parts.count > 2, let c = domainCategories[parts.suffix(2).joined(separator: ".")] { return c }
            return .research
        }
        if let c = bundleCategories[bundleID] { return c }
        if browsers[bundleID] != nil { return .research }
        return .other
    }

    /// True for any of the App Store game categories, such as
    /// `public.app-category.games` or `public.app-category.racing-games`.
    static func isGameCategory(_ categoryType: String?) -> Bool {
        guard let categoryType = categoryType?.lowercased() else { return false }
        return categoryType.hasPrefix("public.app-category.") && categoryType.hasSuffix("games")
    }

    /// A fallback for apps we don't know, from the category the developer declared
    /// in the app's Info.plist (`LSApplicationCategoryType`).
    static func category(forCategoryType categoryType: String?) -> ActivityCategory? {
        guard let type = categoryType?.lowercased(), type.hasPrefix("public.app-category.") else { return nil }
        if isGameCategory(type) { return .entertainment }
        switch type.dropFirst("public.app-category.".count) {
        case "developer-tools": return .coding
        case "graphics-design", "photography", "video": return .design
        case "social-networking": return .communication
        case "entertainment", "music", "sports": return .entertainment
        case "news", "reference", "education", "books": return .research
        default: return nil
        }
    }

    /// "https://www.github.com/x" -> "github.com". Returns nil for non-web URLs.
    static func domain(from urlString: String?) -> String? {
        guard let urlString, let url = URL(string: urlString), let host = url.host(percentEncoded: false)?.lowercased(),
              ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// Strips browser and app suffixes like " - Google Chrome" from window titles.
    static func cleanTitle(_ title: String?, appName: String) -> String? {
        guard var t = title?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        for suffix in [" - \(appName)", " — \(appName)", " – \(appName)"] where t.hasSuffix(suffix) {
            t = String(t.dropLast(suffix.count))
        }
        // Terminal titles from Claude Code start with a spinner glyph.
        let spinners: Set<Character> = ["✳", "✶", "✻", "✽", "✢", "·", "*", "⠂", "⠐", "⠈", "⠁", "⠄", "⠠", "⠀"]
        while let first = t.first, spinners.contains(first) || first == " " { t.removeFirst() }
        return t.isEmpty ? nil : String(t.prefix(300))
    }
}
