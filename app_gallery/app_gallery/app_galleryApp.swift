import SwiftUI

/// Toutes les fenêtres, y compris sur iPad, partagent le même carnet en mémoire.
@main
struct app_galleryApp: App {
    @State private var store = GalleryStore()

    var body: some Scene {
        WindowGroup {
            ContentView().environment(store)
        }
    }
}
