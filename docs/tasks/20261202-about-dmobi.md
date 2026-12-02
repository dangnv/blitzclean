# Task: Add About Us Page with Đmobi (`dmobi.tech`) Brand, Copyright & Attribution

- Repo: `/Users/dangnv/git/blitzclean` (branch `feat/about-dmobi`, base `d9bcaa5`)
- Quickstart SHA-256: `2537ccd2c48ec946817eacaf956d6afd92544084637620debad2021d8b2f52fd`

## Request (verbatim)

- **2026-12-02:** "Thêm cho tao phần about us, có thể để dưới  hoặc trên phần cài đặt: giới thiệu về bản quyền, công ty làm ra cái này và website, nhớ là tên Đmobi style chuẩn như dự án dmobi.tech ấy - mày check kỹ để làm phần này cho chuyên nghiệp, gọn, đơn giản, hiệu quả nhất - nghiên cứu thêm xem cần thiết thêm gì thì cho thêm"
- **2026-12-02:** "cho sub-agent thêm cho mục donate (mã QR ở việt nam - cái này có thể lấy từ server dmobi.tech - thiết lập trên admin - và paypal cho quốc tế - thiết lập trên dmobi)"
- **2026-12-02:** "với nghiên cứu thật kỹ và thêm cho tao ở tổng quan - mục mà có thể làm được ngay và an toàn"
- **2026-12-02:** "Ok làm hướng 1"
- **2026-12-02:** "build và chạy app nha "
  - Interpretation: Owner instructed to fix the final Codex Round 4/4 transient-read preservation detail, verify checks, commit, merge to `main`, and build & launch `dist/BlitzClean.app` without opening another Codex round.
  - Interpretation: (1) Add a dedicated **About Us** (`Về chúng tôi` / `About Us`) page below Settings in the sidebar (plus macOS `About BlitzClean` menu, Tray gear menu, and compact Settings link) styled after Đmobi (`dmobi.tech` native vector Đ wordmark, legal/copyright/MIT attributions with verbatim license texts, version diagnostics), including a **Donate / Support** card powered by `https://promo.dmobi.tech/v1/donate.json` (Vietnam QR + International PayPal managed from `admin.dmobi.tech`, implemented in `/Users/dangnv/git/dmobi` branch `feat/donate-settings`). (2) Add a researched, calm **Safe quick actions** (`Có thể làm ngay & an toàn`) section on Overview surfacing strictly non-destructive, reversible, or genuinely rebuildable actions runnable immediately without sudo (booted iOS Simulator shutdown, genuinely rebuildable caches with descendant freshness checks, Docker build cache & dangling images, Spotlight dev-cache exclusion, heavy workload backgrounding — excluding irreversible Trash, diagnostic logs, scratch temp files, and uncertain detached processes), deduplicated against Overview problem cards and reporting measured post-action results.

## Acceptance Criteria

1. Sidebar includes **About Us** (`CleanPage.about`, `Về chúng tôi` in VI) right below **Settings**, and macOS's `About BlitzClean` menu (`CommandGroup(replacing: .appInfo)`) and Tray gear menu open it directly.
2. Native SwiftUI `DmobiWordmark` accurately reproduces the `dmobi.tech` brand mark (exact Đ stem + `#2563EB → #06B6D4 → #10B981` gradient crossbar + `MOBI.tech` typography) without external bitmap assets.
3. About Us presents:
   - App identity: icon, name, version & build, macOS/architecture badge, local-first privacy summary, and 1-click **Copy version info** action.
   - Company identity (**Đmobi**): legal entity (`DMOBI Technology Company Limited` / `Công ty TNHH Công nghệ DMOBI`), Est. 2022, Hanoi, Tax ID `0109894972`, clickable `dmobi.tech` website, `contact@dmobi.tech` with 1-click copy & mailto, and compact links to Đmobi products (`Mewtor`, `Bật TV / TuneHop TV`).
   - Donate card: fetches `https://promo.dmobi.tech/v1/donate.json` with ETag (`304`) and local disk cache, strict host allowlists (`promo.dmobi.tech/donate/...`, `paypal.me`/`paypal.com`), crisp QR frame + bank copy actions + PayPal action, quiet hide when disabled/offline.
   - Copyright & Open-Source Attribution: clear `© 2026 Đmobi` copyright notice plus a collapsible **Open-source acknowledgments** section exposing full verbatim MIT license notices (BlitzClean + Buildkeep contributors, Sparkle + external notices, OrphanBar / Mohammed M. Abdelgwad) bundled into `Contents/Resources/` by `scripts/build-app.sh`.
