import Foundation
import Observation
import SystemConfiguration

/// Where Eyezen Pro is sold and checked. Debug builds use Dodo Payments' test mode, so
/// test purchases and test keys work there and nowhere else.
nonisolated enum ProStore {
    static let price = "$25"

    #if DEBUG
    static let licenseAPI = URL(string: "https://test.dodopayments.com")!
    static let productIDs: Set<String> = ["pdt_0NssSQLkspXFLT8ObHTGv"]
    static let checkoutURL = URL(string: "https://test.checkout.dodopayments.com/buy/pdt_0NssSQLkspXFLT8ObHTGv?quantity=1")!
    #else
    static let licenseAPI = URL(string: "https://live.dodopayments.com")!
    #warning("Set the live-mode Eyezen Pro product ID before shipping; until then no key activates.")
    static let productIDs: Set<String> = []
    static let checkoutURL = URL(string: "https://eyezen.dev/pro")!
    #endif
}

/// Dodo Payments' public license API. It needs no secret: the key itself is the credential,
/// and Dodo enforces how many Macs it may be active on.
nonisolated struct DodoLicenseClient: Sendable {
    var base: URL = ProStore.licenseAPI
    var session: URLSession = .shared

    struct Activation: Equatable, Sendable {
        var instanceID: String
        var productID: String
        var email: String?
    }

    enum Failure: Error, Equatable {
        /// No purchase has this key.
        case unknownKey
        /// The key is already active on another Mac.
        case inUse
        /// Any other answer from Dodo.
        case rejected(status: Int)
        /// Dodo couldn't be reached.
        case offline
    }

    func activate(key: String, deviceName: String) async throws -> Activation {
        struct Response: Decodable {
            struct Customer: Decodable { var email: String? }
            struct Product: Decodable { var product_id: String }
            var id: String
            var customer: Customer?
            var product: Product
        }
        let data = try await post("licenses/activate", ["license_key": key, "name": deviceName])
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else { throw Failure.rejected(status: 200) }
        return Activation(instanceID: response.id, productID: response.product.product_id, email: response.customer?.email)
    }

    func validate(key: String, instanceID: String) async throws -> Bool {
        struct Response: Decodable { var valid: Bool }
        let data = try await post("licenses/validate", ["license_key": key, "license_key_instance_id": instanceID])
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else { throw Failure.rejected(status: 200) }
        return response.valid
    }

    func deactivate(key: String, instanceID: String) async throws {
        _ = try await post("licenses/deactivate", ["license_key": key, "license_key_instance_id": instanceID])
    }

    /// What an unsuccessful status means. Pure, so it's unit-tested.
    static func failure(status: Int) -> Failure {
        switch status {
        case 404: .unknownKey
        case 403, 409, 422: .inUse
        default: .rejected(status: status)
        }
    }

    private func post(_ path: String, _ body: [String: String]) async throws -> Data {
        var request = URLRequest(url: base.appending(path: path), timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw Failure.offline
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw Self.failure(status: status) }
        return data
    }
}

/// Eyezen Pro on this Mac: the free first week, then a license from Dodo Payments.
/// It confirms the license at launch and once a day; offline, a license keeps working for
/// a grace period. Nothing here ever deletes data: without Pro, features lock and come back
/// as they were once it's unlocked.
@Observable
final class LicenseManager {
    private(set) var license: StoredLicense?
    let firstLaunch: Date
    /// Kept current, so the trial ends on time while the app runs.
    private(set) var now: Date
    /// Why Pro locked, when Dodo turned a license off (after a refund, say).
    private(set) var notice: String?

    @ObservationIgnored private let prefs: Preferences
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let client: DodoLicenseClient
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private var timer: Timer?
    #if DEBUG
    /// Demo runs can pin the state: `-EyezenProAccess free|trial|licensed`.
    @ObservationIgnored var forcedAccess: ProAccess? { didSet { sync() } }
    #endif

