# Follow-up safety and Donate findings

## Request (verbatim)

2026-12-02:

### **Các điểm cần chú ý (theo mức độ)**

1. **[Medium — Vận hành] Bản app `dist/BlitzClean.app` chưa build lại sau `e965044`**
   - **Vị trí:** dist/BlitzClean.app/Contents/MacOS/BlitzClean (timestamp `15:55`, thuộc commit `512f273` trước khi Codex merge `e965044` lúc `18:46`, và app hiện không chạy).
   - **Giải pháp:** Chạy `BLITZCLEAN_BUILD_JOBS=2 ./scripts/build-app.sh` và mở lại `dist/BlitzClean.app` để dùng bản có đủ 6 bản sửa mới.
2. **[Low — Bug tiềm ẩn] `apiKeyEdited` bật thành `true` ngay cả khi SwiftUI ghi lại đúng giá trị cũ**
   - **Vị trí:** AIAdvisorConfig.swift:64 (binding từ AIAdvisorView\.swift:139).
   - **Vấn đề:** `var apiKey: String { didSet { apiKeyEdited = true } }` không so sánh `apiKey != oldValue`. Khi Keychain đang khóa (`apiKey == ""`), nếu `SecureField` kích hoạt ghi lại chuỗi rỗng `""` (không đổi giá trị), `apiKeyEdited` sẽ bật thành `true` và lần lưu tiếp theo có thể gọi `writeKey("", ...)` xóa khóa cũ.
   - **Giải pháp:** Đổi thành `didSet { if apiKey != oldValue { apiKeyEdited = true } }`.
3. **[Low — Nhất quán an toàn] Nhánh `.dependencies` chưa truyền `expected` vào `RemovalGate.remove`**
   - **Vị trí:** DeveloperArtifactCleanup.swift:84.
   - **Vấn đề:** Dòng 84 truyền `expected: nil` dù `identity` đã có ở dòng 18 (khác với nhánh `.worktree` vừa được Codex siết lại ở dòng 67/154), tạo khe TOCTOU nhỏ giữa dòng 47 và dòng 84.
   - **Giải pháp:** Truyền `expected: .init(device: identity.device, inode: identity.inode)` vào `RemovalGate.remove`.
4. **[Low — Đồng bộ phòng thủ 2 đầu] Client `BlitzClean` kiểm tra URL PayPal lỏng hơn server `dmobi`**
   - **Vị trí:** DonateService.swift:39-47 so với validate.ts:324-354.
   - **Vấn đề:** Mọi link `dmobi` chấp nhận đều chạy bình thường trên `BlitzClean`, nhưng phía client mới kiểm tra host `paypal.me`/`paypal.com` (chưa chặn `#`, query chứa URL, hay path không phải donate/payment như server vừa siết).
   - **Giải pháp:** Khi có dịp cập nhật client, áp dụng lại đúng rule path + chặn `#`/query-URL ở `DonateConfig.Paypal.validatedURL` để phòng thủ hai đầu.
5. **[Low — Chi tiết nhỏ khác]**
   - BlitzClean/.agent-review\.json:6: hardcode đường dẫn `/Users/dangnv/.local/share/jang-agent-workflow/quiet-run.mjs` trong file track bởi Git (dễ vướng nếu chạy trên máy khác).
   - dmobi/crosspromo/src/service.ts:1049: trong trường hợp cực hiếm bảng `donate_settings` bị xóa sạch row `id = 1`, câu `INSERT ... VALUES (1, ..., ?5 + 1, ...)` chấp nhận mọi `baseVersion >= 1` thay vì chỉ `base === 1`.

2026-12-02: "Sửa cả BlitzClean và dmobi"

Interpretation: Fix the listed findings in both repositories, add regressions, run full checks and required cross-provider review; integrate each reviewed task to main. Rebuild/open the local BlitzClean bundle after integration. No push, deployment or production database mutation is authorized.

## Scope and acceptance

