import SwiftUI

/// Atelier de démonstration sur le même appareil : il permet de tester de bout en bout
/// la réponse du galeriste et son effet immédiat dans l’agenda du visiteur.
struct StudioView: View {
    @Environment(GalleryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID = ""
    private var l: Language { store.language }
    private var gallery: Gallery? { store.gallery(selectedID) ?? store.galleries.first }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                IconButton(symbol: "arrow.left", label: l("Retour", "Back")) { dismiss() }
                PageTitle(kicker: l("Démonstration locale", "On-device demo"), title: l("Espace galeriste", "Gallery studio"))
                Text(l("Ce carnet rassemble les demandes et les visites enregistrées sur cet appareil.", "This journal collects requests and visits saved on this device."))
                    .font(Ink.sans(14)).foregroundStyle(Ink.stone)
                if let gallery {
                    Picker(l("Galerie", "Gallery"), selection: Binding(get: { gallery.id }, set: { selectedID = $0 })) {
                        ForEach(store.galleries) { g in Text(g.name).tag(g.id) }
                    }.pickerStyle(.menu)
                    Seam()
                    HStack(spacing: 40) {
                        metric(l("Visite tamponnée", "Stamped visit"), store.journal.stamps[gallery.id] == nil ? 0 : 1)
                        metric(l("Abonnement", "Subscriber"), store.journal.subscriptions[gallery.id] == nil ? 0 : 1)
                    }
                    if let subscription = store.journal.subscriptions[gallery.id] {
                        Text(subscription.email).font(Ink.sans(14))
                        Caption(l("Accord du ", "Consent on ") + l.date(subscription.consentDate, "dd.MM.yyyy"), size: 9)
                    }
                    Caption(l("Rendez-vous", "Appointments"))
                    let requests = store.journal.requests.filter { $0.galleryID == gallery.id }.sorted { $0.date < $1.date }
                    if requests.isEmpty { Text(l("Aucune demande pour cette galerie.", "No requests for this gallery.")).foregroundStyle(Ink.stone) }
                    ForEach(requests) { request in
                        Seam()
                        Text(l.date(request.date, "EEEE d MMMM · HH:mm")).font(Ink.serif(26))
                        Caption(request.status.title(l))
                        if request.status == .requested {
                            HStack(spacing: 8) {
                                EditorialButton(title: l("Confirmer", "Confirm"), primary: true) { respond(request, .confirmed) }
                                EditorialButton(title: l("Décliner", "Decline")) { respond(request, .declined) }
                            }
                        }
                    }
                }
            }.frame(maxWidth: 680).padding(.horizontal, 24).frame(maxWidth: .infinity).padding(.bottom, 24)
        }.background(Ink.black.ignoresSafeArea())
    }
    private func metric(_ title: String, _ number: Int) -> some View {
        VStack(alignment: .leading, spacing: 1) { Text("\(number)").font(Ink.serif(38)); Caption(title) }
    }
    private func respond(_ request: VisitRequest, _ status: VisitStatus) {
        store.edit { j in
            guard let i = j.requests.firstIndex(where: { $0.id == request.id && $0.status == .requested }) else { return }
            j.requests[i].status = status
        }
    }
}
