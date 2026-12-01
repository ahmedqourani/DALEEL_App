import Flutter
import UIKit
import UserNotifications

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    // UIScene may supply a cold-launch notification tap here rather than to the
    // notification center delegate. AppDelegate buffers it until Dart is ready.
    if let response = connectionOptions.notificationResponse,
      let appDelegate = UIApplication.shared.delegate as? AppDelegate {
      _ = appDelegate.handleLocalNotificationResponse(response)
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }
}