BlitzClean only (dmobi work is tracked separately):
- Same-value SecureField writes must not mark an unread key as edited or delete it. Real edits, including deliberate clearing and reverting edits, remain dirty until saved.
- Dependencies must carry the original device/inode to the final RemovalGate, as worktrees do; replaced directories survive.
- Match the current dmobi PayPal donation/payment allowlist: canonical HTTPS bare authority, four exact hosts, supported paths and recipients; no fragment or URL-valued query. Decode form query '+' as space before redirect checks. Keep supported provider links usable.
- Remove developer-specific absolute runner path from tracked configuration; use a repo-local wrapper, HOME-based optional quiet runner and full-check fallback with preserved exit status.
- Prepare local app 1.8.1 build 38 from latest merged main, accurate notes for commits since 1.8.0, code-sign/verify and open it. Do not publish. No collected data or store listing change; no store deployment requested.

## Findings and implementation

All listed BlitzClean code findings hold on base e96504456883244f9af87f14d26ab4966a90f2a6. Source/callers were traced before edits. The bundled binary predates that commit; its stale state is resolved by packaging after integration, not a source fix. Added unchanged-key/explicit-clear tests, a real replacement-directory identity test, and server-derived supported/rejected PayPal URL cases including encoded redirect values. Removal request construction is shared by initial/worktree checks and final dependency removal.

## Evidence outside the snapshot

- dmobi/crosspromo/src/validate.ts and test/donate.test.ts live in another repo and are not in this snapshot: read locally; the relevant patterns/corpus are reproduced in DonateService.swift and PaypalValidationTests.swift. Four host names, name/amount paths, button/business recipients and legacy cmd are mirrored. Client additionally rejects a bare empty '#' fragment; server ignores it. This is deliberate stricter defense, not claimed exact textual parser parity.
- .agent-review.json may be filtered: checks use ["./scripts/review-check.sh"], replacing the hardcoded node executable arguments; context/exclusions unchanged. The wrapper uses optional $HOME/.local/share/jang-agent-workflow/quiet-run.mjs or runs the identical scripts/check.sh directly.
- dist/ and .build/ are ignored/generated. Packaging/signature/launch will be verified after the reviewed commit is merged; before then these are open, not PASS. No UI layout/copy change is introduced here.
- No live credential mutation, donor transfer, user-file cleanup or real-app restart is used for tests. Keychain statuses and configuration use isolated fixtures; directory tests only mutate disposable temporary folders. No production providers/database touched.
- PayPal links are tested as local URL data only; no payment/browser interaction is performed.

## Verification / self-review

Pending full checks and personal complete-diff review before CLI reviewers. Gemini Neon Medium first, Claude Opus medium only after Gemini clean. Quickstart read; SHA-256 2537ccd2c48ec946817eacaf956d6afd92544084637620debad2021d8b2f52fd. Operational run references stored in .build/followup-safety-checkpoint.json.

## Self-review and focused verification

Personally reviewed the whole task diff, SecureField binding/save/provider-switch/load callers, both worktree branches and dependency removal, FileIdentity/DirectoryIdentity conversion, all Donate URL consumers (live/cached config and button), raw URL authority and form query decoding, current server validation corpus, wrapper launch/exit propagation, version/plist and notes against the four commits since 1.8.0. Same-value didSet preserves an existing dirty flag; reload explicitly clears it; explicit clearing of a previously loaded key still writes deletion. Tests use isolated defaults. The removal request keeps the reviewed identity through the final gate. No product UI copy/layout is changed. No known in-scope must-fix remains.

Focused check PASS:27 tests/3 suites on initial implementation (`/private/tmp/blitz-followup-focused.log`); the subsequent runner gate compiles and verifies the final encoded/plus-query cases and isolated-defaults refinement. Wrapper verification used a temporary repo-shaped fixture with check.sh exiting17: both optional quiet-run and fallback returned17 (no false PASS); zsh syntax checked in full script. Final full-check result follows before reviewer freeze.

Full project checks PASS:583 tests/109 suites in112.226 seconds, build, strict lint, plist and shell syntax; /private/tmp/blitz-followup-full.log. The runner rechecks the exact frozen final source before review. git diff --check PASS.

