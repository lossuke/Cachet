import SwiftUI

enum SectionTab: CaseIterable {
    case discover, map, agenda, favorites, profile

    func title(_ l: Language) -> String {
        switch self {
        case .discover: l("Découvrir", "Discover")
        case .map: l("Carte", "Map")
        case .agenda: l("Agenda", "Diary")
        case .favorites: l("Favoris", "Saved")
        case .profile: l("Profil", "Profile")
        }
    }
    var icon: String {
        switch self {
        case .discover: "rectangle.split.2x1"
        case .map: "mappin.and.ellipse"
        case .agenda: "calendar"
        case .favorites: "bookmark"
        case .profile: "person.crop.circle"
        }
    }
}

enum Route: Hashable {
    case gallery(String), walk, studio
}

/// La racine conserve le carnet et la pile. Les pages transmettent uniquement
/// l’identifiant de la galerie pour retrouver la fiche dans l’édition active.
struct ContentView: View {
    @Environment(GalleryStore.self) private var store
    @State private var tab = SectionTab.discover
    @State private var editingProfile = false
    @State private var path: [Route] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Ink.black.ignoresSafeArea()
                Group {
                    switch tab {
                    case .discover: DiscoverView(open: open, studio: studio)
                    case .map: ParisMapView(open: open)
                    case .agenda: AgendaView(open: open, studio: studio)
                    case .favorites: FavoritesView(open: open, studio: studio, walk: { path.append(.walk) }, discover: { select(.discover) })
                    case .profile: ProfileView(studio: studio, favorites: { select(.favorites) },
                                               editing: { editingProfile = $0 })
                    }
                }.transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 4)))
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if tab != .profile || !editingProfile { tabBar }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                Group {
                    switch route {
                    case let .gallery(id):
                        if let gallery = store.gallery(id) { GalleryDetailView(gallery: gallery) }
                        else { ContentUnavailableView(store.language("Galerie indisponible", "Gallery unavailable"), systemImage: "photo") }
                    case .walk: WalkView(open: open)
                    case .studio: StudioView()
                    }
                }.toolbar(.hidden, for: .navigationBar)
            }
        }
        .id(store.profile?.id)
        .onChange(of: store.profile?.id) { path.removeAll() }
        .environment(\.locale, store.language.locale)
        .preferredColorScheme(.dark).foregroundStyle(Ink.paper).tint(Ink.paper)
        .font(Ink.sans()).buttonStyle(.plain)
        .task { await store.refresh() }
        .alert("Cachet", isPresented: Binding(get: { store.notice != nil }, set: { if !$0 { store.notice = nil } })) {
            Button("OK") { store.notice = nil }
        } message: { Text(store.notice ?? "") }
    }

    private var tabBar: some View {
        VStack(spacing: 0) {
            Seam()
            HStack(spacing: 0) {
                ForEach(SectionTab.allCases, id: \.self) { item in
                    Button { select(item) } label: {
                        VStack(spacing: 5) {
                            Image(systemName: item.icon).font(.system(size: 18, weight: .light))
                            Text(item.title(store.language)).font(Ink.sans(10))
                        }.foregroundStyle(item == tab ? Ink.paper : Ink.ash)
                        .frame(maxWidth: .infinity, minHeight: 54).contentShape(Rectangle())
                    }.accessibilityIdentifier("tab-\(item)").accessibilityAddTraits(item == tab ? .isSelected : [])
                }
            }
        }.background(Ink.black)
    }
    private func open(_ g: Gallery) { path.append(.gallery(g.id)) }
    private func studio() { path.append(.studio) }
    private func select(_ newTab: SectionTab) {
        guard tab != newTab else { return }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.12 : 0.27)) { tab = newTab }
    }
}

#Preview { ContentView().environment(GalleryStore()) }