    private enum Keys {
        static let firstLaunch = "proFirstLaunch"
        static let license = "proLicense"
    }

    init(prefs: Preferences, defaults: UserDefaults = .standard, client: DodoLicenseClient = DodoLicenseClient(),
         clock: @escaping () -> Date = Date.init) {
        self.prefs = prefs
        self.defaults = defaults
        self.client = client
        self.clock = clock
        let start = clock()
        if let saved = defaults.object(forKey: Keys.firstLaunch) as? Date {
            firstLaunch = saved
        } else {
            firstLaunch = start
            defaults.set(start, forKey: Keys.firstLaunch)
        }
        license = defaults.data(forKey: Keys.license).flatMap { try? JSONDecoder().decode(StoredLicense.self, from: $0) }
        now = start
        sync()
    }

    var access: ProAccess {
        #if DEBUG
        if let forcedAccess { return forcedAccess }
        #endif
        return ProRules.access(license: license, firstLaunch: firstLaunch, now: now)
    }

    var isUnlocked: Bool { access.isUnlocked }

    func start() {
        let timer = Timer(timeInterval: 30 * 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 60
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        Task { await revalidate() }
    }

    /// Activates a key on this Mac.
    func activate(key raw: String) async throws {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw DodoLicenseClient.Failure.unknownKey }
        let activation = try await client.activate(key: key, deviceName: Self.deviceName)
        guard ProStore.productIDs.contains(activation.productID) else {
            // Another product's key: give its activation back rather than use it up.
            try? await client.deactivate(key: key, instanceID: activation.instanceID)
            throw ActivationError.otherProduct
        }
        let date = clock()
        save(StoredLicense(key: key, instanceID: activation.instanceID, productID: activation.productID,
                           email: activation.email, activatedAt: date, lastValidatedAt: date))
        notice = nil
    }

    enum ActivationError: Error { case otherProduct }

    /// Asks Dodo whether the license is still good. A clear no removes it; no answer at
    /// all leaves it to the offline grace period.
    func revalidate() async {
        now = clock()
        guard let current = license else { return }
        do {
            if try await client.validate(key: current.key, instanceID: current.instanceID) {
                var confirmed = current
                confirmed.lastValidatedAt = clock()
                save(confirmed)
            } else {
                save(nil)
                notice = "Eyezen Pro was turned off for this license. If that's a mistake, reply to your receipt email."
            }
        } catch {
            sync()
        }
    }

    /// The words for a failed activation.
    static func message(for error: Error) -> String {
        switch error {
        case DodoLicenseClient.Failure.unknownKey:
            "That key doesn't match a purchase. Check it against the email that came with your receipt."
        case DodoLicenseClient.Failure.inUse:
            "This key is already in use on another Mac."
        case DodoLicenseClient.Failure.offline:
            "Couldn't reach the license server. Check your connection and try again."
        case ActivationError.otherProduct:
            "That key is for a different product."
        default:
            "The license server couldn't activate this key just now. Try again in a moment."
        }
    }

    private func tick() {
        now = clock()
        sync()
        if let license, now.timeIntervalSince(license.lastValidatedAt) > 24 * 3600 {
            Task { await revalidate() }
        }
    }

    private func save(_ license: StoredLicense?) {
        self.license = license
        if let license, let data = try? JSONEncoder().encode(license) {
            defaults.set(data, forKey: Keys.license)
        } else {
            defaults.removeObject(forKey: Keys.license)
        }
        sync()
    }

    /// Settings read whether Pro is on, to fall back to the free defaults without it.
    private func sync() {
        let unlocked = isUnlocked
        if prefs.proUnlocked != unlocked { prefs.proUnlocked = unlocked }
    }

    /// The Mac's name as set in System Settings, which Dodo shows next to the activation.
    private static var deviceName: String {
        (SCDynamicStoreCopyComputerName(nil, nil) as String?) ?? "Mac"
    }
}
