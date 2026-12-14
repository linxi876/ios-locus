import SwiftUI

@main
struct LocusApp: App {
    @StateObject private var session = SpoofSession()
    @StateObject private var pairing = PairingStore()

    var body: some Scene {
        WindowGroup {
            NativeRootView()
                .environmentObject(session)
                .environmentObject(pairing)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    handleIncoming(url)
                }
        }
    }

    private func handleIncoming(_ url: URL) {
        let ext = url.pathExtension.lowercased()
        if ["plist", "mobiledevicepairing", "mobiledevicepair"].contains(ext) {
            try? pairing.importPairing(from: url)
        }
    }
}

extension Notification.Name {
    static let locusImportGPX = Notification.Name("locusImportGPX")
}
