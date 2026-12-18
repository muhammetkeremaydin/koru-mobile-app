import SwiftUI

/// Page 1, the two-second glance: how long until the meeting, which book,
/// where, and the one action that matters on the wrist: "Geliyorum".
struct NextMeetingView: View {
  @EnvironmentObject private var store: WatchStore
  @Environment(\.isLuminanceReduced) private var dimmed
  let next: Snapshot.NextMeeting

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 6) {
        // Redraws every minute, also with the wrist down.
        TimelineView(.periodic(from: .now, by: 60)) { context in
          let left = Format.countdown(to: next.date, now: context.date)
          HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(left.value)
              .font(.system(size: 40, weight: .bold, design: .rounded))
              .monospacedDigit()
              .minimumScaleFactor(0.6)
              .lineLimit(1)
            Text(left.unit)
              .font(.system(size: 15, weight: .semibold, design: .rounded))
              .foregroundStyle(.secondary)
          }
          .accessibilityElement(children: .combine)
        }
        HStack(alignment: .top, spacing: 8) {
          Spine(color: next.color)
          VStack(alignment: .leading, spacing: 1) {
            Text(next.title)
              .font(.headline)
              .lineLimit(2)
            Text(Format.day(next.date))
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
        }
        if !dimmed {
          answer
            .padding(.top, 2)
          VStack(alignment: .leading, spacing: 2) {
            Label(next.location, systemImage: "mappin")
            if let chapters = next.chapters {
              Label(chapters, systemImage: "bookmark")
            }
            Label(attendeeLine, systemImage: "person.2")
          }
          .font(.footnote)
          .foregroundStyle(.secondary)
          .padding(.top, 4)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .navigationTitle("Sıradaki")
  }

  private var attendeeLine: String {
    if next.attendees == 0 { return "Henüz kimse gelmiyor" }
    let names = Format.names(next.names, andMe: next.coming == "yes")
    return "\(next.attendees) kişi: \(names)"
  }

  /// One main button; the other answer stays as a quiet text button.
  @ViewBuilder private var answer: some View {
    if next.coming == "yes" {
      HStack {
        Image(systemName: "checkmark.circle.fill").foregroundStyle(Koru.green)
        Text("Geliyorsun").font(.headline)
      }
      .accessibilityElement(children: .combine)
      Button("Gelemiyorum") { store.rsvp(coming: false) }
        .buttonStyle(.plain)
        .font(.footnote)
        .foregroundStyle(Koru.yellow)
        .padding(.top, 2)
    } else {
      if next.coming == "no" {
        Text("Gelemeyeceğini söyledin.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      Button {
        store.rsvp(coming: true)
      } label: {
        Text("Geliyorum").font(.headline).frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      .tint(Koru.yellow)
      .foregroundStyle(.black)
      if next.coming == "unknown" {
        Button("Gelemiyorum") { store.rsvp(coming: false) }
          .buttonStyle(.plain)
          .font(.footnote)
          .foregroundStyle(Koru.yellow)
          .frame(maxWidth: .infinity)
      }
    }
  }
}
