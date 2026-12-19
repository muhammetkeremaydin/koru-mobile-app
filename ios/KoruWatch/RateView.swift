import SwiftUI

/// Shown right after a meeting the member went to: how was the evening?
/// The Digital Crown picks 1 to 10, one button sends it.
struct RateView: View {
  @EnvironmentObject private var store: WatchStore
  let meeting: Snapshot.ToRate

  @State private var value: Double = 8
  @FocusState private var focused: Bool

  private var rating: Int { Int(value.rounded()) }

  var body: some View {
    VStack(spacing: 2) {
      Text(meeting.title)
        .font(.footnote)
        .lineLimit(1)
        .foregroundStyle(.secondary)
      Text("\(rating)")
        .font(.system(size: 46, weight: .bold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(rating >= 7 ? Koru.yellow : .white)
        .focusable(true)
        .focused($focused)
        .digitalCrownRotation(
          $value, from: 1, through: 10, by: 1,
          sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true
        )
        .accessibilityLabel("Buluşma puanı \(rating)")
      Text("Döner tuşla 1–10")
        .font(.footnote)
        .foregroundStyle(.secondary)
      Button {
        store.rate(meeting, rating: rating)
      } label: {
        Text("Gönder").font(.headline).frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      .tint(Koru.yellow)
      .foregroundStyle(.black)
    }
    .navigationTitle("Nasıldı?")
    .onAppear { focused = true }
  }
}
