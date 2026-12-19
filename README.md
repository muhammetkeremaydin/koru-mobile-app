# Koru

**MTM4681 Mobile Programming · Project Milestone 1 (design & architecture)**
Team 4 · Yıldız Technical University · Fall 2026 · Repository: [muhammetkeremaydin/koru-mobile-app](https://github.com/muhammetkeremaydin/koru-mobile-app)

**Koru** is a native Flutter (Android + iOS) app for small, in-person Turkish book clubs: see the next meeting, say “Geliyorum”, rate the book and the meeting separately, keep a shelf of everything you read (with the club or on your own), and vote on what to read next, with the club's history kept automatically. Data lives in Firebase (Authentication + Cloud Firestore); book details come from the Open Library API.

## Contributors

| Name | GitHub | Main responsibility |
| --- | --- | --- |
| Ahmet Efe Gürel | [@ahmetefegurel](https://github.com/ahmetefegurel) | Firebase data layer, auth, meeting & review features |
| Muhammet Kerem Aydın | [@muhammetkeremaydin](https://github.com/muhammetkeremaydin) | Design system, navigation, plan & profile features |

## Figma (view access granted to the instructor)

| Deliverable | Link |
| --- | --- |
| Figma file (wireframes, mockups, styles, prototype) | https://www.figma.com/design/XKC6fYGfZ3pcLfCgGDakab |
| Wireframes (page `01 Wireframes`) | https://www.figma.com/design/XKC6fYGfZ3pcLfCgGDakab?node-id=0-1 |
| Mockups light + dark, color variables, text styles, components (page `02 Mockups & Styles`) | https://www.figma.com/design/XKC6fYGfZ3pcLfCgGDakab?node-id=1-4 |
| Prototype (page `03 Prototype`) | https://www.figma.com/design/XKC6fYGfZ3pcLfCgGDakab?node-id=1-5 |
| Prototype, presentation view (flow “Ana akış”) | https://www.figma.com/proto/XKC6fYGfZ3pcLfCgGDakab?node-id=9-2&starting-point-node-id=9%3A2 |

## Milestone 1 deliverables

| # | Deliverable | File |
| --- | --- | --- |
| 0 | **Milestone report** (problem, competitor analysis, features → course topics) | [`docs/milestone-report.pdf`](docs/milestone-report.pdf) |
| 1 | Design justification (2 pages) | [`docs/design-justification.pdf`](docs/design-justification.pdf) |
| 2 | User flow diagram | [`docs/user-flow.pdf`](docs/user-flow.pdf) |
| 3 | Wireframes | Figma + [`design/wireframes/`](design/wireframes) |
| 4 | Mockups | Figma + [`design/mockups/`](design/mockups) |
| 5 | Prototype | Figma (connections documented in [`design/FIGMA.md`](design/FIGMA.md)) |
| 6 | Architecture & protocols | [`docs/architecture-protocols.pdf`](docs/architecture-protocols.pdf) |

## Screens

| | | | |
| --- | --- | --- | --- |
| ![Login](design/previews/light-01-giris.png) | ![Home](design/previews/light-03-ana-sayfa.png) | ![Meeting](design/previews/light-05-bulusma-detay.png) | ![Plan](design/previews/light-07-plan.png) |
| 01 Giriş | 03 Ana sayfa | 05 Buluşma detayı | 07 Plan |
| ![Review dark](design/previews/dark-06-degerlendirme.png) | ![Meetings](design/previews/light-04-bulusmalar.png) | ![Add book](design/previews/light-08-kitap-oner.png) | ![Profile dark](design/previews/dark-09-profil.png) |
| 06 Değerlendir (dark) | 04 Buluşmalar | 08 Kitap öner | 09 Profil (dark) |

## MVP features → course topics

| Feature | Course topic |
| --- | --- |
| Login, session, group selection, auth-guarded routes | Firebase Auth, navigation (`go_router` redirect) |
| Home / meetings list / meeting detail with tabs that keep state | Widgets & layouts, `StatefulShellRoute` |
| Meetings, plans, reviews synced live from Cloud Firestore | Cloud data, async streams, error states |
| RSVP, separate book and meeting ratings (1–10), voting with one active vote | MVVM + Provider (`ChangeNotifier`) |
| Book search (Open Library) | Networking: `http` + JSON |
| Offline meeting history, favorites, saved accounts, review drafts, personal shelf (books read and meetings attended) | Local DB: `sqflite` (SQLite), `shared_preferences` |
| Review tabs, vote and RSVP transitions | Animation |
| Works upright and sideways: the tabs move to a side rail, home, meeting detail and profile split into two columns, content keeps a readable width and stays out of the notch | Responsive layout (`MediaQuery.orientationOf`, `LayoutBuilder`, `NavigationRail`) |

## Apple Watch companion (watchOS)

Flutter does not compile to watchOS, so the watch app is native SwiftUI (`ios/KoruWatch`), embedded in the iPhone app. It talks to Flutter through a two-hop bridge: Dart `MethodChannel('koru/watch')` → `ios/Runner/WatchBridge.swift` → WatchConnectivity (`WCSession`) → the watch. Only the quick, wrist-sized tasks are on the watch; everything else stays on the phone.

| Page (turn the Digital Crown) | What it does |
| --- | --- |
| Nasıldı? | Right after a meeting you went to (14 days): pick 1–10 with the crown, send |
| Sıradaki buluşma | Countdown, book, place, who is coming; one button: Geliyorum / Gelemiyorum |
| Okuma | Progress ring for the meeting's book and pages per day until the meeting; crown page editor |
| Oylama | The top suggested books; one tap gives your single vote, a second tap takes it back |

- **Phone → watch:** after every data change the phone builds a snapshot (`lib/app/watch/watch_snapshot.dart`) and sends it as the application context, so the watch has the latest state even if it was closed. The watch keeps it on disk and works with the phone away.
- **Watch → phone:** `sendMessage` with a reply when the phone is reachable, `transferUserInfo` (queued) when it is not. The phone checks every action again with the same rules as its screens (`lib/app/watch/watch_actions.dart`) and the watch shows the answer.
- **Watch design:** black OLED background, rounded monospaced numbers, one main action per page, details hidden in Always-On (`isLuminanceReduced`), haptics on actions. The phone shows the watch state under Profil › Hesap › Apple Watch.

**Run it:** open `ios/Runner.xcworkspace` in Xcode, run `flutter run` on an iPhone simulator that is paired with an Apple Watch simulator, then choose the **KoruWatch** scheme and the paired watch and press Run. Without the phone the watch can show sample data: Product › Scheme › Edit Scheme › Arguments › enable `-demo YES`. The workflow in `.github/workflows/watch.yml` builds both on a GitHub Mac and takes screenshots.

## Tech stack (planned)

Flutter 3 · Dart 3 · `firebase_core` · `firebase_auth` · `cloud_firestore` · `sqflite` · `provider` · `go_router` · `http` · `shared_preferences` · `google_fonts` · `intl` · `share_plus` · `url_launcher` · `app_links`

## Repository layout

```
docs/          PDFs for the milestone (+ diagram sources in docs/src)
design/        wireframes/ and mockups/ (SVG, importable into Figma), previews/ (PNG), FIGMA.md
lib/core/      theme/ (Notebook palette, type scale, light/dark), widgets/ (shared UI parts) and layout/ (upright and sideways layouts)
lib/data/      models/ (plain Dart classes) and local/ (SQLite schema, DAOs, LocalStore)
lib/app/       routing (go_router: login guard, 4 tabs with their own back stacks), session, watch/ (bridge to the Apple Watch)
ios/KoruWatch/ the Apple Watch app (SwiftUI); ios/Runner/WatchBridge.swift connects it to Flutter
lib/features/  one folder per screen group (auth, groups, home, meetings, plan, profile)
assets/fonts/  Bricolage Grotesque and Literata (variable fonts, OFL)
test/          unit tests; test/local runs the database against in-memory SQLite
```

Already in place: the on-device database, the theme (light and dark, contrast checked in tests), the shared widgets and navigation between all screens of the design (login, group picker, the four tabs, full-screen review and book pages). Screen contents, Open Library and Firebase come next; until then each screen shows what it will hold.

## Local database (sqflite)

The app keeps an offline-first copy on the phone: accounts that signed in on the device (e-mail, name, optional birth year, last login), group memberships, books and favorites, past and upcoming meetings, the member's RSVPs, meeting reviews (drafts included), a shelf of book reviews (club books and books read outside the club) and sync times. Firestore stays the source of truth; passwords are never stored locally.

| Table | Holds |
|---|---|
| `accounts` | one row per account used on this device, exactly one `is_current` |
| `groups`, `group_memberships` | cached clubs and each account's role in them |
| `books`, `favorites` | book cache (Open Library or manual) and each account's favorites |
| `meetings` | meetings of the cached groups, used for "Önceki buluşmalar" and search |
| `my_rsvps`, `meeting_reviews` | the member's answers per meeting; a meeting review stays `is_draft = 1` until sent |
| `book_reviews` | the member's shelf: status, page, rating and comment per book, `source` = `club` or `personal` |
| `sync_state` | last mirror time per Firestore collection |

Code: `lib/data/local/schema.dart` (tables, checks, foreign keys with `ON DELETE CASCADE`), `migrations.dart` (versioned `onUpgrade`; version 2 splits the old one-per-meeting review into book and meeting reviews and keeps existing data), `dao/` (one DAO per table group), `sqlite_local_store.dart` (implements `LocalStore`, multi-row writes in transactions), `demo_seed.dart` (sample data for UI work).

Run the tests (no emulator needed, uses `sqflite_common_ffi`):

```bash
flutter pub get
flutter test
```
