import Foundation
import CoreLocation

/// Le français et l’anglais voyagent ensemble dans le catalogue pour permettre
/// un changement de langue instantané, y compris hors connexion.
struct Copy: Codable, Hashable {
    let fr: String
    let en: String
}

enum Language: String, Codable, CaseIterable {
    case fr, en
    var locale: Locale { Locale(identifier: self == .fr ? "fr_FR" : "en_GB") }
    func callAsFunction(_ fr: String, _ en: String) -> String { self == .fr ? fr : en }
    func callAsFunction(_ copy: Copy) -> String { self(copy.fr, copy.en) }

    /// Les horaires éditoriaux restent ceux de Paris, même pour un voyageur étranger.
    func date(_ value: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = Paris.timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: value)
    }
}

enum Paris {
    static let timeZone = TimeZone(identifier: "Europe/Paris")!
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

struct Gallery: Codable, Identifiable, Hashable {
    let id, name, area, artist, image, address: String
    let district: Int
    let latitude, longitude: Double
    let discipline, exhibition, introduction, event: Copy
    let languages: [String]
    let weekdays: [Int]   // Numérotation Calendar : dimanche = 1.
    let opens, closes: Int // Minutes écoulées depuis minuit à Paris.
    let opening, ending: Date
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    func acceptsVisit(at date: Date) -> Bool {
        let parts = Paris.calendar.dateComponents([.weekday, .hour, .minute], from: date)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return weekdays.contains(parts.weekday ?? 0) && (opens..<closes).contains(minutes)
    }

    func hours(_ language: Language) -> String {
        func hour(_ minutes: Int) -> String {
            if language == .fr && minutes % 60 == 0 { return "\(minutes / 60) h" }
            return String(format: "%d:%02d", minutes / 60, minutes % 60)
        }
        return "\(hour(opens)) – \(hour(closes))"
    }

    func days(_ language: Language) -> String {
        let names = language == .fr ? ["dim.", "lun.", "mar.", "mer.", "jeu.", "ven.", "sam."] :
                                      ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let days = weekdays.sorted()
        if let first = days.first, let last = days.last, days.count > 2, days == Array(first...last) {
            return "\(names[first - 1]) – \(names[last - 1])"
        }
        return days.map { names[$0 - 1] }.joined(separator: ", ")
    }
}

struct Catalog: Codable {
    let version: Int
    let galleries: [Gallery]

    /// Une réponse partielle ou ambiguë ne doit jamais remplacer la dernière édition lisible.
    static func read(_ data: Data) throws -> Catalog {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let value = try decoder.decode(Self.self, from: data)
        guard value.version == 1, !value.galleries.isEmpty,
              Set(value.galleries.map(\.id)).count == value.galleries.count,
              value.galleries.allSatisfy({ g in
                  !g.id.isEmpty && !g.name.isEmpty && (1...20).contains(g.district) &&
                  g.opening <= g.ending && g.opens >= 0 && g.opens < g.closes && g.closes <= 1440 &&
                  !g.weekdays.isEmpty && g.weekdays.allSatisfy((1...7).contains) &&
                  CLLocationCoordinate2DIsValid(g.coordinate)
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return value
    }
}

enum VisitStatus: String, Codable { case requested, confirmed, declined }

struct VisitRequest: Codable, Identifiable {
    var id = UUID()
    let galleryID: String
    let date: Date
    var status: VisitStatus = .requested
}

struct Subscription: Codable {
    let email: String
    let consentDate: Date
}

/// Les identifiants stables relient le carnet à une édition du catalogue.
struct Journal: Codable {
    var language = Language.fr
    var favorites: [String] = []
    var artists: Set<String> = []
    var stamps: [String: Date] = [:]
    var subscriptions: [String: Subscription] = [:]
    var requests: [VisitRequest] = []
}
