import SwiftUI

/// Le carnet démarre vierge. Les œuvres et les visites visibles ici proviennent
/// des gestes du visiteur, y compris après la fermeture de l’app.
struct FavoritesView: View {
    @Environment(GalleryStore.self) private var store
    let open: (Gallery) -> Void
    let studio, walk, discover: () -> Void
    private var l: Language { store.language }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Masthead(studio: studio)
                PageTitle(kicker: l("Mes cachets", "My collection") + " · \(store.favorites.count)",
                          title: l("Favoris", "Saved")).padding(.top, 20).padding(.bottom, 22)
                Seam()
                if store.favorites.isEmpty {
                    EmptyMessage(title: l("Votre première invitation", "Your first invitation"),
                                 detail: l("Touchez le signet d’une fiche galerie pour la retrouver dans votre carnet.", "Tap the bookmark on a gallery page to add it to your journal."))
                    EditorialButton(title: l("Découvrir les galeries", "Discover galleries"), action: discover)
                } else {
                    ForEach(store.favorites) { g in
                        let stamp = store.journal.stamps[g.id]
                        let state = stamp.map { l("Visitée le ", "Visited ") + l.date($0, "dd.MM") } ?? l("À planifier", "To visit")
                        GalleryRow(gallery: g, subtitle: "\(g.district)e · \(state)", accessory: stamp == nil ? "chevron.right" : "checkmark.seal") { open(g) }
                    }
                    EditorialButton(title: l("Planifier un parcours", "Plan a gallery walk"), action: walk).padding(.top, 20)
                }
                let followed = store.galleries.filter { store.journal.artists.contains($0.artist) }
                if !followed.isEmpty {
                    Caption(l("Artistes suivis", "Followed artists")).padding(.top, 32).padding(.bottom, 8)
                    ForEach(followed) { g in GalleryRow(gallery: g, subtitle: g.artist) { open(g) } }
                }
                let stamped = store.galleries.filter { store.journal.stamps[$0.id] != nil }
                    .sorted { (store.journal.stamps[$0.id] ?? .distantPast) > (store.journal.stamps[$1.id] ?? .distantPast) }
                if !stamped.isEmpty {
                    Caption(l("Visites tamponnées", "Stamped visits")).padding(.top, 32).padding(.bottom, 8)
                    ForEach(stamped) { g in
                        GalleryRow(gallery: g, subtitle: store.journal.stamps[g.id].map { l.date($0, "d MMMM yyyy") } ?? "",
                                   accessory: "checkmark.seal") { open(g) }
                    }
                }
            }.frame(maxWidth: 680).padding(.horizontal, 24).frame(maxWidth: .infinity).padding(.bottom, 24)
        }
    }
}
