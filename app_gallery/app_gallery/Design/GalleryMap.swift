import SwiftUI
import MapKit

/// MapKit dessine et manipule le plan réel. La surimpression restitue le rouge
/// du sceau actif après la désaturation du fond et suit la projection native.
struct GalleryMap: View {
    let galleries: [Gallery]
    let selected: Gallery?
    @Binding var camera: MapCameraPosition
    var numberedSteps = false
    let select: (Gallery) -> Void
    @Namespace private var mapSpace
    @State private var highlightedPoint: CGPoint?

    var body: some View {
        MapReader { proxy in
            Map(position: $camera, interactionModes: [.pan, .zoom]) {
                ForEach(Array(galleries.enumerated()), id: \.element.id) { index, g in
                    Annotation(g.name, coordinate: g.coordinate) {
                        Button { select(g) } label: {
                            DistrictMark(number: numberedSteps ? index + 1 : g.district,
                                         selected: g.id == selected?.id,
                                         diameter: g.id == selected?.id ? 40 : 29)
                                .opacity(g.id == selected?.id && highlightedPoint != nil ? 0 : 1)
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }.accessibilityLabel(g.name).accessibilityAddTraits(g.id == selected?.id ? .isSelected : [])
                    }.annotationTitles(.hidden)
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false))
            .mapControls { MapScaleView() }
            .environment(\.colorScheme, .dark)
            .saturation(0)
            .overlay(alignment: .topLeading) {
                if let selected, let point = highlightedPoint,
                   let index = galleries.firstIndex(where: { $0.id == selected.id }) {
                    DistrictMark(number: numberedSteps ? index + 1 : selected.district, selected: true, diameter: 40)
                        .position(point).allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .clipped()
            .onMapCameraChange(frequency: .continuous) { _ in projectSelection(proxy) }
            .onChange(of: selected?.id, initial: true) { _, _ in projectSelection(proxy) }
        }.coordinateSpace(name: mapSpace)
    }

    private func projectSelection(_ proxy: MapProxy) {
        highlightedPoint = selected.flatMap { proxy.convert($0.coordinate, to: .named(mapSpace)) }
    }
}