4. Overview includes **Safe quick actions** (`Có thể làm ngay & an toàn`) with explicit allowlist for genuinely rebuildable caches (excluding `caches.logs` and scratch temp), descendant freshness validation in `DriveRemover.deleteContents`, no uncertain detached-process termination, action-scoped status messaging, error-preserving Simulator refresh with manual retry, and simulator-PID-aware plus lifecycle-aware periodic refresh.
5. Settings replaces the old duplicate footer block with a single clean link row to **About Us** (following `DESIGN.md`'s single-owner principle).
6. 100% localized in English and Vietnamese (`LocalizationCatalogVI.swift`, 0 duplicates, 0 missing keys, 0 format mismatches), adhering strictly to `docs/DESIGN.md` tokens (`blitzCard`, `blitzTable`, `BlitzRowDivider`, `BlitzType`).
7. Automated tests verify `CompanyBrand` data/localization/diagnostics/bundled license texts, `CleanPage.about` navigation/restoration, `DonateConfig`/`DonateModel` fetch/cache/304/invalidation, `AboutView` rendering in EN & VI, `OverviewSafeActions` eligibility/deduplication/status/simulator errors/PID refresh, `DriveRemover` descendant freshness, and catalog integrity; `swift-format lint --strict`, `plutil -lint`, and targeted `swift test` suites pass.

## Evidence outside the snapshot

- `dist/BlitzClean.app`: untracked release app bundle excluded from git (will be rebuilt and relaunched after clean cross-provider review).
- Server-side Donate Admin & Public API reference (separate repo, outside this snapshot): implemented in `/Users/dangnv/git/dmobi` on branch `feat/donate-settings` (D1 migration `crosspromo/migrations/0006_donate.sql`, `PUT /api/uploads?kind=donate_qr`, `PUT /api/donate`, `GET /v1/donate.json`, `GET /donate/:hash.(png|jpg|webp)`, and Admin UI view `Ủng hộ (Donate)`), verified locally against in-memory SQLite/R2 and `node:vm` (137/137 crosspromo tests + 12/12 site tests + local D1 migration pass); intentionally left unmerged on `feat/donate-settings` per owner instruction.
- **Open live verification gap (reported to owner):** End-to-end live verification of `admin.dmobi.tech` → `https://promo.dmobi.tech/v1/donate.json` → `BlitzClean.app` (enabling/disabling Donate, uploading/changing Vietnam QR & bank details, configuring PayPal URL, and verifying live HTTP `200`/`304` and QR rendering inside the running app) remains **open** because remote D1 migration (`npm run db:migrate:remote`) and production Cloudflare Worker deployment (`npx wrangler deploy`) require separate owner authorization and have not been executed yet. Client HTTP/cache/304/offline/URL-allowlist behavior is verified via injected mock loaders in `AboutAndSafeActionsTests`.
- **Open live GUI verification (reported to owner):** Interactive visual verification inside the rebuilt `dist/BlitzClean.app` (About Us, Donate states, and Overview Safe Quick Actions) will be performed after clean review & rebuild; `AboutAndSafeActionsTests` currently verifies positive `NSHostingView` layout size in EN & VI.
