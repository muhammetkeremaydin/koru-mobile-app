import SwiftUI

/// Page 3: the vote for the next book. One tap gives the member's single
/// vote, a tap on the same book takes it back.
struct VoteView: View {
  @EnvironmentObject private var store: WatchStore
  let plans: [Snapshot.Plan]

  var body: some View {
    List {
      Section {
        ForEach(plans) { plan in
          Button {
            store.vote(plan)
          } label: {
            HStack(spacing: 8) {
              Spine(color: plan.color, height: 30)
              VStack(alignment: .leading, spacing: 0) {
                Text(plan.title).font(.headline).lineLimit(2)
                Text("\(plan.votes) oy")
                  .font(.footnote)
                  .monospacedDigit()
                  .foregroundStyle(.secondary)
              }
              Spacer(minLength: 0)
              if plan.mine {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Koru.yellow)
              }
            }
          }
          .accessibilityLabel(plan.mine
            ? "\(plan.title), oyun burada, \(plan.votes) oy"
            : "\(plan.title), \(plan.votes) oy")
          .accessibilityHint(plan.mine ? "Oyunu geri alır" : "Bu kitaba oy verir")
        }
      } header: {
        Label2(text: "Sıradaki kitap oylaması")
      } footer: {
        Text("Her üyenin tek oyu var.")
      }
    }
  }
}
