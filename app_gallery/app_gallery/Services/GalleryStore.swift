import Foundation
import Observation

/// Source de vérité partagée par les onglets et l’atelier local.
@Observable final class GalleryStore {
    private struct Session: Codable {
        let profile: VisitorProfile?
    }

    private(set) var galleries: [Gallery] = []
    private(set) var journal = Journal()
    private(set) var profile: VisitorProfile?
    private(set) var authenticating = false
    private(set) var refreshing = false
    var notice: String?
    private var journalNeedsReload = false
    private let directory: URL
    private var sessionURL: URL { directory.appendingPathComponent("session-v1.json") }
    private func journalURL(for owner: VisitorProfile?) -> URL {
        directory.appendingPathComponent(owner.map { "carnet-\($0.id.uuidString).json" } ?? "carnet-v1.json")
    }
    private var cacheURL: URL { directory.appendingPathComponent("catalogue-v1.json") }
    var language: Language { journal.language }
    var favorites: [Gallery] { journal.favorites.compactMap(gallery) }

    init() {
        directory = URL.applicationSupportDirectory.appending(path: "Cachet", directoryHint: .isDirectory)
        do {
            try restoreSession()
        } catch {
            journalNeedsReload = true
            notice = language("Lecture du carnet impossible.", "Your journal could not be read.")
        }
        // Un cache illisible laisse toujours sa place à la sélection livrée avec l’app.
        if let cached = try? Data(contentsOf: cacheURL), let catalog = try? Catalog.read(cached) {
            galleries = catalog.galleries
        } else if let url = Bundle.main.url(forResource: "catalogue", withExtension: "json"),
                  let data = try? Data(contentsOf: url), let catalog = try? Catalog.read(data) {
            galleries = catalog.galleries
        } else {
            notice = language("Le catalogue est indisponible.", "The catalogue is unavailable.")
        }
    }

    private func restoreSession() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var folder = directory
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try folder.setResourceValues(attributes)
        profile = try read(Session.self, at: sessionURL)?.profile
        journal = try read(Journal.self, at: journalURL(for: profile)) ?? Journal()
        journalNeedsReload = false
    }

    private func read<T: Decodable>(_ type: T.Type, at url: URL) throws -> T? {
        do { return try JSONDecoder().decode(type, from: Data(contentsOf: url)) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return nil }
    }

    private func activate(_ owner: VisitorProfile?) throws {
        let url = journalURL(for: owner)
        let next: Journal
        if let saved = try read(Journal.self, at: url) {
            next = saved
        } else {
            next = Journal(language: language)
            try JSONEncoder().encode(next).write(to: url, options: [.atomic, .completeFileProtection])
        }
        try JSONEncoder().encode(Session(profile: owner)).write(to: sessionURL, options: [.atomic, .completeFileProtection])
        profile = owner
        journal = next
        journalNeedsReload = false
    }

    func authenticate(_ action: AccountAction, email: String, password: String, name: VisitorName) async throws {
        if journalNeedsReload { try restoreSession() }
        guard profile == nil, !authenticating else { throw AccountError.unavailable }
        authenticating = true
        defer { authenticating = false }
        let owner = try await VisitorAccounts.authenticate(action, email: email, password: password, name: name)
        do { try activate(owner) }
        catch { throw action == .register ? AccountError.created : AccountError.unavailable }
    }

    func signOut() {
        do { try activate(nil) }
        catch { notice = language("La déconnexion a échoué. Réessayez.", "Could not sign out. Please try again.") }
    }

    func gallery(_ id: String) -> Gallery? { galleries.first { $0.id == id } }
    func isFavorite(_ g: Gallery) -> Bool { journal.favorites.contains(g.id) }

    /// Publication après écriture atomique : un échec disque ne simule pas un succès à l’écran.
    @discardableResult func edit(_ change: (inout Journal) -> Void) -> Bool {
        do {
            // Si iOS avait verrouillé le fichier, le relire avant toute modification
            // évite de remplacer un carnet existant par son état initial vide.
            if journalNeedsReload {
                let previousOwner = profile?.id
                try restoreSession()
                guard previousOwner == profile?.id else { return false }
            }
            var next = journal
            change(&next)
            try JSONEncoder().encode(next).write(to: journalURL(for: profile), options: [.atomic, .completeFileProtection])
            journal = next
            return true
        } catch {
            notice = language("L’enregistrement a échoué. Réessayez après avoir déverrouillé l’appareil.",
                              "Saving failed. Unlock your device and try again.")
            return false
        }
    }

    func toggleFavorite(_ g: Gallery) {
        edit { j in
            if j.favorites.contains(g.id) { j.favorites.removeAll { $0 == g.id } }
            else { j.favorites.append(g.id) }
        }
    }

    /// L’URL est une option de déploiement. En son absence, toutes les lectures restent locales.
    func refresh() async {
        guard !refreshing,
              let raw = Bundle.main.object(forInfoDictionaryKey: "GalleryCatalogURL") as? String,
              !raw.isEmpty else { return }
        guard let url = URL(string: raw), url.scheme == "https", url.host != nil else {
            notice = language("L’adresse du catalogue doit utiliser HTTPS.", "The catalogue address must use HTTPS.")
            return
        }
        refreshing = true
        defer { refreshing = false }
        do {
            var request = URLRequest(url: url, timeoutInterval: 12)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let catalog = try Catalog.read(data)
            try data.write(to: cacheURL, options: .atomic)
            galleries = catalog.galleries
        } catch {
            if Task.isCancelled { return }
            notice = language("Actualisation impossible. Votre édition reste disponible.",
                              "Refresh failed. Your saved edition is still available.")
        }
    }
}
