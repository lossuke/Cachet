import SwiftUI

/// Sélection éditoriale, recherche transversale et filtres combinables par quartier et discipline.
struct DiscoverView: View {
    @Environment(GalleryStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var searching = false
    @State private var query = ""
    @SceneStorage("discover.area") private var area = ""
    @SceneStorage("discover.discipline") private var discipline = ""
    @FocusState private var focused: Bool
    let open: (Gallery) -> Void
    let studio: () -> Void
    private var l: Language { store.language }
    private var filtered: [Gallery] {
        store.galleries.filter { g in
            (area.isEmpty || g.area == area) && (discipline.isEmpty || g.discipline.fr == discipline) &&
            (query.isEmpty || [g.name, g.area, g.artist, l(g.discipline), l(g.exhibition)].contains {
                $0.localizedStandardContains(query)
            })
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Masthead(studio: studio, search: {
                    withAnimation(.easeOut(duration: 0.2)) { searching.toggle() }
                    if !searching { query = "" }
                    focused = searching
                })
                if searching {
                    TextField(l("Galerie, artiste, exposition…", "Gallery, artist, exhibition…"), text: $query)
                        .focused($focused).textInputAutocapitalization(.never)
                        .padding(13).overlay(Rectangle().strokeBorder(Ink.seam)).padding(.top, 6)
                }
                PageTitle(kicker: l("La sélection parisienne", "The Paris selection"), title: l("Vernissages", "Openings"))
                    .padding(.top, 19).padding(.bottom, 15)
                if let hero = filtered.first {
                    Button { open(hero) } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Artwork(gallery: hero).aspectRatio(1.68, contentMode: .fit)
                                .overlay(alignment: .bottomTrailing) {
                                    EventSeal(date: hero.opening, language: l).padding(12)
                                }
                            HStack(spacing: 9) {
                                DistrictMark(number: hero.district)
                                Caption(hero.area)
                            }.padding(.top, 13)
                            Text(l(hero.exhibition)).font(Ink.serif(34, italic: true)).padding(.top, 5)
                            Text("\(hero.name) — \(l(hero.event).lowercased()), \(l.date(hero.opening, "d MMMM · HH:mm"))")
                                .font(Ink.sans(14)).foregroundStyle(Ink.stone).padding(.top, 2)
                        }.frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading).contentShape(Rectangle())
                    }.accessibilityIdentifier("featured-gallery")
                }
                filters.padding(.vertical, 18)
                Seam()
                if filtered.isEmpty {
                    EmptyMessage(title: l("Aucune galerie", "No galleries found"),
                                 detail: l("Essayez un autre quartier, un artiste ou une discipline.", "Try another area, artist or discipline."))
                    EditorialButton(title: l("Effacer les filtres", "Clear filters")) { area = ""; discipline = ""; query = "" }
                }
                ForEach(filtered.dropFirst()) { g in
                    GalleryRow(gallery: g, subtitle: "\(g.district)e · \(l(g.discipline))") { open(g) }
                }
                if !filtered.isEmpty {
                    Caption(l("Édition de démonstration · Galeries fictives", "Demo edition · Fictional galleries"), size: 8)
                        .padding(.top, 20)
                }
            }.frame(maxWidth: 680).padding(.horizontal, 24).frame(maxWidth: .infinity).padding(.bottom, 24)
        }.scrollDismissesKeyboard(.interactively).refreshable { await store.refresh() }
    }

    private var filters: some View {
        HStack(spacing: 9) {
            Menu {
                Button(l("Toutes les disciplines", "All disciplines")) { discipline = "" }
                ForEach(Array(Set(store.galleries.map(\.discipline))).sorted { l($0) < l($1) }, id: \.self) { type in
                    Button(l(type)) { discipline = type.fr }
                }
            } label: {
                Image(systemName: "slider.horizontal.3").font(.system(size: 15))
                    .frame(width: 40, height: 40).foregroundStyle(discipline.isEmpty ? Ink.paper : Ink.black)
                    .background(discipline.isEmpty ? Ink.charcoal : Ink.paper)
            }.accessibilityLabel(l("Filtrer par discipline", "Filter by discipline"))
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach([""] + store.galleries.map(\.area).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }, id: \.self) { item in
                        Button {
                            withAnimation(.easeInOut(duration: reduceMotion ? 0.1 : 0.22)) { area = item }
                        } label: {
                            Text(item.isEmpty ? l("Tous", "All") : item).font(Ink.sans(13))
                                .padding(.horizontal, 14).frame(minHeight: 40)
                                .foregroundStyle(area == item ? Ink.black : Ink.paper)
                                .background(area == item ? Ink.paper : .clear)
                                .overlay(Rectangle().strokeBorder(area == item ? .clear : Ink.seam, lineWidth: 0.8))
                        }.accessibilityAddTraits(area == item ? .isSelected : [])
                    }
                }
            }.scrollIndicators(.hidden)
        }
    }
}
