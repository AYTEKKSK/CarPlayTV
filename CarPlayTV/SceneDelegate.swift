import UIKit
import CarPlay

/// CarPlay bağlantısını yöneten scene delegate.
/// CarPlay scene isteği geldiğinde kanal listesini açar.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        // Normal iPhone ekranı
        if let rootVC = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first {
            rootVC.view.frame = windowScene.coordinateSpace.bounds
        }

        // CarPlay scene bağlantısı
        if let carPlaySession = connectionOptions.userActivities
            .compactMap({ $0.userActivity })
            .first(where: { $0.activityType == CPInterfaceController.activityType }),
           let carPlayScene = carPlaySession.activity,
           let interfaceController = CPInterfaceController.shared {
            buildCarPlayInterface(interfaceController: interfaceController)
        }
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        guard userActivity.activityType == CPInterfaceController.activityType,
              let interfaceController = CPInterfaceController.shared else { return }
        buildCarPlayInterface(interfaceController: interfaceController)
    }

    private func buildCarPlayInterface(interfaceController: CPInterfaceController) {
        let store = ChannelStore()
        let player = StreamPlayer()
        let listScene = ChannelListScene(store: store, player: player)
        interfaceController.setRootTemplate(listScene, animated: false, completion: nil)
    }
}
