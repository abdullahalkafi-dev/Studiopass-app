# Design update VA1: change log (mobile app)

Purpose: restyle the app to the client's VA1 design (sent 2026-12-20) **without changing business logic**.
Every entry says what changed, which files, why, and how to undo it. Newest entries at the bottom of each phase.
Client reference screens are kept locally (not in git): `dev/client/va1-design-feedback-2026-12/screenshots/client-app/`.

## Decisions (owner, 2026-12-22)
| # | Decision | Why |
|---|---|---|
| D1 | Mobile app first; dashboard later; client-clarification items after that | Dashboard changes are bigger and partly need client answers |
| D2 | Login, OTP and phone screens: colour theme only, no layout change | Client said a new login design is coming |
| D3 | Home tabs keep our names (Radios, TVs, Channels, Followed); no "Creators" tab | We have no creators category; renaming waits for the client |
| D4 | Keep the follower count, shown small and compact under the heart (e.g. 1.3K); full number on station details | Our feature; the client design has no count, so keep it quiet to keep rows compact |
| D5 | Station row: remove "Details" and "Message" buttons. Tap row = open chat. Tap name = station details. Tap logo = station status if it has an active one (ring shows it), otherwise station details. Chat header tap = station details | Client asked for one clear message action; the logo rule matches the status ring pattern |
| D6 | Add filter tabs: Chats (All / Unread / Favourites), Calls (All / Connected / No answer), Notifications (All / Unread) | Better UX, matches client; filters existing data in the app, no API change |
| D7 | Studio Credits becomes one hub: balance, buy credits, payment history, statements. Home "My Wallet" and More > "Studio Credits" both open it. Buy stays hidden when PAYMENTS_ENABLED=false | Client design groups these; one place for money |
| D8 | Keep our extra features (My Wallet, QR scanner, stickers, camera, statements, payment history) in the new style | System needs; client design simply does not show them |

## Phase 1: foundation (theme tokens, shared widgets)
### 1.1 Colour palette and light default (2026-12-22 13:20 BST)
- **What:** New light palette from the client tokens: text #081526, muted #51667A, lines #D9E6EF, input/surface #F0F6FA, accent text #006E9E, card border #DCEBF4. Primary changes from #00B2FF to the client #00B4F5, and text on primary is now dark (#021320) as in his buttons. New dark palette from the client spec: page #090C0E, surface #171C20, text #F6F8FA, accent #43CAFF. New tokens `accentText`, `chip`, `chipText`, `cardBorder` and `AppColors.ctaGradient` / `AppColors.live` for the later screens. Chat colours: my bubble #00699A and light blue date chips, as in his chat. App bars now use the page colour. Shared defaults for cards (radius 19, thin border), dividers, switches and elevated buttons. The app now starts in **light mode** when the user has not picked a theme; a saved choice is still respected.
- **Files:** `lib/core/theme/app_colors.dart`, `lib/core/theme/app_theme.dart`, `lib/core/theme/chat_style.dart`, `lib/core/controllers/theme_controller.dart`, and 21 hard-coded `0xFF00B2FF` values replaced with `0xFF00B4F5` across screens.
- **Why:** The client design is light-first with a calm blue and thin blue-grey lines; everything else builds on these tokens. A global text-field style was tried and dropped, because 12 fields set their own look and would have changed shape.
- **Undo:** revert this commit.


## Phase 2: screens
### 2.1 Station row: one message action, name and logo taps, compact count (2026-12-22 13:23 BST)
- **What:** Rebuilt the shared station row used on Home (Radios, TVs, Channels, Followed) and in Search, following his row card: radius 19, thin blue-grey border, soft shadow, 56 px logo, bold 16 px name with a verified tick, and under it a blue level icon with the show name when live, or "Off air". The "Message" and "Details" buttons are gone. On the right are the heart, with the follower count under it in small grey text (1.3K, 12K, 2.4M), and his light-blue chat tile.
  - Taps: row = open chat (channels open Vote / Challenges as before). Name = station details. Logo = the station's status when it has one, otherwise details. Heart = follow.
  - A status shows as a ring around the logo: orange-pink if not yet seen, grey if seen. The ring comes from the Status tab's existing feed, which Home now loads 2 seconds after opening.
  - The station details page shows the full follower number (12,480) instead of "12.5k".
  - The chat header already opened station details, so no change was needed there.
- **Files:** `lib/core/widgets/broadcast_item_card.dart`, `lib/core/utils/station_status_link.dart` (new), `lib/features/home/screens/home_screen.dart`, `lib/features/station/screens/station_detail_screen.dart`.
- **Why:** Decisions D4 and D5. The client asked for one clear message action, and the chat tile in his design is that action. The tile does the same thing as tapping the row, so it is not a second "Message" button and needs no logic.
  - Only one request was added: the existing status feed is fetched earlier, a single call after a 2-second delay. The rest is layout and taps.
- **Undo:** revert this commit. To drop only the chat tile, delete the last `GestureDetector` in the row.

