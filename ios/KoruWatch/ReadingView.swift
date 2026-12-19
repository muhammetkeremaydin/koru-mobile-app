import SwiftUI

/// Page 2: how far the member is in the meeting's book, and how many pages
/// a day that leaves until the meeting.
struct ReadingView: View {
  let next: Snapshot.NextMeeting
  let pages: Int

  private var page: Int { min(next.page ?? 0, pages) }
  private var share: Double { pages == 0 ? 0 : Double(page) / Double(pages) }

  var body: some View {
    ScrollView {
    VStack(spacing: 6) {
      ZStack {
        Circle().stroke(Koru.card, lineWidth: 8)
        Circle()
          .trim(from: 0, to: share)
          .stroke(Koru.yellow, style: StrokeStyle(lineWidth: 8, lineCap: .round))
          .rotationEffect(.degrees(-90))
        VStack(spacing: 0) {
          Text("\(page)")
            .font(.system(size: 30, weight: .bold, design: .rounded))
            .monospacedDigit()
          Text("/ \(pages)")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
      .frame(width: 92, height: 92)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Sayfa \(page), toplam \(pages)")
      TimelineView(.periodic(from: .now, by: 3600)) { context in
        Text(Self.pace(page: page, pages: pages, until: next.date, now: context.date))
          .font(.footnote)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
          .foregroundStyle(.secondary)
      }
      NavigationLink {
        PageEditorView(next: next, pages: pages)
      } label: {
        Label("Sayfayı güncelle", systemImage: "digitalcrown.arrow.clockwise")
          .font(.footnote)
      }
    }
    }
    .navigationTitle("Okuma")
  }

  /// Pre-computed, so the wrist does not have to do the maths.
  static func pace(page: Int, pages: Int, until date: Date, now: Date) -> String {
    let left = pages - page
    if left <= 0 { return "Kitabı bitirdin." }
    let calendar = Calendar.current
    let days = calendar.dateComponents(
      [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
    ).day ?? 0
    if days <= 0 { return "\(left) sayfa kaldı." }
    let perDay = Int((Double(left) / Double(days)).rounded(.up))
    return "Buluşmaya kadar\ngünde \(perDay) sayfa"
  }
}

/// Level 3: the Digital Crown turns the page number; one button saves it.
struct PageEditorView: View {
  @EnvironmentObject private var store: WatchStore
  @Environment(\.dismiss) private var dismiss
  let next: Snapshot.NextMeeting
  let pages: Int

  @State private var value: Double = 0
  @FocusState private var focused: Bool

  private var page: Int { Int(value.rounded()) }

  var body: some View {
    VStack(spacing: 6) {
      Text("\(page)")
        .font(.system(size: 48, weight: .bold, design: .rounded))
        .monospacedDigit()
        .focusable(true)
        .focused($focused)
        .digitalCrownRotation(
          $value, from: 0, through: Double(pages), by: 1,
          sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true
        )
        .accessibilityLabel("Sayfa \(page)")
      Text("Döner tuşla çevir")
        .font(.footnote)
        .foregroundStyle(.secondary)
      HStack {
        Button("−10") { value = max(0, value - 10) }
        Button("+10") { value = min(Double(pages), value + 10) }
      }
      Button {
        store.saveProgress(page: page)
        dismiss()
      } label: {
        Text("Kaydet").font(.headline).frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      .tint(Koru.yellow)
      .foregroundStyle(.black)
      .disabled(page == (next.page ?? 0))
    }
    .navigationTitle(next.title)
    .onAppear {
      value = Double(min(next.page ?? 0, pages))
      focused = true
    }
  }
}
