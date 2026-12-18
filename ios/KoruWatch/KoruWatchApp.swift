import SwiftUI

@main
struct KoruWatchApp: App {
  @StateObject private var store = WatchStore()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environmentObject(store)
    }
  }
}

/// Vertical pages, turned with the Digital Crown: a meeting to rate (right
/// after one), the next meeting, reading progress and the vote.
struct RootView: View {
  @EnvironmentObject private var store: WatchStore
  @Environment(\.scenePhase) private var phase
  /// "-page N" launch argument for screenshots; otherwise decided below.
  @State private var page = UserDefaults.standard.integer(forKey: "page")

  var body: some View {
    NavigationStack {
      content
        .navigationTitle(store.snapshot?.groupName ?? "Koru")
    }
    .overlay(alignment: .bottom) { notice }
    .onChange(of: phase) { _, new in
      if new == .active { store.hello() }
    }
    // Right after a meeting, asking how it was comes first.
    .onAppear {
      if store.snapshot?.toRate != nil && UserDefaults.standard.object(forKey: "page") == nil {
        page = -1
      }
    }
    .onChange(of: store.snapshot?.toRate?.id) { _, id in
      if id == nil && page == -1 { page = 0 }
    }
  }

  @ViewBuilder private var content: some View {
    if let s = store.snapshot, s.state == .ready {
      TabView(selection: $page) {
        if let toRate = s.toRate {
          RateView(meeting: toRate).tag(-1)
        }
        if let next = s.next {
          NextMeetingView(next: next).tag(0)
          if let pages = next.pages, pages > 0 {
            ReadingView(next: next, pages: pages).tag(1)
          }
        } else {
          EmptyMeetingView(leader: s.plans.first).tag(0)
        }
        if !s.plans.isEmpty {
          VoteView(plans: s.plans).tag(2)
        }
      }
      .tabViewStyle(.verticalPage)
    } else {
      SetupView(snapshot: store.snapshot)
    }
  }

  /// The phone's answer for a moment, then gone.
  @ViewBuilder private var notice: some View {
    if let text = store.notice {
      Text(text)
        .font(.footnote)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color(white: 0.18)))
        .padding(.bottom, 4)
        .transition(.opacity)
        .task(id: text) {
          try? await Task.sleep(nanoseconds: 2_500_000_000)
          withAnimation { store.notice = nil }
        }
    }
  }
}

/// No meeting planned yet: what the club is voting for.
struct EmptyMeetingView: View {
  let leader: Snapshot.Plan?

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Label2(text: "Sıradaki buluşma")
      Text("Henüz planlanmadı")
        .font(.title3.weight(.semibold))
      if let leader {
        Text("Oylamada önde: \(leader.title)")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

/// Before the first data, signed out or without a club.
struct SetupView: View {
  let snapshot: Snapshot?

  private var message: String {
    switch snapshot?.state {
    case .signedOut: return "iPhone'da Koru'ya giriş yap."
    case .noGroup: return "iPhone'da bir kitap kulübü seç."
    default: return "iPhone'da Koru'yu aç; buluşmaların burada görünecek."
    }
  }

  var body: some View {
    VStack(spacing: 8) {
      Image(systemName: "book")
        .font(.system(size: 30, weight: .semibold))
        .foregroundStyle(.black)
        .frame(width: 52, height: 52)
        .background(RoundedRectangle(cornerRadius: 10).fill(Koru.yellow))
        .accessibilityHidden(true)
      Text("Koru").font(.title3.weight(.bold))
      Text(message)
        .font(.footnote)
        .multilineTextAlignment(.center)
        .foregroundStyle(.secondary)
    }
  }
}
