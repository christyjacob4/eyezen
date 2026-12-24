import AppKit
import SwiftUI

/// A small "Pro" capsule beside a locked feature. It only shows once the free week is over
/// without a license, and opens the Eyezen Pro page.
struct ProBadge: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.license.isUnlocked {
            Button { model.openSettings(.pro) } label: {
                Label("Pro", systemImage: "lock.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .labelStyle(.titleAndIcon)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Theme.accent.opacity(0.14), in: Capsule())
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
            .help("Part of Eyezen Pro")
        }
    }
}

/// A settings section header with the Pro badge beside it.
struct ProSectionHeader: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            ProBadge()
        }
    }
}

/// A Pro area of the dashboard. Without Pro, the real content sits blurred under an offer
/// to unlock it, so it's clear what's waiting; nothing underneath is lost.
struct ProLocked<Content: View>: View {
    @Environment(AppModel.self) private var model
    let feature: ProFeature
    @ViewBuilder var content: Content

    var body: some View {
        if model.license.isUnlocked {
            content
        } else {
            content
                .blur(radius: 9)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .overlay(alignment: .top) {
                    ProOffer(feature: feature)
                        .padding(.top, 40)
                        .padding(.horizontal, 16)
                }
        }
    }
}

/// The offer on a locked area: what the feature does, and the way to unlock it.
struct ProOffer: View {
    @Environment(AppModel.self) private var model
    let feature: ProFeature

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: feature.symbol)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.accent)
                .frame(width: 42, height: 42)
                .background(Theme.accent.opacity(0.12), in: Circle())
            Text(feature.title)
                .font(.system(size: 15, weight: .semibold))
            Text(feature.blurb)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Unlock Eyezen Pro") { model.openSettings(.pro) }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
                .controlSize(.large)
                .padding(.top, 4)
            Text("\(ProStore.price) once. Every future update included.")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .padding(22)
        .frame(maxWidth: 360)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.cardStroke))
        .shadow(color: .black.opacity(0.08), radius: 18, y: 8)
    }
}

/// The sidebar's reminder of the free week, or the way in once it's over. Hidden with a license.
struct SidebarProButton: View {
    @Environment(AppModel.self) private var model
    @State private var hovering = false

    var body: some View {
        let access = model.license.access
        if access != .licensed {
            Button { model.openSettings(.pro) } label: {
                HStack(spacing: 8) {
                    Image(systemName: access.isUnlocked ? "gift" : "lock.open")
                        .foregroundStyle(Theme.accent)
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(access.isUnlocked ? "Pro free trial" : "Unlock Eyezen Pro")
                            .font(.system(size: 12, weight: .medium))
                        if case .trial(let days) = access {
                            Text(days == 1 ? "Last day" : "\(days) days left")
                                .font(.system(size: 10.5))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(Theme.accent.opacity(hovering ? 0.14 : 0.08),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
        }
    }
}

// MARK: - The Eyezen Pro page

/// Settings › Eyezen Pro: where the free week stands, what Pro adds, and buying or
/// entering a license key.
struct ProPane: View {
    @Environment(AppModel.self) private var model
    @State private var key = ""
    @State private var activating = false
    @State private var error: String?

    var body: some View {
        let license = model.license
        Form {
            Section {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: license.access == .licensed ? "checkmark.seal.fill" : "star.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(headline(license.access)).font(.system(size: 15, weight: .semibold))
                        Text(detail(license.access))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 4)
                if let notice = license.notice, license.access != .licensed {
                    Label(notice, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }

            Section("What Pro adds") {
                ForEach(ProFeature.allCases) { feature in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: feature.symbol)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(feature.title).font(.system(size: 13, weight: .medium))
                            Text(feature.blurb)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            if let stored = license.license {
                Section("License") {
                    if let email = stored.email { LabeledContent("Licensed to", value: email) }
                    LabeledContent("Activated", value: stored.activatedAt.formatted(date: .long, time: .omitted))
                    LabeledContent("Key", value: Self.masked(stored.key))
                }
            } else {
                Section {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(ProStore.price), once").font(.system(size: 15, weight: .semibold))
                            Text("Every future update included.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Buy Eyezen Pro") { NSWorkspace.shared.open(ProStore.checkoutURL) }
                            .buttonStyle(.glassProminent)
                            .tint(Theme.accent)
                            .controlSize(.large)
                    }
                    .padding(.vertical, 4)
                } footer: {
                    Text("You'll get your license key by email right after checkout.")
                }

                Section {
                    HStack(spacing: 8) {
                        // The heading and the prompt already name the field, so its label is for
                        // VoiceOver only, and the key reads from the left like any pasted text.
                        TextField("License key", text: $key, prompt: Text("Paste your license key"))
                            .labelsHidden()
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                            .multilineTextAlignment(.leading)
                            .onSubmit(activate)
                            .disabled(activating)
                        Button(activating ? "Activating…" : "Activate", action: activate)
                            .disabled(activating || key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if let error {
                        Label(error, systemImage: "xmark.octagon.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } header: {
                    Text("Already bought it?")
                } footer: {
                    Text("Your key is in the email from Dodo Payments that came with your receipt.")
                }
            }
        }
        .formStyle(.grouped)
    }

    private func activate() {
        guard !activating else { return }
        activating = true
        error = nil
        Task {
            do {
                try await model.license.activate(key: key)
                key = ""
            } catch {
                self.error = LicenseManager.message(for: error)
            }
            activating = false
        }
    }

    private func headline(_ access: ProAccess) -> String {
        switch access {
        case .licensed: "Eyezen Pro is unlocked"
        case .trial(let days): days == 1 ? "Last day of your free week" : "Your free week: \(days) days left"
        case .free: "Your free week is over"
        }
    }

    private func detail(_ access: ProAccess) -> String {
        switch access {
        case .licensed: "Thank you for supporting Eyezen. Every future update is included."
        case .trial: "Everything in Pro is on until then. Unlock it for good to keep it."
        case .free: "Pro features are locked until you unlock them. Everything you recorded is kept, and comes back when you do."
        }
    }

    /// "ABCD-…-WXYZ": enough to recognise the key without showing it whole.
    static func masked(_ key: String) -> String {
        guard key.count > 8 else { return key }
        return "\(key.prefix(4))…\(key.suffix(4))"
    }
}
