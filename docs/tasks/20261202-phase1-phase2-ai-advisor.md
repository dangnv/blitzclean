# Task: BlitzClean Phase 1 (Dev-Aware Gaps) + Phase 2 (AI Advisor + HITL)

- Repo: `/Users/dangnv/git/blitzclean` (branch `feat/dev-gaps-and-ai-advisor`)
- Quickstart SHA-256: `2537ccd2c48ec946817eacaf956d6afd92544084637620debad2021d8b2f52fd`

## Request (verbatim)

- **2026-12-02:** "OK, tao có nên làm một ứng dụng trên mac os để tối ưu những việc này không? và tích hợp AI để hỗ trợ việc này. Tìm hiểu kỹ xem có opensource nào hỗ trợ việc này chưa? để làm cho nhanh hơn"
- **2026-12-02:** "Ok mày check luôn, nghiên cứu kỹ và đề xuất triển khai"
- **2026-12-02:** "@[Quote] cái này này, fork rồi lấy code về xem"
  - Quoted: "Xem thử ChenYCL/MacPulseAI và blitzreels/blitzclean trước xem đã đáp ứng 70–80% nhu cầu chưa."
- **2026-12-02:** "Ok làm luôn phase 1 và 2."
  - Interpretation: On the `dangnv/blitzclean` fork, implement Phase 1 (Antigravity & Gemini CLI detection in `AIThreads`, Multipass VM detection + safe `multipass stop` control, Spotlight cache exclusion detection/action, Smart App Restart isolating user Chrome from Playwright automation and clearing stale `SingletonLock` symlinks + relaunching with `open -n -a`, plus fixing the Swift 6.3.3 type-checker compile error in `ConnectedDrivesView.swift`) and Phase 2 (on-demand AI Advisor page with Local CLI zero-key mode and BYOK OpenAI/Anthropic/Gemini APIs with Keychain storage, sanitized system snapshot, and HITL action cards routing strictly through BlitzClean's own safe executors with explicit user confirmation — never arbitrary shell).
- **2026-12-02:** "Ok sửa và chạy thêm đi"
  - Interpretation: Approved fixing the remaining 3 Codex Round 3 findings, narrowing Local CLI to `claude` (which enforces `--tools ""`, `--strict-mcp-config`, `--setting-sources ""`, `--disable-slash-commands`, `--system-prompt`, and `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` while OpenAI/Anthropic/Gemini remain available via BYOK APIs), and running 1 additional bounded Codex verification round (4/4).
- **2026-12-02:** "@[Quote] làm tiếp đi" (Quoted: "Thêm check capability fail-closed + test rồi chạy thêm 1 vòng Codex cuối (5/5), hay")
  - Interpretation: Approved adding fail-closed `claude --help` capability validation + controlled loopback sentinel isolation test and running 1 final Codex verification round (5/5).
- **2026-12-02:** "làm nốt phần còn lại xong rồi build và mở app"
  - Interpretation: Add `claude --version >= 2.1.0` check and positive-control loopback sentinel test (verified on Claude Code `2.1.330`), commit, merge into `main`, rebuild `dist/BlitzClean.app`, and launch the app.

## Acceptance Criteria

1. `ConnectedDrivesView.swift` compiles cleanly on Swift 6.3.3 / Xcode 26.6.
2. `AIThreads` recognizes Antigravity (`agy`, `language_server --override_ide_name antigravity`) and Gemini CLI (`gemini`) as first-class `AITool` cases.
3. `BackgroundLoad` parses Multipass VM names from QEMU args (including root-owned QEMU VMs), offers confirmed `Stop VM` (`multipass stop <name>`), detects Spotlight indexing thrash on unexcluded dev caches (`~/.gradle`, `~/Library/Developer/CoreSimulator`, `~/.npm`, `~/.cache`), and allows excluding them via `.metadata_never_index`; `turnOff` verifies `launchctl bootout` and `launchctl list` output before claiming stopped.
4. `SmartRestart` gracefully restarts apps from `ResourceConsumersView`'s action menu; for Google Chrome it positively identifies the unique default-profile user Chrome process from argv (rejecting automation/remote-debugging/custom profiles), re-verifies identity before `SIGTERM`, unlinks only verified stale `Singleton*` symlinks when the recorded PID is dead (reporting unlink failures), and relaunches with `open -n -a`.
5. New `AI Advisor` page (`CleanPage.advisor`, `⌘7`) operates strictly on-demand (no background polling), supports Local CLI (`claude` in isolated tool-disabled & memory-disabled mode) and BYOK APIs (OpenAI, Anthropic, Gemini) with macOS Keychain API key storage, sends only a strictly allowlisted sanitized snapshot (no env vars, chat titles, `toolKey` positional args, or LaunchAgent command args), parses typed `<action .../>` HITL proposals (rejecting arbitrary shell), and executes generation-bound confirmed actions only through BlitzClean's safe executors with measured memory results.
6. Unit tests in `Tests/BlitzCleanTests/Phase1And2Tests.swift`, `swift-format lint --strict`, `plutil -lint`, and `./scripts/build-app.sh` pass.

## Evidence outside the snapshot

- `dist/BlitzClean.app`: untracked release app bundle built via `BLITZCLEAN_BUILD_JOBS=2 ./scripts/build-app.sh` (exited 0, codesigned cleanly). Not committed to git.
- Full test suite run (`BLITZCLEAN_BUILD_JOBS=2 ./scripts/check.sh`): 520/522 tests in 105 suites passed; 2 preexisting environment-dependent tests failed (`BuildBrakeTests.swift:222` expects `terminal == nil` which fails inside an interactive PTY `ttys002`; `WorkspaceControlTests.swift:22` launches an external terminal command blocked in non-interactive test runner). All 29/29 tests in `Phase1And2Tests`, `AIThreadsTests`, `BackgroundLoadTests`, and `DashboardRenderTests` passed.
- Live AI provider call (Local CLI / OpenAI / Anthropic / Gemini) & live interactive GUI click-through in `BlitzClean.app`: open (not executed against live paid APIs; will launch `dist/BlitzClean.app` for user verification after review/merge).
