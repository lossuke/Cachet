import SwiftUI
import MapKit

/// Le parcours reprend l’ordre enregistré des favoris. Les étapes s’ouvrent
/// individuellement dans Plans pour un véritable guidage piéton.
struct WalkView: View {
    @Environment(GalleryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var camera = MapCameraPosition.automatic
    let open: (Gallery) -> Void
    private var l: Language { store.language }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                IconButton(symbol: "arrow.left", label: l("Retour", "Back")) { dismiss() }
                PageTitle(kicker: l("Mes favoris", "My collection"), title: l("Mon parcours", "My gallery walk")).padding(.vertical, 12)
                if !store.favorites.isEmpty {
                    GalleryMap(galleries: store.favorites, selected: nil, camera: $camera,
                               numberedSteps: true, select: open)
                        .frame(height: 220)
                        .onChange(of: Set(store.favorites.map(\.id)), initial: true) { _, _ in frameWalk() }
                }
                ForEach(Array(store.favorites.enumerated()), id: \.element.id) { index, g in
                    HStack(spacing: 12) {
                        Caption(String(format: "%02d", index + 1))
                        VStack(alignment: .leading, spacing: 4) {
                            Button { open(g) } label: { Text(g.name).font(Ink.serif(26)) }
                            Text(g.address).font(Ink.sans(12)).foregroundStyle(Ink.stone)
                            Button { openDirections(to: g) } label: {
                                Label(l("Rejoindre à pied", "Walk here"), systemImage: "figure.walk")
                                    .font(Ink.sans(12)).frame(minHeight: 40)
                            }
                        }
                        Spacer(minLength: 0)
                        if index > 0 {
                            IconButton(symbol: "arrow.up", label: l("Avancer \(g.name)", "Move \(g.name) earlier")) {
                                let previous = store.favorites[index - 1].id
                                store.edit { j in
                                    guard let a = j.favorites.firstIndex(of: g.id), let b = j.favorites.firstIndex(of: previous) else { return }
                                    j.favorites.swapAt(a, b)
                                }
                            }
                        }
                    }.padding(.vertical, 14)
                    Seam()
                }
                if store.favorites.isEmpty {
                    EmptyMessage(title: l("Parcours vide", "Empty walk"), detail: l("Ajoutez une galerie à vos favoris.", "Save a gallery first."))
                }
            }.frame(maxWidth: 680).padding(.horizontal, 24).frame(maxWidth: .infinity)
        }.background(Ink.black.ignoresSafeArea())
    }

    /// Une étape isolée garde son quartier à l’écran. Plusieurs étapes se cadrent
    /// ensemble avec une marge pour laisser leurs numéros entièrement visibles.
    private func frameWalk() {
        let latitudes = store.favorites.map(\.latitude)
        let longitudes = store.favorites.map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max() else { return }
        camera = .region(.init(center: .init(latitude: (north + south) / 2, longitude: (west + east) / 2),
                               span: .init(latitudeDelta: max(0.009, (north - south) * 1.6),
                                           longitudeDelta: max(0.012, (east - west) * 1.6))))
    }
}
