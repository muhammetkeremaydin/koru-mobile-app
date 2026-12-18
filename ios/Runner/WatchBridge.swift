import Flutter
import Foundation
import WatchConnectivity
import os

private let log = Logger(subsystem: "com.team4.koru", category: "watch")

/// Passes Koru's data between Flutter (channel "koru/watch", see
/// lib/app/watch/watch_bridge.dart) and the Apple Watch app (ios/KoruWatch).
///
/// Phone to watch: Flutter calls "publish" with a snapshot; it goes out as
/// the application context, so the watch gets the latest state even if it
/// was not running. Watch to phone: messages and queued user info carry an
/// action, which Flutter applies ("action") and answers.
final class WatchBridge: NSObject, WCSessionDelegate {
  private let channel: FlutterMethodChannel
  private var lastSnapshot: [String: Any]?
  private var flutterReady = false
  private var waiting: [[String: Any]] = []

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "koru/watch", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    if WCSession.isSupported() {
      WCSession.default.delegate = self
      WCSession.default.activate()
    }
  }

  // MARK: Flutter -> native

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    flutterIsReady()
    switch call.method {
    case "publish":
      guard let snapshot = call.arguments as? [String: Any] else {
        result(FlutterError(code: "BAD_ARGUMENTS", message: "Snapshot is not a map", details: nil))
        return
      }
      lastSnapshot = snapshot
      var answer = status()
      answer["sent"] = push(snapshot)
      log.notice("phone publish \(answer.description, privacy: .public)")
      result(answer)
    case "status":
      result(status())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// What the Flutter side shows under Profil > Apple Watch.
  private func status() -> [String: Any] {
    guard WCSession.isSupported() else { return ["supported": false, "paired": false] }
    let session = WCSession.default
    guard session.activationState == .activated else {
      return ["supported": true, "activated": false]
    }
    return [
      "supported": true,
      "activated": true,
      "paired": session.isPaired,
      "installed": session.isWatchAppInstalled,
      "reachable": session.isReachable,
    ]
  }

  /// True only when the snapshot really left for the watch.
  private func push(_ snapshot: [String: Any]) -> Bool {
    guard WCSession.isSupported() else { return false }
    let session = WCSession.default
    guard session.activationState == .activated,
          session.isPaired,
          session.isWatchAppInstalled
    else { return false }
    do {
      try session.updateApplicationContext(snapshot)
    } catch {
      return false
    }
    // An open watch app redraws at once instead of waiting for the context.
    if session.isReachable {
      session.sendMessage(["snapshot": snapshot], replyHandler: nil, errorHandler: nil)
    }
    return true
  }

  private func flutterIsReady() {
    guard !flutterReady else { return }
    flutterReady = true
    let queued = waiting
    waiting.removeAll()
    for action in queued {
      toFlutter(action, reply: nil)
    }
  }

  // MARK: Watch -> native

  /// Runs on the main thread; Flutter channels must be used there.
  private func toFlutter(_ action: [String: Any], reply: (([String: Any]) -> Void)?) {
    guard flutterReady else {
      // The app was woken in the background before Dart started.
      waiting.append(action)
      reply?(["ok": true, "queued": true, "message": "iPhone açılınca kaydedilecek."])
      return
    }
    channel.invokeMethod("action", arguments: action) { value in
      let answer = value as? [String: Any]
        ?? ["ok": false, "message": "iPhone'da kaydedilemedi."]
      reply?(answer)
    }
  }

  private func received(_ message: [String: Any], reply: (([String: Any]) -> Void)?) {
    log.notice("phone received \(String(describing: message["type"]), privacy: .public)")
    DispatchQueue.main.async {
      if message["type"] as? String == "hello" {
        if let snapshot = self.lastSnapshot {
          reply?(["snapshot": snapshot])
        } else {
          reply?([:])
          if self.flutterReady {
            self.channel.invokeMethod("requestSnapshot", arguments: nil)
          }
        }
        return
      }
      self.toFlutter(message, reply: reply)
    }
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any],
               replyHandler: @escaping ([String: Any]) -> Void) {
    received(message, reply: replyHandler)
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    received(message, reply: nil)
  }

  /// Actions the watch queued while the phone was away.
  func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
    received(userInfo, reply: nil)
  }

  // MARK: Session state

  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
               error: Error?) {
    stateChanged()
  }

  func sessionWatchStateDidChange(_ session: WCSession) {
    stateChanged()
  }

  func sessionReachabilityDidChange(_ session: WCSession) {
    stateChanged()
  }

  func sessionDidBecomeInactive(_ session: WCSession) {}

  /// The user switched to another watch: start again with the new one.
  func sessionDidDeactivate(_ session: WCSession) {
    WCSession.default.activate()
  }

  private func stateChanged() {
    DispatchQueue.main.async {
      log.notice("phone state \(self.status().description, privacy: .public)")
      // A watch that just installed Koru gets the latest data.
      if let snapshot = self.lastSnapshot {
        _ = self.push(snapshot)
      }
      if self.flutterReady {
        self.channel.invokeMethod("statusChanged", arguments: self.status())
      }
    }
  }
}
