import SwiftUI

/// "Count … as" for an app or a site, in a row's context menu. Your choice wins over the
/// catalog on every day, past ones included; Automatic goes back to the catalog's.
struct CategoryMenu: View {
    enum Subject {
        case app(bundleID: String, name: String)
        case site(String)
    }

    @Environment(AppModel.self) private var model
    let subject: Subject

    var body: some View {
        Picker(selection: selection) {
            Text("Automatic: \(automatic.title)").tag(ActivityCategory?.none)
            Divider()
            ForEach(ActivityCategory.allCases) { category in
                Label(category.title, systemImage: category.symbol).tag(Optional(category))
            }
        } label: {
            switch subject {
            case .app(_, let name): Text("Count \(name) as")
            case .site(let domain): Text("Count \(domain) as")
            }
        }
        .pickerStyle(.menu)
    }

    private var selection: Binding<ActivityCategory?> {
        Binding {
            let overrides = model.prefs.categoryOverrides
            return switch subject {
            case .app(let bundleID, _): overrides.apps[bundleID]
            case .site(let domain): overrides.sites[domain]
            }
        } set: { category in
            switch subject {
            case .app(let bundleID, _): model.tracker.setCategory(category, forApp: bundleID)
            case .site(let domain): model.tracker.setCategory(category, forSite: domain)
            }
        }
    }

    /// What the catalog says, without your choice.
    private var automatic: ActivityCategory {
        switch subject {
        case .app(let bundleID, _):
            AppCatalog.category(bundleID: bundleID, domain: nil, declaredType: AppCatalog.declaredCategoryType(bundleID))
        case .site(let domain):
            AppCatalog.category(bundleID: "", domain: domain)
        }
    }
}
