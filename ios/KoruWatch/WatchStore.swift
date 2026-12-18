import Foundation
import WatchConnectivity
import WatchKit
import os

private let log = Logger(subsystem: "com.team4.koru", category: "watch")

/// The watch side of the bridge. Keeps the last snapshot from the iPhone
/// (also on disk, so the app opens with data while the phone is away) and
/// sends what the member does back to the phone.
///
/// Every action is shown at once (optimistic) and then confirmed by the
/// phone's reply or by the next snapshot. Away from the phone it is queued
/// with transferUserInfo and delivered later; all actions set a value, so
/// sending one twice does no harm.
final class WatchStore: NSObject, ObservableObject, WCSessionDelegate {
  @Published private(set) var snapshot: Snapshot?
  @Published private(set) var reachable = false
  /// Short message under the screen ("Geliyorsun.", "iPhone uzakta…").
  @Published var notice: String?

  private let defaults = UserDefaults.standard
  private let savedKey = "koru.snapshot"
  private let demo: Bool

  override init() {
    demo = UserDefaults.standard.bool(forKey: "demo")
    super.init()
    if demo {
      snapshot = Snapshot(DemoData.snapshot())
    } else if let saved = defaults.dictionary(forKey: savedKey) {
      snapshot = Snapshot(saved)
    }
    if !demo && WCSession.isSupported() {
      WCSession.default.delegate = self
      WCSession.default.activate()
    }
  }

  // MARK: Receiving

  private func apply(_ map: [String: Any]) {
    log.notice("watch got snapshot \(String(describing: map["state"]), privacy: .public)")
    guard let new = Snapshot(map) else { return }
    DispatchQueue.main.async {
      // Context and message can arrive in any order; keep the newer one.
      if let old = self.snapshot, old.at > new.at { return }
      self.snapshot = new
      self.defaults.set(map, forKey: self.savedKey)
    }
  }

  /// Asks the phone for the latest data when the app opens.
  func hello() {
    guard !demo else { return }
    log.notice("watch hello reachable \(WCSession.default.isReachable)")
    guard WCSession.default.activationState == .activated,
          WCSession.default.isReachable
    else { return }
    WCSession.default.sendMessage(["type": "hello"], replyHandler: { reply in
      if let map = reply["snapshot"] as? [String: Any] { self.apply(map) }
    }, errorHandler: { error in
      log.notice("watch hello failed \(error.localizedDescription, privacy: .public)")
    })
  }

  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
               error: Error?) {
    log.notice("watch activated \(activationState.rawValue) reachable \(session.isReachable) companion \(session.isCompanionAppInstalled) error \(String(describing: error), privacy: .public)")
    let context = session.receivedApplicationContext
    if !context.isEmpty { apply(context) }
    DispatchQueue.main.async { self.reachable = session.isReachable }
    hello()
  }

  func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
    apply(applicationContext)
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    if let map = message["snapshot"] as? [String: Any] { apply(map) }
  }

  func sessionReachabilityDidChange(_ session: WCSession) {
    log.notice("watch reachable \(session.isReachable)")
    DispatchQueue.main.async { self.reachable = session.isReachable }
    if session.isReachable { hello() }
  }

  // MARK: Actions

  func rsvp(coming: Bool) {
    guard let next = snapshot?.next else { return }
    change { s in
      let before = s.next?.coming
      s.next?.coming = coming ? "yes" : "no"
      if before == "yes" && !coming { s.next?.attendees -= 1 }
      if before != "yes" && coming { s.next?.attendees += 1 }
    }
    send(["type": "rsvp", "meetingId": next.id, "coming": coming])
  }

  func saveProgress(page: Int) {
    guard let next = snapshot?.next else { return }
    change { $0.next?.page = page }
    send(["type": "progress", "meetingId": next.id, "page": page])
  }

  /// Voting for the book that has the vote takes it back.
  func vote(_ plan: Snapshot.Plan) {
    let takeBack = plan.mine
    change { s in
      for i in s.plans.indices {
        if s.plans[i].mine { s.plans[i].mine = false; s.plans[i].votes -= 1 }
        if s.plans[i].id == plan.id && !takeBack { s.plans[i].mine = true; s.plans[i].votes += 1 }
      }
    }
    send(["type": "vote", "planId": takeBack ? "" : plan.id])
  }

  func rate(_ meeting: Snapshot.ToRate, rating: Int) {
    change { $0.toRate = nil }
    send(["type": "rateMeeting", "meetingId": meeting.id, "rating": rating])
  }

  private func change(_ edit: (inout Snapshot) -> Void) {
    guard var s = snapshot else { return }
    edit(&s)
    snapshot = s
  }

  private func send(_ action: [String: Any]) {
    WKInterfaceDevice.current().play(.click)
    if demo {
      notice = "Demo: iPhone'a gönderilmedi."
      return
    }
    let session = WCSession.default
    guard session.activationState == .activated, session.isReachable else {
      queue(action)
      return
    }
    session.sendMessage(action, replyHandler: { reply in
      let ok = reply["ok"] as? Bool ?? false
      let message = reply["message"] as? String
      DispatchQueue.main.async {
        self.notice = message
        WKInterfaceDevice.current().play(ok ? .success : .failure)
        // Refused on the phone: take the real state back.
        if !ok { self.hello() }
      }
    }, errorHandler: { _ in
      self.queue(action)
    })
  }

  private func queue(_ action: [String: Any]) {
    WCSession.default.transferUserInfo(action)
    DispatchQueue.main.async {
      self.notice = "iPhone uzakta; bağlanınca gönderilecek."
    }
  }
}
