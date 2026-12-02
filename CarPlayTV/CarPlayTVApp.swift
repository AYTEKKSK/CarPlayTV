import SwiftUI
import Combine

@main
struct CarPlayTVApp: App {
    @StateObject private var store = ChannelStore()
    @StateObject private var player = StreamPlayer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(player)
        }
    }
}
