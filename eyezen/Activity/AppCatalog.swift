import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum ActivityCategory: String, CaseIterable, Identifiable, Sendable {
    case coding, writing, design, ai, planning, communication, meetings, research, entertainment, utilities, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coding: "Coding"
        case .writing: "Writing"
        case .design: "Design"
        case .ai: "AI chat"
        case .planning: "Planning"
        case .communication: "Communication"
        case .meetings: "Meetings"
        case .research: "Browsing"
        case .entertainment: "Entertainment"
        case .utilities: "Utilities"
        case .other: "Other"
        }
    }

    var symbol: String {
        switch self {
        case .coding: "chevron.left.forwardslash.chevron.right"
        case .writing: "pencil.line"
        case .design: "paintpalette"
        case .ai: "sparkles"
        case .planning: "checklist"
        case .communication: "bubble.left.and.bubble.right"
        case .meetings: "video"
        case .research: "safari"
        case .entertainment: "play.rectangle"
        case .utilities: "wrench.and.screwdriver"
        case .other: "square.grid.2x2"
        }
    }

    var color: Color {
        switch self {
        case .coding: Color(hex: 0x22C55E)
        case .writing: Color(hex: 0xF59E0B)
        case .design: Color(hex: 0xEC4899)
        case .ai: Color(hex: 0x6366F1)
        case .planning: Color(hex: 0xF97316)
        case .communication: Color(hex: 0x3B82F6)
        case .meetings: Color(hex: 0x8B5CF6)
        case .research: Color(hex: 0x06B6D4)
        case .entertainment: Color(hex: 0xEF4444)
        case .utilities: Color(hex: 0x78716C)
        case .other: Color(hex: 0x94A3B8)
        }
    }
}

enum BrowserFamily: Sendable {
    /// Chromium-based browsers share Chrome's AppleScript dictionary.
    case chromium
    case safari
    /// Not scriptable for tabs, like Firefox: the tab is read from the focused window
    /// through Accessibility, its title and, where the browser exposes it, the page address.
    case accessibility

    /// The family a browser's scripting dictionary (its .sdef) points to: Chrome's
    /// `active tab` or Safari's `current tab`, or neither.
    static func from(scriptingDefinition sdef: String?) -> BrowserFamily {
        guard let sdef else { return .accessibility }
        if sdef.contains(#"name="active tab""#) { return .chromium }
        if sdef.contains(#"name="current tab""#) { return .safari }
        return .accessibility
    }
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
        "ai.perplexity.comet": .chromium,
        "com.microsoft.edgemac.Beta": .chromium,
        "com.microsoft.edgemac.Dev": .chromium,
        "com.microsoft.edgemac.Canary": .chromium,
        "com.brave.Browser.nightly": .chromium,
        "com.operasoftware.OperaGX": .chromium,
        "com.apple.Safari": .safari,
        "com.apple.SafariTechnologyPreview": .safari,
        "org.mozilla.firefox": .accessibility,
        "org.mozilla.firefoxdeveloperedition": .accessibility,
        "org.mozilla.nightly": .accessibility,
        "app.zen-browser.zen": .accessibility,
    ]

    /// The browser family of an app, or nil if it isn't a browser. The list above comes
    /// first; any other app counts as a browser if it opens both web links and HTML files
    /// (Comet, Orion, Opera, a fork that shipped last week), and its scripting dictionary
    /// says how to read its tabs. Each app is looked at once.
    static func browserFamily(_ bundleID: String) -> BrowserFamily? {
        if let known = browsers[bundleID] { return known }
        if let found = discoveredBrowsers[bundleID] { return found }
        let found = discoverBrowser(bundleID)
        discoveredBrowsers[bundleID] = found
        return found
    }

    static func isBrowser(_ bundleID: String) -> Bool { browserFamily(bundleID) != nil }

    private static var discoveredBrowsers: [String: BrowserFamily?] = [:]

    private static func discoverBrowser(_ bundleID: String) -> BrowserFamily? {
        // Terminals like iTerm open web links and HTML files too.
        guard !terminals.contains(bundleID), !editors.contains(bundleID),
              let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)?.standardizedFileURL,
              let web = URL(string: "https://example.com") else { return nil }
        let workspace = NSWorkspace.shared
        guard workspace.urlsForApplications(toOpen: web).contains(where: { $0.standardizedFileURL == app }),
              workspace.urlsForApplications(toOpen: .html).contains(where: { $0.standardizedFileURL == app })
        else { return nil }
        return .from(scriptingDefinition: scriptingDefinition(of: app))
    }

