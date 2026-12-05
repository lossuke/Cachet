import SwiftUI
import MapKit

/// Le même identifiant pilote le sceau, la vignette du bas et la navigation vers la fiche.
struct ParisMapView: View {
    @Environment(GalleryStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var location = ParisLocation()
    @State private var camera = MapCameraPosition.region(Self.paris)
    @State private var selectedID: String?
    @State private var query = ""
    @FocusState private var searching: Bool
    let open: (Gallery) -> Void
    private var l: Language { store.language }
    private static let paris = MKCoordinateRegion(center: .init(latitude: 48.859, longitude: 2.345),
                                                  span: .init(latitudeDelta: 0.048, longitudeDelta: 0.085))
    private var matches: [Gallery] {
        store.galleries.filter { query.isEmpty || $0.name.localizedStandardContains(query) || $0.area.localizedStandardContains(query) }
    }
    private var selection: Gallery? { matches.first { $0.id == selectedID } ?? matches.first }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                    TextField(l("Une galerie, un quartier", "A gallery, a neighbourhood"), text: $query)
                        .focused($searching).submitLabel(.search)
                        .onSubmit { if let first = matches.first { focus(first) } }
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle") }
                            .accessibilityLabel(l("Effacer", "Clear"))
                    }
                }.padding(.horizontal, 12).frame(minHeight: 46)
                    .overlay(Rectangle().strokeBorder(Ink.seam))
                IconButton(symbol: "location", label: l("Galerie la plus proche", "Nearest gallery")) { location.request() }
                    .overlay(Rectangle().strokeBorder(Ink.seam)).disabled(location.busy)
            }.padding(.horizontal, 16).padding(.vertical, 8)
            if searching && !query.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(matches) { g in
                            Button { focus(g) } label: {
                                HStack { Text(g.name); Spacer(); Caption(g.area) }.padding(.vertical, 12)
                            }.accessibilityIdentifier("map-result-\(g.id)")
                            Seam()
                        }
                    }.padding(.horizontal, 20)
                }.frame(maxHeight: min(CGFloat(matches.count) * 50, 150))
            }
            GalleryMap(galleries: matches, selected: selection, camera: $camera) { g in
                focus(g, move: false)
            }
            .overlay(alignment: .topTrailing) {
                IconButton(symbol: "viewfinder", label: l("Recentrer sur Paris", "Centre on Paris"), filled: true) {
                    searching = false; query = ""
                    withAnimation(.easeInOut(duration: reduceMotion ? 0 : 0.35)) { camera = .region(Self.paris) }
                }.padding(12)
            }
            // Hors de la surface MapKit pour laisser le logo et l’attribution système visibles.
            if let g = selection {
                Button { open(g) } label: {
                    HStack(spacing: 14) {
                        Artwork(gallery: g).frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 3) {
                            Caption(mapCaption(g), size: 9)
                            Text(g.name).font(Ink.serif(25))
                            Text(l(g.exhibition)).font(Ink.sans(12)).foregroundStyle(Ink.stone)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up.right").font(.system(size: 14, weight: .light))
                    }.padding(12).contentShape(Rectangle())
                        .overlay(Rectangle().strokeBorder(Ink.seam, style: .init(lineWidth: 1, dash: [2, 3])))
                        .padding(12).multilineTextAlignment(.leading)
                }.accessibilityIdentifier("map-card-\(g.id)")
            } else {
                EmptyMessage(title: l("Aucun résultat", "No results"), detail: l("Essayez le nom d’un quartier.", "Try a neighbourhood name.")).padding(.horizontal)
            }
        }
        .onChange(of: location.last) { _, value in
            guard value != nil, let nearest = store.galleries.min(by: {
                (location.distance(to: $0) ?? .infinity) < (location.distance(to: $1) ?? .infinity)
            }) else { return }
            query = ""
            focus(nearest)
        }
        .alert(l("Position indisponible", "Location unavailable"), isPresented: $location.failed) {
            Button("OK") {}
        } message: { Text(l("Vous pouvez explorer Paris en déplaçant la carte ou en cherchant un quartier.",
                            "Explore Paris by moving the map or searching for a neighbourhood.")) }
    }

    private func mapCaption(_ g: Gallery) -> String {
        guard let meters = location.distance(to: g) else { return "\(g.district)e · \(g.area)" }
        let measurement = Measurement(value: meters, unit: UnitLength.meters)
        let distance = measurement.formatted(.measurement(width: .abbreviated, usage: .road).locale(l.locale))
        return "\(distance) · \(l("à vol d’oiseau", "straight line"))"
    }
    private func focus(_ g: Gallery, move: Bool = true) {
        searching = false
        selectedID = g.id
        if move {
            withAnimation(.easeInOut(duration: reduceMotion ? 0 : 0.35)) {
                camera = .region(.init(center: g.coordinate, span: .init(latitudeDelta: 0.014, longitudeDelta: 0.014)))
            }
        }
    }
}
