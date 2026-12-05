import SwiftUI

enum GalleryForm: String, Identifiable { case visit, newsletter; var id: String { rawValue } }

/// Feuillet de demande. Le consentement est propre à la galerie ; les créneaux
/// sont calculés dans le fuseau parisien et contrôlés de nouveau à la validation.
struct GalleryFormView: View {
    let gallery: Gallery
    let kind: GalleryForm
    @Environment(GalleryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var day = Date()
    @State private var chosen: Date?
    @State private var email = ""
    @State private var consent = false
    private var l: Language { store.language }
    private var slots: [Date] {
        let calendar = Paris.calendar
        let midnight = calendar.startOfDay(for: day)
        return stride(from: gallery.opens, to: gallery.closes, by: 30).compactMap { minute in
            guard let value = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: midnight),
                  value > Date(), gallery.acceptsVisit(at: value) else { return nil }
            return value
        }
    }
    private var activeRequest: VisitRequest? {
        store.journal.requests.first { $0.galleryID == gallery.id && $0.status != .declined && $0.date > Date() }
    }
    private var emailValid: Bool {
        email.trimmingCharacters(in: .whitespacesAndNewlines).range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack { Caption(gallery.name); Spacer(); IconButton(symbol: "xmark", label: l("Fermer", "Close")) { dismiss() } }
                Text(kind == .visit ? l("Visite privée", "Private visit") : l("La lettre", "The letter"))
                    .font(Ink.serif(43))
                Text(l("Démonstration sur cet appareil. Les demandes et inscriptions sont consultables dans l’espace galeriste local.",
                       "On-device demo. Requests and subscriptions appear in the local gallery studio."))
                    .foregroundStyle(Ink.stone).font(Ink.sans(14))
                Seam()
                if kind == .visit { visitFields } else { subscriptionFields }
            }.padding(24).frame(maxWidth: 620).frame(maxWidth: .infinity)
        }.environment(\.timeZone, Paris.timeZone).environment(\.locale, l.locale)
        .background(Ink.black.ignoresSafeArea()).foregroundStyle(Ink.paper)
        .onAppear {
            // Proposer le premier jour ouvré avec un créneau encore disponible.
            if kind == .visit {
                for _ in 0..<7 where slots.isEmpty {
                    day = Paris.calendar.date(byAdding: .day, value: 1, to: day) ?? day
                }
            }
        }
    }

    @ViewBuilder private var visitFields: some View {
        if let activeRequest {
            Text(l("Votre demande", "Your request")).font(Ink.serif(28))
            Text(l.date(activeRequest.date, "EEEE d MMMM · HH:mm"))
            Caption(activeRequest.status.title(l))
            EditorialButton(title: l("Annuler la demande", "Cancel request")) {
                if store.edit({ $0.requests.removeAll { $0.id == activeRequest.id } }) { dismiss() }
            }
        } else {
            DatePicker(l("Date à Paris", "Date in Paris"), selection: $day,
                       in: Paris.calendar.startOfDay(for: Date())..., displayedComponents: .date)
                .datePickerStyle(.compact).onChange(of: day) { _, _ in chosen = nil }
            if !slots.isEmpty {
                Picker(l("Heure à Paris", "Paris time"), selection: Binding(get: { chosen ?? slots.first },
                                                                           set: { chosen = $0 })) {
                    ForEach(slots, id: \.self) { time in Text(l.date(time, "HH:mm")).tag(Optional(time)) }
                }.pickerStyle(.menu)
            } else { Text(l("Aucun créneau ce jour. Choisissez une autre date.", "No slots that day. Choose another date.")).foregroundStyle(Ink.stone) }
            EditorialButton(title: l("Enregistrer la demande", "Save request"), primary: true) {
                guard let value = chosen ?? slots.first, slots.contains(value), activeRequest == nil else { return }
                if store.edit({ $0.requests.append(.init(galleryID: gallery.id, date: value)) }) { dismiss() }
            }.disabled(slots.isEmpty).opacity(slots.isEmpty ? 0.45 : 1)
        }
    }

    private var subscriptionFields: some View {
        VStack(alignment: .leading, spacing: 20) {
            TextField(l("Adresse e-mail", "Email address"), text: $email)
                .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.emailAddress)
                .textContentType(.emailAddress).padding(14).overlay(Rectangle().strokeBorder(Ink.seam))
            Toggle(l("J’accepte de recevoir la lettre de \(gallery.name).", "I agree to receive the newsletter from \(gallery.name)."),
                   isOn: $consent).tint(Ink.red)
            EditorialButton(title: l("Enregistrer mon choix", "Save my choice"), primary: true) {
                guard consent && emailValid else { return }
                if store.edit({ $0.subscriptions[gallery.id] = .init(email: email.trimmingCharacters(in: .whitespacesAndNewlines), consentDate: Date()) }) { dismiss() }
            }.disabled(!consent || !emailValid).opacity(consent && emailValid ? 1 : 0.45)
        }
    }
}

extension VisitStatus {
    func title(_ l: Language) -> String {
        switch self {
        case .requested: l("En attente", "Pending")
        case .confirmed: l("Confirmée", "Confirmed")
        case .declined: l("Déclinée", "Declined")
        }
    }
}