    /// The text of an app's scripting dictionary, if it has one.
    private static func scriptingDefinition(of app: URL) -> String? {
        guard let bundle = Bundle(url: app),
              let name = bundle.object(forInfoDictionaryKey: "OSAScriptingDefinition") as? String,
              let resources = bundle.resourceURL else { return nil }
        return try? String(contentsOf: resources.appending(path: name), encoding: .utf8)
    }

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
        terminals.contains(bundleID) || editors.contains(bundleID) || isBrowser(bundleID)
            || appCategory(bundleID) == .writing || appCategory(bundleID) == .design
    }

    // MARK: Categories

    /// What a stretch of activity counts as, from what knows best down:
    /// 1. A Claude Code session is coding.
    /// 2. In a browser, the site: your own choice, then the catalog, and any other site is browsing.
    /// 3. Otherwise the app: your own choice, then the catalog, then browsers are browsing,
    ///    then the kind of app its developer declared, then any other Apple app is a utility.
    /// Other is only for an app that nothing knows anything about.
    static func category(bundleID: String, domain: String?, context: String? = nil,
                         declaredType: String? = nil, overrides: CategoryOverrides = .none) -> ActivityCategory {
        if context != nil { return .coding }
        if let domain {
            return overrides.site(domain) ?? siteCategory(domain) ?? .research
        }
        if let chosen = overrides.apps[bundleID] ?? appCategory(bundleID) { return chosen }
        if isBrowser(bundleID) { return .research }
        if let declared = category(forCategoryType: declaredType) { return declared }
        return bundleID.hasPrefix("com.apple.") ? .utilities : .other
    }

    /// The catalog's category for an app, by bundle ID or a vendor prefix.
    static func appCategory(_ bundleID: String) -> ActivityCategory? {
        bundleCategories[bundleID] ?? bundlePrefixes.first { bundleID.hasPrefix($0.prefix) }?.category
    }

    /// The catalog's category for a site, trying parent domains too: "gist.github.com"
    /// finds "github.com".
    static func siteCategory(_ domain: String) -> ActivityCategory? {
        lookUp(domain, in: domainCategories)
    }

    /// Looks a domain up, then each parent down to the last two labels, longest first.
    static func lookUp<Value>(_ domain: String, in table: [String: Value]) -> Value? {
        if let hit = table[domain] { return hit }
        let labels = domain.split(separator: ".")
        guard labels.count > 2 else { return nil }
        for drop in 1...(labels.count - 2) {
            if let hit = table[labels.dropFirst(drop).joined(separator: ".")] { return hit }
        }
        return nil
    }

    /// The category an app's developer declared in its Info.plist (`LSApplicationCategoryType`),
    /// looked up by bundle ID so it works for past days too. Nil if it declares none or isn't
    /// installed any more.
    static func declaredCategoryType(_ bundleID: String) -> String? {
        if let cached = declaredTypes[bundleID] { return cached }
        let type = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
            .flatMap { Bundle(url: $0)?.object(forInfoDictionaryKey: "LSApplicationCategoryType") as? String }
        declaredTypes[bundleID] = type
        return type
    }

    private static var declaredTypes: [String: String?] = [:]

    /// Apps by bundle ID. Apps not listed fall back to the vendor prefixes below, then to
    /// the category the app declares itself, so this list is for the apps people spend
    /// their days in and the ones that declare nothing or the wrong thing.
    static let bundleCategories: [String: ActivityCategory] = [
        // Coding: editors, terminals, Git, databases, API and container tools.
        "com.apple.dt.Xcode": .coding, "com.apple.iphonesimulator": .coding,
        "com.microsoft.VSCode": .coding, "com.microsoft.VSCodeInsiders": .coding, "com.vscodium": .coding,
        "com.todesktop.230313mzl4w4u92": .coding, "dev.zed.Zed": .coding, "dev.zed.Zed-Preview": .coding,
        "com.sublimetext.4": .coding, "com.sublimetext.3": .coding, "com.sublimemerge": .coding,
        "com.panic.Nova": .coding, "com.exafunction.windsurf": .coding, "com.google.android.studio": .coding,
        "com.apple.Terminal": .coding, "com.googlecode.iterm2": .coding, "com.mitchellh.ghostty": .coding,
        "dev.warp.Warp-Stable": .coding, "net.kovidgoyal.kitty": .coding, "com.github.wez.wezterm": .coding,
        "org.alacritty": .coding, "io.alacritty": .coding, "co.zeit.hyper": .coding, "com.raphaelamorim.rio": .coding,
        "com.github.GitHubClient": .coding, "com.fournova.Tower3": .coding, "com.DanPristupov.Fork": .coding,
        "com.axosoft.gitkraken": .coding, "com.docker.docker": .coding, "com.postmanlabs.mac": .coding,
        "com.tinyapp.TablePlus": .coding, "com.sequel-ace.sequel-ace": .coding, "com.proxyman.NSProxy": .coding,
        "com.xk72.Charles": .coding, "com.kapeli.dashdoc": .coding,

        // AI chat.
        "com.openai.chat": .ai, "com.openai.codex": .ai, "com.anthropic.claudefordesktop": .ai, "ai.perplexity.mac": .ai,

        // Writing: notes, documents and spreadsheets.
        "com.apple.Notes": .writing, "notion.id": .writing, "md.obsidian": .writing, "com.apple.iWork.Pages": .writing,
        "com.apple.iWork.Numbers": .writing, "com.microsoft.Word": .writing, "com.microsoft.Excel": .writing,
        "com.microsoft.onenote.mac": .writing, "com.ulyssesapp.mac": .writing, "pro.writer.mac": .writing,
        "com.apple.TextEdit": .writing, "net.shinyfrog.bear": .writing, "com.lukilabs.lukiapp": .writing,
        "com.agiletortoise.Drafts-OSX": .writing, "com.literatureandlatte.scrivener3": .writing,
        "com.evernote.Evernote": .writing,

        // Design: graphics, slides, video and audio.
        "com.figma.Desktop": .design, "com.bohemiancoding.sketch3": .design, "com.pixelmatorteam.pixelmator.x": .design,
        "com.apple.iWork.Keynote": .design, "com.microsoft.Powerpoint": .design,
        "com.seriflabs.affinitydesigner2": .design, "com.seriflabs.affinityphoto2": .design,
        "com.seriflabs.affinitypublisher2": .design, "org.blenderfoundation.blender": .design,
        "com.apple.FinalCut": .design, "com.apple.logic10": .design, "com.blackmagic-design.DaVinciResolve": .design,

        // Planning: calendars, tasks and project trackers.
        "com.apple.iCal": .planning, "com.apple.reminders": .planning, "com.apple.freeform": .planning,
        "com.culturedcode.ThingsMac": .planning, "com.todoist.mac.Todoist": .planning, "com.linear": .planning,
        "com.flexibits.fantastical2.mac": .planning, "com.omnigroup.OmniFocus3": .planning,
        "com.omnigroup.OmniFocus4": .planning, "com.cron.electron": .planning, "com.TickTick.task.mac": .planning,
        "com.atlassian.trello": .planning,

        // Communication: chat and email.
        "com.tinyspeck.slackmacgap": .communication, "com.apple.mail": .communication, "com.apple.MobileSMS": .communication,
        "com.apple.AddressBook": .communication, "com.hnc.Discord": .communication, "ru.keepcoder.Telegram": .communication,
        "net.whatsapp.WhatsApp": .communication, "org.whispersystems.signal-desktop": .communication,
        "com.superhuman.electron": .communication, "com.microsoft.Outlook": .communication,
        "com.readdle.SparkDesktop": .communication, "com.mimestream.Mimestream": .communication,

        // Meetings.
        "us.zoom.xos": .meetings, "com.microsoft.teams2": .meetings, "com.microsoft.teams": .meetings,
        "com.apple.FaceTime": .meetings, "com.cisco.webexmeetingsapp": .meetings, "Cisco-Systems.Spark": .meetings,

        // Reading and research, shown as Browsing.
        "com.apple.Preview": .research, "com.apple.iBooksX": .research, "com.amazon.Lassen": .research,
        "com.readdle.PDFExpert-Mac": .research, "net.sourceforge.skim-app.skim": .research, "org.zotero.zotero": .research,
        "com.apple.Dictionary": .research, "com.apple.news": .research, "com.ranchero.NetNewsWire-Evergreen": .research,
        "com.adobe.Acrobat.Pro": .research, "com.adobe.Reader": .research,

        // Entertainment.
        "com.spotify.client": .entertainment, "com.apple.Music": .entertainment, "com.apple.TV": .entertainment,
        "com.apple.podcasts": .entertainment, "com.apple.QuickTimePlayerX": .entertainment,
        "org.videolan.vlc": .entertainment, "com.colliderli.iina": .entertainment, "com.valvesoftware.steam": .entertainment,

        // Utilities: the Finder, settings, passwords, launchers and the like.
        "com.apple.finder": .utilities, "com.apple.systempreferences": .utilities, "com.apple.ActivityMonitor": .utilities,
        "com.apple.AppStore": .utilities, "com.apple.Passwords": .utilities, "com.apple.keychainaccess": .utilities,
        "com.apple.Maps": .utilities, "com.1password.1password": .utilities, "com.agilebits.onepassword7": .utilities,
        "com.bitwarden.desktop": .utilities, "com.raycast.macos": .utilities, "com.runningwithcrayons.Alfred": .utilities,
        "com.jamfsoftware.selfservice.mac": .utilities, "com.getdropbox.dropbox": .utilities,
        "com.surteesstudios.Bartender": .utilities, "com.knollsoft.Rectangle": .utilities,
        "com.macpaw.site.theunarchiver": .utilities, "com.electron.wispr-flow": .utilities,
    ]

    /// Vendors whose apps all belong together, checked after the list above.
    static let bundlePrefixes: [(prefix: String, category: ActivityCategory)] = [
        ("com.jetbrains.", .coding), ("com.apple.dt.", .coding), ("com.adobe.", .design), ("io.kandji.", .utilities),
    ]

    /// Sites, matched with their subdomains ("gist.github.com" counts as "github.com").
    /// Any other site counts as browsing.
    static let domainCategories: [String: ActivityCategory] = [
        // Coding: code hosts, docs, package registries and cloud consoles.
        "github.com": .coding, "gitlab.com": .coding, "bitbucket.org": .coding, "stackoverflow.com": .coding,
        "stackexchange.com": .coding, "developer.apple.com": .coding, "developer.mozilla.org": .coding,
        "developer.android.com": .coding, "learn.microsoft.com": .coding, "swift.org": .coding, "python.org": .coding,
        "go.dev": .coding, "rust-lang.org": .coding, "nodejs.org": .coding, "react.dev": .coding, "nextjs.org": .coding,
        "tailwindcss.com": .coding, "localhost": .coding, "127.0.0.1": .coding, "npmjs.com": .coding, "pypi.org": .coding,
        "crates.io": .coding, "pkg.go.dev": .coding, "docs.rs": .coding, "vercel.com": .coding, "netlify.com": .coding,
        "cloudflare.com": .coding, "aws.amazon.com": .coding, "cloud.google.com": .coding, "portal.azure.com": .coding,
        "supabase.com": .coding, "appwrite.io": .coding, "fly.io": .coding, "railway.app": .coding, "render.com": .coding,
        "sentry.io": .coding, "grafana.com": .coding, "grafana.net": .coding, "datadoghq.com": .coding,
        "docker.com": .coding, "circleci.com": .coding, "huggingface.co": .coding, "kaggle.com": .coding,
        "replit.com": .coding, "codesandbox.io": .coding, "codepen.io": .coding, "leetcode.com": .coding,
        "regex101.com": .coding, "platform.openai.com": .coding, "console.anthropic.com": .coding,
        "scalr.io": .coding, "app.terraform.io": .coding,
        // Sign-in walls in front of other sites.
        "cloudflareaccess.com": .utilities, "okta.com": .utilities, "accounts.google.com": .utilities,

        // AI chat.
        "chatgpt.com": .ai, "chat.openai.com": .ai, "claude.ai": .ai, "perplexity.ai": .ai, "gemini.google.com": .ai,
        "aistudio.google.com": .ai, "notebooklm.google.com": .ai, "copilot.microsoft.com": .ai, "grok.com": .ai,
        "chat.mistral.ai": .ai, "chat.deepseek.com": .ai, "poe.com": .ai,

        // Writing.
        "docs.google.com": .writing, "notion.so": .writing, "notion.site": .writing, "coda.io": .writing,
        "overleaf.com": .writing, "hackmd.io": .writing, "quip.com": .writing, "craft.do": .writing,
        "office.com": .writing, "wordpress.com": .writing, "grammarly.com": .writing,

        // Design.
        "figma.com": .design, "dribbble.com": .design, "behance.net": .design, "canva.com": .design,
        "framer.com": .design, "webflow.com": .design, "excalidraw.com": .design, "tldraw.com": .design,
        "spline.design": .design, "mobbin.com": .design, "coolors.co": .design, "fonts.google.com": .design,
        "unsplash.com": .design, "pinterest.com": .design,

        // Planning.
        "linear.app": .planning, "asana.com": .planning, "trello.com": .planning, "atlassian.net": .planning,
        "atlassian.com": .planning, "clickup.com": .planning, "monday.com": .planning, "calendar.google.com": .planning,
        "calendar.notion.so": .planning, "todoist.com": .planning, "height.app": .planning, "airtable.com": .planning,
        "miro.com": .planning, "basecamp.com": .planning, "shortcut.com": .planning, "cal.com": .planning,
        "calendly.com": .planning, "lu.ma": .planning,

        // Communication.
        "mail.google.com": .communication, "outlook.live.com": .communication, "outlook.office.com": .communication,
        "outlook.office365.com": .communication, "slack.com": .communication, "discord.com": .communication,
        "web.whatsapp.com": .communication, "messenger.com": .communication, "web.telegram.org": .communication,
        "linkedin.com": .communication, "x.com": .communication, "twitter.com": .communication,
        "threads.net": .communication, "bsky.app": .communication, "mastodon.social": .communication,
        "facebook.com": .communication,

        // Meetings.
        "meet.google.com": .meetings, "zoom.us": .meetings, "teams.microsoft.com": .meetings,
        "teams.live.com": .meetings, "whereby.com": .meetings, "around.co": .meetings, "webex.com": .meetings,
        "gather.town": .meetings,

        // Reading and research, shown as Browsing (as is any site not listed here).
        "wikipedia.org": .research, "arxiv.org": .research, "scholar.google.com": .research,
        "ncbi.nlm.nih.gov": .research, "medium.com": .research, "substack.com": .research,
        "news.ycombinator.com": .research,

        // Entertainment.
        "youtube.com": .entertainment, "netflix.com": .entertainment, "twitch.tv": .entertainment,
        "reddit.com": .entertainment, "open.spotify.com": .entertainment, "primevideo.com": .entertainment,
        "disneyplus.com": .entertainment, "hulu.com": .entertainment, "max.com": .entertainment,
        "tv.apple.com": .entertainment, "music.apple.com": .entertainment, "music.youtube.com": .entertainment,
        "instagram.com": .entertainment, "tiktok.com": .entertainment, "imdb.com": .entertainment,
        "crunchyroll.com": .entertainment, "soundcloud.com": .entertainment, "vimeo.com": .entertainment,
    ]

    /// True for any of the App Store game categories, such as
    /// `public.app-category.games` or `public.app-category.racing-games`.
    static func isGameCategory(_ categoryType: String?) -> Bool {
        guard let categoryType = categoryType?.lowercased() else { return false }
        return categoryType.hasPrefix("public.app-category.") && categoryType.hasSuffix("games")
    }

    /// For apps we don't know: the App Store category the developer declared in the app's
    /// Info.plist (`LSApplicationCategoryType`). Every App Store category maps somewhere.
    static func category(forCategoryType categoryType: String?) -> ActivityCategory? {
        guard let type = categoryType?.lowercased(), type.hasPrefix("public.app-category.") else { return nil }
        if isGameCategory(type) { return .entertainment }
        switch type.dropFirst("public.app-category.".count) {
        case "developer-tools": return .coding
        case "graphics-design", "photography", "video": return .design
        case "productivity", "business", "finance", "travel": return .planning
        case "social-networking": return .communication
        case "news", "reference", "education", "books", "medical": return .research
        case "entertainment", "music", "sports", "lifestyle", "kids": return .entertainment
        case "utilities", "weather", "healthcare-fitness": return .utilities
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

/// Your own categories for apps and sites, which come before the catalog everywhere.
struct CategoryOverrides: Equatable, Sendable {
    /// Bundle ID → category.
    var apps: [String: ActivityCategory] = [:]
    /// Domain → category. A choice for "github.com" covers "gist.github.com" too.
    var sites: [String: ActivityCategory] = [:]

    static let none = CategoryOverrides()

    func site(_ domain: String) -> ActivityCategory? { AppCatalog.lookUp(domain, in: sites) }

    /// What you chose for this stretch: for the site if it's in a browser, else for the app.
    func chosen(bundleID: String, domain: String?) -> ActivityCategory? {
        if let domain { site(domain) } else { apps[bundleID] }
    }
}
