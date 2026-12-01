import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var notificationChannel: FlutterMethodChannel?
  private var pendingChatID: String?
  private var dartNotificationsReady = false
  private var notificationGeneration = 0
  private var lastHandledNotificationResponse: String?
  private let notificationCategory = "dalil_chats"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Install before launch finishes so an existing local alert can reopen a chat.
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // UIScene apps have no root FlutterViewController during didFinishLaunching.
    let channel = FlutterMethodChannel(
      name: "dalil/notifications",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    notificationChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      self.handleNotificationCall(call, result: result)
    }
  }

  private func handleNotificationCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    switch call.method {
    case "createChannel":
      // iOS has no Android-style channels. UNUserNotificationCenter owns alerts.
      result(nil)
    case "initialChat":
      dartNotificationsReady = true
      let chatID = pendingChatID
      pendingChatID = nil
      result(chatID)
    case "requestPermission":
      // Visual alerts only: no extra sound, explicit vibration or badge policy.
      center.requestAuthorization(options: [.alert]) { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    case "show":
      guard let arguments = call.arguments as? [String: Any],
        let chatID = arguments["chatId"] as? String, !chatID.isEmpty,
        let title = arguments["title"] as? String,
        let body = arguments["body"] as? String else {
        result(FlutterError(code: "invalid_alert", message: "Missing local chat alert data.", details: nil))
        return
      }
      let generation = notificationGeneration
      center.getNotificationSettings { [weak self] settings in
        DispatchQueue.main.async {
          guard let self = self, self.notificationGeneration == generation else {
            result(false)
            return
          }
          guard settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional ||
            settings.authorizationStatus == .ephemeral else {
            result(false)
            return
          }
          let content = UNMutableNotificationContent()
          content.title = title
          content.body = body
          content.categoryIdentifier = self.notificationCategory
          content.threadIdentifier = chatID
          content.userInfo = ["dalilChatId": chatID]
          // No APNs, FCM, sound or haptic call. The running Dart listener calls us.
          let request = UNNotificationRequest(
            identifier: "dalil.chat.\(chatID)", content: content, trigger: nil
          )
          center.add(request) { error in
            DispatchQueue.main.async { result(error == nil) }
          }
        }
      }
    case "clear":
      notificationGeneration += 1
      pendingChatID = nil
      center.removeAllPendingNotificationRequests()
      center.removeAllDeliveredNotifications()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    guard notification.request.content.categoryIdentifier == notificationCategory else {
      super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
      return
    }
    completionHandler([.banner, .list])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    guard handleLocalNotificationResponse(response) else {
      super.userNotificationCenter(center, didReceive: response, withCompletionHandler: completionHandler)
      return
    }
    completionHandler()
  }

  @discardableResult
  func handleLocalNotificationResponse(_ response: UNNotificationResponse) -> Bool {
    let content = response.notification.request.content
    guard content.categoryIdentifier == notificationCategory else { return false }
    // Dismissal is not intent to navigate. Dart checks authentication and chat membership.
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
      let chatID = content.userInfo["dalilChatId"] as? String, !chatID.isEmpty {
      let responseKey = response.notification.request.identifier + "|" +
        String(response.notification.date.timeIntervalSince1970)
      DispatchQueue.main.async { [weak self] in
        guard let self = self, self.lastHandledNotificationResponse != responseKey else { return }
        // A cold-launch tap can be delivered by both UIScene and the center.
        self.lastHandledNotificationResponse = responseKey
        if self.dartNotificationsReady, let channel = self.notificationChannel {
          channel.invokeMethod("openChat", arguments: chatID)
        } else {
          self.pendingChatID = chatID
        }
      }
    }
    return true
  }
}
