import CoreLocation
import MapKit
import Observation

/// Une mesure ponctuelle sur action explicite. La position vit uniquement en mémoire.
@Observable final class ParisLocation: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var last: CLLocation?
    private(set) var busy = false
    var failed = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func request() {
        guard !busy else { return }
        busy = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else { resolvePermission() }
    }

    private func resolvePermission() {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        case .restricted, .denied: last = nil; failed = true; busy = false
        default: break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if busy { resolvePermission() }
        else if [.denied, .restricted].contains(manager.authorizationStatus) { last = nil }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        last = locations.last { $0.horizontalAccuracy >= 0 }
        failed = last == nil
        busy = false
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        busy = false
        failed = true
    }

    func distance(to g: Gallery) -> Double? {
        last?.distance(from: CLLocation(latitude: g.latitude, longitude: g.longitude))
    }
}

/// Plans prend en charge le trajet piéton à la demande, avec son point de départ courant.
func openDirections(to gallery: Gallery) {
    let item = MKMapItem(placemark: MKPlacemark(coordinate: gallery.coordinate))
    item.name = gallery.name
    item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
}
