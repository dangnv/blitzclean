# Task: BlitzClean Localization (English Primary + Vietnamese + Auto-Detect)

- Repo: `/Users/dangnv/git/blitzclean` (branch `feat/localization-vi-en`, base `c8e9947`)
- Quickstart SHA-256: `2537ccd2c48ec946817eacaf956d6afd92544084637620debad2021d8b2f52fd`

## Request (verbatim)

- **2026-12-02:** "Hỗ trợ cho tao ngôn ngữ tiếng việt nữa nha, ngôn ngữ tiếng anh là ngôn ngữ chính (sau này có thể mở rộng sang một vài ngôn ngữ khác), và tự động detect ngôn ngữ của user để chọn ban đầu cho chuẩn."
- **2026-12-02:** "tiếp tục"
- **2026-12-02:** "nhớ text và text translation tối ưu"
- **2026-12-02:** "đã có chỗ đổi ngôn ngữ chưa?"
- **2026-12-02:** "làm tiếp hướng 1 đi"
- **2026-12-02:** "với chú ý. là tools này chạy cá nhân, local nên làm hiệu quả tối đa có thể nhé, vì không phụ thuộc vào apple"
- **2026-12-02:** "Ok làm tiếp đi"
- **2026-12-02:** "Ok làm hướng 1."
  - Interpretation: Add an extensible multi-language architecture to BlitzClean with English (`en`) as the canonical primary language and fallback, Vietnamese (`vi`) as the first added locale, BCP-47 auto-detection from `Locale.preferredLanguages` on initial launch (`Auto (System)` default), a live Settings language switcher (`Auto / English / Tiếng Việt`) with immediate re-render (no restart), localized UI across Navigation/Sidebar, Tray, Settings, Overview, Memory, CPU, Storage tabs, Background Load, Smart Restart, and AI Advisor (including instructing AI Advisor to respond in Vietnamese when Vietnamese is active), plus concise, accurate, natural Vietnamese copy audited for placeholder parity. Following Codex Round 5/5, Jang approved Option 1 (`"Ok làm hướng 1."`): fix all 3 remaining Codex Round 5 findings (`BackgroundLoadModel.scan` same-turn queuing, `BackgroundLoadActions.turnOffResult` loaded-without-PID check, and `MemoryRisk`/`DiskRisk`/`DiskAssessment`/`MemoryQuitSafety`/`MemoryRescueModel` localization), add regression tests, run full lint & test checks, then commit, merge into `main`, and rebuild/launch `dist/BlitzClean.app` without an additional Codex round.

## Acceptance Criteria

1. Extensible `AppLanguage` / `AppLanguagePreference` / `AppLocalization` / `L10n` architecture with English (`en`) as canonical primary language and safe fallback; adding future languages requires only adding an enum case and one catalog file.
2. Initial language defaults to `.auto`, auto-detecting the first supported BCP-47 primary language code from `Locale.preferredLanguages` (e.g., `vi-VN` → `.vi`, `en-VN` → `.en`, unsupported → `.en`) and persisting manual overrides in `UserDefaults`.
3. `Settings` includes a Language selector (`Auto / English / Tiếng Việt`) that updates the UI live without restarting the app.
4. Core user-facing UI surfaces (Sidebar, Page headers, Tray, Settings, Overview, Memory, CPU, Storage tabs, Background load, Smart Restart, Confirmation cards, and AI Advisor) support both English and optimized, concise, natural Vietnamese copy.
5. AI Advisor appends a response-language instruction when Vietnamese is active while preserving exact English technical identifiers and `<action .../>` tags.
6. Automated tests in `Tests/BlitzCleanTests/LocalizationTests.swift` verify auto-detection, preference persistence, Vietnamese catalog non-emptiness & placeholder parity, sidebar/AI Advisor localization; `swift-format lint --strict`, `plutil -lint`, and `./scripts/build-app.sh` pass.

## Evidence outside the snapshot

- `dist/BlitzClean.app`: untracked release app bundle excluded from git (will be rebuilt after clean cross-provider review and relaunched for live verification).
- Live GUI verification of live EN ↔ VI switching inside `BlitzClean.app`: open until rebuilt and launched after review.