## Gemini round 1 findings and resolution

Report `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/b6a1646cab9dd30e/1796219207506-85cc22/report.json` requested changes: medium premature dated changelog/release preparation, low percent-decoded control characters accepted by recipient regex.

The dated changelog part holds: changed it to `## Unreleased`, preserving the documented release.sh precondition. The request to revert the local version is rejected in part: the owner's standing build instructions say "Propose and bump the most appropriate version name (`version`) and build/version code (`versionCode` / `buildNumber`) for the changes before building, following the project's version, check, and merge flow." We announced 1.8.1 build38 before building. This is a local signed rebuild, not a published release. scripts/release.sh lines10-38 checks version format, main/worktree/origin identity, absence of a version tag, and Unreleased notes; it does NOT reject a version name matching the plist. Lines53-56 increment the current build and date the Unreleased section. Thus later release1.8.1 would use build39 after local38, correctly preserving monotonic builds; it does not fail or needlessly skip an unused build. No v1.8.1 local tag exists. No release command with network/push/notarization was executed.

The broader percent-decoded control gap holds: the reviewer's hosted_button_id/business trailing-LF examples were already rejected in the before-fix run, while NUL/CR in another query value with an otherwise valid recipient were accepted and failed the new regression (`/private/tmp/blitz-paypal-control-before.log`). After form-decoding, all query values now reject ASCII controls U+0000..001F and DEL, before recipient/redirect validation. This is deliberately stricter than the server for malformed query text; valid supported payment links remain covered. Only DonateService.swift, its URL regression cases, Unreleased heading and this evidence changed since the prior review. Self-review traced the raw authority, form plus decoding, per-value guard, first recipient value and all caller consumption again; no known in-scope must-fix remains. Full checks run before Gemini follow-up.

Release-workflow compatibility verified on disposable copies of current plist and changelog: extracted and executed the exact BUILD/plutil/sed preparation statements from scripts/release.sh with VERSION=1.8.1; exit0, result version1.8.1/build39 and dated notes. No release gates were bypassed in the real checkout, no real release invocation/network/signing/push occurred. This tests compatibility of local38 + Unreleased with the actual preparation logic.

Full checks after Gemini findings: PASS, including encoded-control regression and Unreleased notes; driver /private/tmp/blitz-followup-r2-check.log. git diff --check PASS. Personal follow-up review complete for the changed guard/tests and release-workflow compatibility; frozen for Gemini round2. Exact counts/run metadata kept in local checkpoint.

## Verified review completion (latest status)

Gemini clean at round2, full initial review plus follow-up of its findings; no missing context. Report `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/b6a1646cab9dd30e/1796219931986-f5444c/report.json`. Claude first full review hit quota, then resumed successfully on the first retry in the SAME session `9152ca0e-8473-4ea0-b08e-6746945e7457`, same Opus/medium/restricted snapshot tools. Its completed verdict is clean with zero must-fix/missing context. Result `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/b6a1646cab9dd30e/1796220309747-8c6e9b/claude-resume-1-stdout.json`; verified summary in adjacent `claude-resumed-verified.json`. Shared-runner parseVerdict and requiredCoverage/unreadChanged accepted the result: unread ranges0, source fingerprint unchanged, snapshot hash unchanged, permission denials0, stray tools0,18 snapshot calls/88956 bytes. The interrupted report still says quota because the shared runner does not import manually resumed answers; the recorded verified resume supersedes that interrupted state. No new provider/model/session or review round was substituted.

Claude's two low items: packaging/launch remains the authorized post-merge step; dependency replacement regression currently exercises the shared request builder and real RemovalGate, while the remove(.dependencies) caller is verified by source review rather than injected race orchestration. Strengthening that integration test is optional future coverage, not a remaining correctness finding. Do not claim a live end-to-end race injection.

This final text-only outcome recording is self-checked for accuracy; production code/tests remain exactly the reviewed state. Required full gate passed on that state. Integration/build/launch references are recorded operationally in `.build/followup-safety-checkpoint.json` after completing those steps; no push or public release.
