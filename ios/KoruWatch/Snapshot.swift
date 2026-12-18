import Foundation

/// What the iPhone sends: the same map Flutter builds in
/// lib/app/watch/watch_snapshot.dart. Missing optional fields are left out
/// on the phone, so every field is read defensively.
struct Snapshot: Equatable {
  enum State: String {
    case ready, signedOut, noGroup
  }

  struct NextMeeting: Equatable {
    var id: String
    var date: Date
    var location: String
    var chapters: String?
    var bookId: String
    var title: String
    var author: String
    var pages: Int?
    var page: Int?
    var color: String
    /// "yes", "no" or "unknown".
    var coming: String
    var attendees: Int
    var names: [String]
  }

  struct Plan: Equatable, Identifiable {
    var id: String
    var title: String
    var author: String
    var votes: Int
    var mine: Bool
    var color: String
  }

  struct ToRate: Equatable {
    var id: String
    var title: String
    var date: Date
    var location: String
  }

  var state: State
  var at: Date
  var me: String
  var groupName: String
  var members: Int
  var next: NextMeeting?
  var plans: [Plan]
  var toRate: ToRate?

  init?(_ map: [String: Any]) {
    guard let state = State(rawValue: map["state"] as? String ?? "") else { return nil }
    self.state = state
    at = Snapshot.date(map["at"]) ?? Date()
    me = map["me"] as? String ?? ""
    let group = map["group"] as? [String: Any] ?? [:]
    groupName = group["name"] as? String ?? ""
    members = Snapshot.int(group["members"]) ?? 0

    if let n = map["next"] as? [String: Any],
       let id = n["id"] as? String,
       let date = Snapshot.date(n["date"]) {
      next = NextMeeting(
        id: id,
        date: date,
        location: n["location"] as? String ?? "",
        chapters: n["chapters"] as? String,
        bookId: n["bookId"] as? String ?? "",
        title: n["title"] as? String ?? "",
        author: n["author"] as? String ?? "",
        pages: Snapshot.int(n["pages"]),
        page: Snapshot.int(n["page"]),
        color: n["color"] as? String ?? "#23525b",
        coming: n["coming"] as? String ?? "unknown",
        attendees: Snapshot.int(n["attendees"]) ?? 0,
        names: n["names"] as? [String] ?? []
      )
    }

    plans = (map["plans"] as? [[String: Any]] ?? []).compactMap { p in
      guard let id = p["id"] as? String else { return nil }
      return Plan(
        id: id,
        title: p["title"] as? String ?? "",
        author: p["author"] as? String ?? "",
        votes: Snapshot.int(p["votes"]) ?? 0,
        mine: p["mine"] as? Bool ?? false,
        color: p["color"] as? String ?? "#23525b"
      )
    }

    if let r = map["toRate"] as? [String: Any],
       let id = r["id"] as? String,
       let date = Snapshot.date(r["date"]) {
      toRate = ToRate(
        id: id,
        title: r["title"] as? String ?? "",
        date: date,
        location: r["location"] as? String ?? ""
      )
    }
  }

  /// Apple Watch hardware is 32-bit (arm64_32): milliseconds since 1970 do
  /// not fit in Int there, so numbers go through NSNumber and Double.
  static func date(_ value: Any?) -> Date? {
    guard let ms = (value as? NSNumber)?.doubleValue else { return nil }
    return Date(timeIntervalSince1970: ms / 1000)
  }

  static func int(_ value: Any?) -> Int? {
    (value as? NSNumber)?.intValue
  }
}

/// Sample data for the simulator, opened with the "-demo YES" launch
/// argument (screenshots, trying the app without an iPhone).
enum DemoData {
  static func snapshot(now: Date = Date()) -> [String: Any] {
    let day = 86_400.0
    let next = Calendar.current.date(
      bySettingHour: 19, minute: 0, second: 0, of: now.addingTimeInterval(3 * day)) ?? now
    return [
      "v": 1,
      "state": "ready",
      "at": now.timeIntervalSince1970 * 1000,
      "me": "Efe",
      "group": ["id": "demo-moda", "name": "Moda Okurları", "members": 5] as [String: Any],
      "next": [
        "id": "demo-m4",
        "date": next.timeIntervalSince1970 * 1000,
        "location": "Kadıköy, kitapçı kafe",
        "chapters": "1-4. bölüm",
        "bookId": "demo-tutunamayanlar",
        "title": "Tutunamayanlar",
        "author": "Oğuz Atay",
        "pages": 724,
        "page": 120,
        "color": "#2b4468",
        "coming": "unknown",
        "attendees": 3,
        "names": ["Elif", "Kerem", "Zeynep"],
      ] as [String: Any],
      "plans": [
        ["id": "p1", "title": "Puslu Kıtalar Atlası", "author": "İhsan Oktay Anar",
         "votes": 2, "mine": false, "color": "#6b2f36"],
        ["id": "p2", "title": "İnce Memed", "author": "Yaşar Kemal",
         "votes": 2, "mine": false, "color": "#23525b"],
        ["id": "p3", "title": "Suç ve Ceza", "author": "Fyodor Dostoyevski",
         "votes": 0, "mine": false, "color": "#3d5a3c"],
      ] as [[String: Any]],
      "toRate": [
        "id": "demo-m3",
        "title": "Saatleri Ayarlama Enstitüsü",
        "date": now.addingTimeInterval(-2 * day).timeIntervalSince1970 * 1000,
        "location": "Moda Sahili",
      ] as [String: Any],
    ]
  }
}
