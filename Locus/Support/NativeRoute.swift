import CoreLocation
import Foundation

struct NativeRoute: Identifiable, Codable {
    var id = UUID()
    var name: String
    var points: [[Double]]
    var speedIndex: Int
    var loop: Bool
    var jitter: Bool

    var coordinates: [CLLocationCoordinate2D] {
        points.compactMap { point in
            guard point.count == 2 else { return nil }
            return CLLocationCoordinate2D(latitude: point[0], longitude: point[1])
        }
    }

    static let defaultsKey = "native.routes"

    static var defaultXiaoqu: NativeRoute {
        NativeRoute(
            name: "西校区",
            points: DefaultRoute.xiaoqu.map { [$0.latitude, $0.longitude] },
            speedIndex: 2,
            loop: true,
            jitter: true
        )
    }

    static func load() -> [NativeRoute] {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let routes = try? JSONDecoder().decode([NativeRoute].self, from: data) else {
            return []
        }
        return routes
    }

    static func save(_ routes: [NativeRoute]) {
        if let data = try? JSONEncoder().encode(routes) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }
}
