import SwiftUI

/// Koru on a black OLED screen: the highlighter yellow for the one main
/// action, green for "you are coming", the book's cloth colour as accent.
enum Koru {
  static let yellow = Color(hex: "#FFE16B")
  static let green = Color(hex: "#30D158")
  static let red = Color(hex: "#FF453A")
  static let card = Color.white.opacity(0.12)
}

extension Color {
  /// "#RRGGBB"; anything else becomes Koru petrol.
  init(hex: String) {
    let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
    let value = UInt32(digits, radix: 16) ?? 0x23525B
    self.init(
      red: Double((value >> 16) & 0xFF) / 255,
      green: Double((value >> 8) & 0xFF) / 255,
      blue: Double(value & 0xFF) / 255
    )
  }
}

/// Small uppercase label, like the yellow labels on the phone.
struct Label2: View {
  let text: String
  var color: Color = Koru.yellow

  var body: some View {
    Text(text.uppercased(with: Locale(identifier: "tr_TR")))
      .font(.system(size: 12, weight: .bold, design: .rounded))
      .foregroundStyle(color)
  }
}

/// A book spine in the cloth colour of its cover on the phone.
struct Spine: View {
  let color: String
  var height: CGFloat = 34

  var body: some View {
    RoundedRectangle(cornerRadius: 2)
      .fill(Color(hex: color))
      .overlay(
        RoundedRectangle(cornerRadius: 2).stroke(Color(hex: "#C9A24A"), lineWidth: 1)
      )
      .frame(width: height * 0.68, height: height)
      .accessibilityHidden(true)
  }
}

enum Format {
  static let locale = Locale(identifier: "tr_TR")

  /// "24 Ara Per · 19:00"
  static func day(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = locale
    f.dateFormat = "d MMM EEE · HH:mm"
    return f.string(from: date)
  }

  static func time(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = locale
    f.dateFormat = "HH:mm"
    return f.string(from: date)
  }

  /// The hero of the first page: what is left until the meeting, as big
  /// as it can be read in two seconds.
  static func countdown(to date: Date, now: Date) -> (value: String, unit: String) {
    let calendar = Calendar.current
    let seconds = date.timeIntervalSince(now)
    if seconds <= 0 { return ("Şimdi", "buluşma başladı") }
    if seconds < 3 * 3600 {
      let minutes = Int(seconds / 60)
      return minutes < 60
        ? ("\(minutes)", "dakika kaldı")
        : ("\(minutes / 60) sa \(minutes % 60)", "dakika kaldı")
    }
    let days = calendar.dateComponents(
      [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
    ).day ?? 0
    switch days {
    case 0: return (time(date), "bugün")
    case 1: return (time(date), "yarın")
    default: return ("\(days)", "gün kaldı")
    }
  }

  /// "Elif, Kerem ve Zeynep" (the member is not in [names]).
  static func names(_ names: [String], andMe: Bool) -> String {
    var all = names
    if andMe { all.append("sen") }
    guard all.count > 1 else { return all.first ?? "" }
    return all.dropLast().joined(separator: ", ") + " ve " + all.last!
  }
}
