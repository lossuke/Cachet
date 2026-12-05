import SwiftUI

/// L’édition publique et les demandes personnelles sont triées ensemble à l’heure de Paris.
struct AgendaView: View {
    @Environment(GalleryStore.self) private var store
    @State private var month: Date?
    @State private var personal = false
    let open: (Gallery) -> Void
    let studio: () -> Void
    private var l: Language { store.language }
    private struct Entry: Identifiable {
        let id, title, label: String
        let date: Date
        let gallery: Gallery
        let opening: Bool
    }
    private var entries: [Entry] {
        var result = store.galleries.filter { !personal || store.isFavorite($0) || store.journal.artists.contains($0.artist) }.map { g in
            Entry(id: "event-\(g.id)", title: l(g.event) == l("Vernissage", "Opening") ? l(g.exhibition) : l(g.event),
                  label: g.name, date: g.opening, gallery: g, opening: g.event.fr == "Vernissage")
        }
        result += store.journal.requests.compactMap { request in
            guard let g = store.gallery(request.galleryID) else { return nil }
            return Entry(id: request.id.uuidString, title: l("Visite privée", "Private visit"),
                         label: "\(g.name) · \(request.status.title(l))", date: request.date, gallery: g, opening: false)
        }
        return result.sorted { $0.date < $1.date }
    }
    private var displayMonth: Date {
        month ?? entries.first(where: { $0.date >= Paris.calendar.startOfDay(for: Date()) })?.date ?? entries.last?.date ?? Date()
    }
    private var visible: [Entry] {
        entries.filter { Paris.calendar.isDate($0.date, equalTo: displayMonth, toGranularity: .month) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Masthead(studio: studio)
                HStack(alignment: .bottom) {
                    PageTitle(kicker: l.date(displayMonth, "MMMM yyyy"), title: l("Agenda", "Diary"))
                    IconButton(symbol: "chevron.left", label: l("Mois précédent", "Previous month")) { offset(-1) }
                    IconButton(symbol: "chevron.right", label: l("Mois suivant", "Next month")) { offset(1) }
                }.padding(.top, 20)
                Button {
                    personal.toggle()
                    month = nil
                } label: {
                    Label(personal ? l("Mon carnet", "My journal") : l("Tout le programme", "Full programme"),
                          systemImage: personal ? "bookmark.fill" : "calendar")
                        .font(Ink.sans(12)).foregroundStyle(Ink.stone).frame(minHeight: 44)
                }.accessibilityHint(l("Changer de sélection", "Change selection"))
                Seam()
                if visible.isEmpty {
                    EmptyMessage(title: l("Une page libre", "An open page"),
                                 detail: l("Aucun rendez-vous pour cette sélection ce mois-ci.", "There are no events in this selection this month."))
                }
                ForEach(visible) { entry in
                    Button { open(entry.gallery) } label: {
                        HStack(alignment: .top, spacing: 18) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(l.date(entry.date, "dd")).font(Ink.serif(37))
                                Caption(l.date(entry.date, "EEE"), size: 9)
                            }.frame(minWidth: 51, alignment: .leading)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(entry.title).font(Ink.serif(27))
                                Caption("\(entry.gallery.district)e · \(entry.label) · \(l.date(entry.date, "HH:mm"))", size: 9)
                                if entry.opening {
                                    Caption(l("Vernissage", "Opening") + " " + l.date(entry.date, "d.MM"), color: Ink.paper, size: 9)
                                        .padding(.horizontal, 9).padding(.vertical, 5).background(Ink.red).rotationEffect(.degrees(-2))
                                }
                            }
                            Spacer(minLength: 0)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 16)
                            .multilineTextAlignment(.leading).contentShape(Rectangle())
                    }
                    Seam()
                }
            }.frame(maxWidth: 680).padding(.horizontal, 24).frame(maxWidth: .infinity)
        }
    }
    private func offset(_ value: Int) {
        month = Paris.calendar.date(byAdding: .month, value: value, to: displayMonth)
    }
}
