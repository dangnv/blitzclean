# Six code review fixes

- Repository: `/Users/dangnv/git/blitzclean`
- Branch: `codex/fix-six-review-findings`
- Base: `512f2735a5b965263c35944909d92cd2ae20ef02`
- Quickstart SHA-256: `2537ccd2c48ec946817eacaf956d6afd92544084637620debad2021d8b2f52fd`
- Implementer: Codex. Read-only reviewers: Gemini 4 Neon Medium first, then Claude Opus medium.

## Request (verbatim)

- 2026-12-02: "check kỹ dự án này: **(/Users/dangnv/git/blitzclean)**"
  Interpretation: Thorough review of the local project.

- 2026-12-02: "check code đi"
  Interpretation: Review source code; do not operate on the running user's apps as part of the audit.
- 2026-12-02: "Ok sửa hết 6 lỗi này đi, thêm regression test và chạy kiểm tra, review đầy đủ."
  Interpretation: Fix all six findings from this chat, add regression coverage, run project checks, self-review and complete the standing cross-provider review/integration workflow. No push or release is requested.

- 2026-12-02: "hoàn tất review chéo đi"
  Interpretation: Resume the same six-fix task and finish its required cross-provider reviews and integration gates.

- 2026-12-02: "chạy tiếp đi"
  Interpretation: Retry the same task after the reported authentication blocker, preserving reviewer order, model and round history.

## Acceptance criteria

1. Normal and forced Git worktree deletion honor RemovalGate and Keep always, including a kept descendant; validate the reviewed directory identity immediately before handing deletion to Git.
2. CommandRunner deadlines cover the entire command and stdin/stdout/stderr lifetime, including a root that exits before a pipe-holding child, and a child that ignores SIGTERM after its parent exits. Output remains bounded; large bidirectional input must not deadlock.
3. API keys update existing Keychain items without deleting first. Reads, updates, additions and explicit deletions report failures; failed/unread keys are not silently overwritten by automatic preference saves. Provider changes and diagnosis surface save failures.
4. Smart Restart checks the selected PID, bundle and non-nil launch date. Chrome signals through the native identity-checked executor; app replacement and unknown launch dates fail closed. Automation/custom profiles stay excluded.
5. Batch cleanup preserves each group's failure reason alongside successful removals and marks partial failures as warnings.
6. PersonalTrash and RemovalGate safety errors support English and natural concise Vietnamese, including protected paths; placeholder integrity and existing successful behavior remain intact.

## Findings verified against current code

All six hold on the base state. CommandRunner was reproduced with a real bounded child: `/bin/sh -c '/bin/sleep 3 & exit 0'`, timeout 0.2 seconds, elapsed 3.08 seconds, incorrect `exited(0)`. The other findings were traced through their callers before implementation. Regression coverage exercises disposable Git worktrees, real bounded child processes and injected Security API statuses; no user's apps, worktrees or credentials are targeted.

## Implementation

- Worktree removals perform the common gate before activity inspection and again immediately before Git, with the original device/inode.
- CommandRunner pumps nonblocking pipes under one monotonic deadline; a dedicated Foundation waiter observes root exit while the caller pumps I/O; a verified private process group is signaled even after the leader exits. SIGKILL escalation and the I/O bound are independent of leader liveness.
- Keychain uses update-or-add and checked explicit deletion. Config tracks key edits, propagates failures and avoids rewriting unchanged or unread secrets. A failed initial Keychain read is retried after unlocking without discarding unsaved endpoint/model edits.
- Both restart paths share selected-instance checks; Chrome additionally routes through ProcessSignal.
- Cleanup aggregates labeled failure notes and warning tone instead of dropping notes.
- Safety errors localize at presentation; English and Vietnamese error paths have regression coverage.

## Verification and self-review

Self-review completed across the whole task diff, all config/save callers, both restart paths, removal/force-removal callers, batch rendering and error consumers. Fixed an additional reproduced variant during self-review: a TERM-ignoring child with closed stdout/stderr remained alive because I/O finished before escalation. Its regression failed before the additional fix and passes afterwards. An additional full-check pass later hit a live `ps` timeout in SystemDataCleanupTests. Root exit observation was moved to an independent Foundation waiter rather than depending on isRunning while polling; added fast-exit MainActor and closed-pipe-root deadline tests. This avoids depending on caller run-loop delivery. The original live timeout is not proven to be caused solely by that mechanism; final live tests and full checks must pass. No source changes are permitted once external review starts.

- `./scripts/check.sh`: PASS after the waiter/retry changes, 577 tests in 108 suites (108.555 seconds of tests); build, strict Swift lint, property lists and all shell syntax checks pass. Full log driver: `/private/tmp/blitz-six-final-check-v4.log`. A final ordering-only adjustment captures the verified process group before the waiter can reap a fast-exiting leader; the following focused test run and reviewer gates compile/check that exact final source.
- Regression coverage: real disposable Git worktrees (normal/forced removal, protected root/descendant), orphaned stdout/stderr writers, TERM-ignoring children with both open and closed pipes, large bidirectional input, injected Keychain errors/update paths, provider-save failure propagation, changed/unknown app identities, mixed/all-failed batch cleanup, and EN/VI safety errors.
- Standalone CommandRunner orphan-pipe stress: 20 runs, timeout 0.05 seconds, zero failures, maximum 0.1228 seconds including launch/drain on the final source. `/private/tmp/blitz-six-stress-final.log` records the source-composed probe result.
- Offscreen AIAdvisor error renders: PASS in EN and VI at widths 760 and 1080; all four images personally inspected, full error/recovery text visible with no clipping. Command: `BLITZCLEAN_REVIEW_RENDER_DIR=/private/tmp/blitz-six-renders swift test --skip-build --no-parallel --filter rendersKeychainErrorInBothLanguagesWhenRequested`; driver `/private/tmp/blitz-six-render.log`.
- Runner pre-review gate initially stopped on `StorageGuidanceTests.selectedLocationScanFindsRebuildableDataWithoutScanningHome`: live process inspection exceeded its existing 3-second deadline and correctly returned blocked. No reviewer called/no round used. An isolated rerun on identical source passed in 0.684 seconds (`/private/tmp/blitz-six-gate-repro.log`); a second runner gate reproduced the same live dependency timeout. The selected-location fixture now injects an empty/failed process reader and explicitly tests both ready and blocked outcomes. Production uses the identical default live reader and existing 3-second limit; no retry/timeout/protection rule was relaxed. Full project and runner gates are rerun before review.
- Later filtered runner gate failed multiple live-process tests under measured host load averages 100.94/115.33/102.03 (938 processes); disposable sleep identities expired and activity probes returned blocked. No reviewer was called or round used. Do not treat these failures as PASS or claim they were all caused by Foundation. The runner gate is strengthened to the full documented project check, matching the independently successful full-suite workflow.
- Final focused check: `swift test --no-parallel -j 2 --filter 'CommandRunnerTests|ReviewRegressionTests|SystemDataCleanupTests|StorageGuidanceTests'` PASS, 32 tests /5 suites on exact final source; `/private/tmp/blitz-six-last-focused.log`.
- `git diff --check`: PASS. New EN/VI copy checked for accurate meaning, concise wording, existing terminology and placeholder parity.

Exact frozen-state fingerprints and reviewer round references are recorded in `.build/six-review-fixes-checkpoint.json`. This ignored checkpoint is operational evidence, not source code.

## Evidence outside the snapshot

- `.agent-review.json`: review checks now run the documented `./scripts/check.sh` gate through the shared `quiet-run.mjs` wrapper (same executable/checks and exit status, full local logs, a separate command session matching the independently verified launch) (build, all tests including the new regressions, strict lint, plist and shell syntax) instead of the older targeted test filter. No checks are removed; full coverage replaces the subset. If omitted by the configuration filter, this is the entire configuration change.
- `.build/` binaries, test fixtures and optional render outputs are generated and ignored. They are validated by the recorded build/test/render checks; no generated artifact is committed.
- `/private/tmp/blitz-six-*.log` and quiet-run log directories are local full verification logs; only summaries and paths are recorded here/checkpoint.
- macOS Keychain failure paths use injected Security API statuses, not the user's real API keys. Live credential mutation is intentionally not part of verification.
- App quit/restart signal safety is tested with synthetic app identities and disposable processes. Real Chrome, user apps, cloud AI providers and production cleanup are not exercised.
- Direct installed-app UI inspection is open: Computer Use denied access to BlitzClean in the preceding audit. The owner subsequently requested code inspection. Source behavior and all four offscreen renders were verified as recorded above; this does not claim live visual acceptance.

## Review state

Review outcomes, gate failures, exact frozen-state fingerprints and report references are recorded in the ignored local checkpoint. Gemini must be verified clean before Claude starts; no source changes are allowed during a run. Review evidence is kept local so the reviewed source does not change merely to record the result.

## Completion checkpoint (2026-12-02)

Implementation and regression coverage for all six findings are present on `codex/fix-six-review-findings`, uncommitted. Independent full checks passed (577 tests /108 suites); exact final focused checks passed (32 tests /5 suites). Offscreen error renders passed in EN/VI at compact and standard widths. These are separate from the required reviewer gate.

The shared runner's full gate timed out at 900 seconds with 33 recorded assertions in live process-dependent tests; source fingerprint `d07c2c4f9573ed28e651f0f85ccb7e98bd493a9741cc8e169cbafda81870a8da`. Report: `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/aeff1e5f787fb1da/1796205375789-32cd63/report.json`. Earlier filtered gate attempts also failed live inspection under host load around 93–115. No provider review has started and no reviewer round has been used. Gemini/Claude are both outstanding; do not commit or merge until the gate and both reviews are clean. Do not claim host load is the sole proven cause; recorded run-loop/fixture improvements did not make the runner gate pass.

Next: after the environment is responsive, verify this branch/diff and saved report/checkpoint identity, diagnose/recheck the runner gate, then run the same task through Gemini followed by Claude. Preserve all existing evidence and reviewer task identity. No push or release is authorized. No user's real apps or data were stopped or deleted for verification.

## Resumed cross-provider review (2026-12-02)

The same branch, base and uncommitted task diff were verified on resume. Full self-review repeated across the current complete diff, tests and affected callers; no additional known must-fix found. The gate now invokes the exact full project check through the shared quiet-run wrapper as required for finite check commands. This does not skip or relax tests or change production safety deadlines. Its isolated command session and log files match the independently passing check launch; whether process/session differences caused earlier failures remains unproven. Current check and reviewer results are recorded in the operational checkpoint before integration.

Resume verification: full project check PASS on the exact current production/test source: 577 tests /108 suites in 109.311 seconds, build, strict lint, plist and shell syntax checks all PASS. Driver `/private/tmp/blitz-six-resume-check.log`; full logs `/private/var/folders/bp/z74tkpj56c9gdmhgf_336gdc0000gn/T/jang-command-3DP6DP/`. `git diff --check` PASS. The checkout is frozen for Gemini then Claude.

### Resume result / authentication blocker

The runner's full gate PASS: 577 tests /108 suites in 106.065 seconds, plus build, strict lint, plist and shell checks. Gemini attempt 1/5 then ended `auth`: `Error: authentication required. Run 'agy' to log in, then retry.` No source reads, zero provider tokens and no provider session ID were returned. Same-session resume is therefore unavailable; do not restart or substitute another model automatically. Claude remains unstarted until Gemini is clean. The owner needs to authenticate `agy` before review can continue.

Report: `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/aeff1e5f787fb1da/1796208444355-a56228/report.json`. Reviewed-attempt source fingerprint: `d3eba46231595d207cd0453ab77eedbb0651240c10ca34f678b14c78a3fe691c`. Prompt 100259 bytes; MCP calls 0; no completed verdict. This result is not PASS. This checkpoint addition occurs after the failed attempt; no reviewer verdict is being reused. Production/test source remains unchanged.

Commit: none. Main remains `512f2735a5b965263c35944909d92cd2ae20ef02`. Push: none. Open: authenticate Gemini CLI, complete Gemini then Claude, then commit/merge under the existing gates. Live installed-app visual acceptance remains open as recorded above.

Resume authorized by owner after the authentication stop. Branch and source unchanged; no reusable completed Gemini verdict exists. The same task is retried with its recorded round history and full gates.

## External review findings verified (Claude round 1)

Gemini completed a verified clean full review with no findings/missing context on source fingerprint `ce424799b792df6646c33b397b60551f85293e513f2964d6a0587ff354f2c04a`. Report: `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/aeff1e5f787fb1da/1796210557890-f0c74f/report.json`. 57 snapshot calls /241795 bytes, prompt 103555 bytes (usage in checkpoint). Do not rerun the clean reviewer for the following test-only evidence addition.

Claude round 1 completed with one medium suspected busy-spin issue and two low risks. Report: `/Users/dangnv/.local/state/jang-agent-workflow/20bdf36e3608c51f/aeff1e5f787fb1da/1796211030224-1a3f4a/report.json`. The medium claim was explicitly unmeasured by the reviewer. It does not reproduce on the actual macOS/Foundation implementation: three independent current-source probes each ran `/bin/sleep 2` through CommandRunner and used 0.021989, 0.020133, 0.020522 CPU seconds respectively (getrusage RUSAGE_SELF user+system delta). All exited successfully. Driver `/private/tmp/blitz-six-cpu-probe.log`, source `/private/tmp/blitz-six-cpu-probe.swift`. These values include the caller polling and waiter thread, and do not support the claim of burning one core while waiting. Do not replace the waiter solely on that assumption.

Added `CommandRunnerTests.waitingForACommandDoesNotBusySpin`: real two-second sleep, successful exit, runner-process CPU delta below 0.5 seconds (25% of elapsed; measured current implementation around 1%). The focused test passed on unchanged production source in 2.033 seconds: `/private/tmp/blitz-six-cpu-before.log`. This is a regression guard and concrete evidence for rejecting the suspected medium finding; Claude must assess it in its follow-up. Self-review: test measures self CPU rather than children or wall time, does not invoke user apps, and suite gate is serial. Full checks rerun before follow-up.

Low findings remain explicitly open: (1) Foundation may reap a very fast leader before getpgid, leaving no verified private group; in that fallback only a still-live root/tree can be signaled, while pipe I/O remains bounded at deadline+2 seconds. Existing orphan-pipe/open-and-closed TERM-ignoring tests exercise the supported verified-group behavior; the 20-run current-source stress previously passed. A theoretical PGID-reuse risk under extreme churn remains. A deterministic posix_spawn/group ownership redesign would be broader than the six fixes and should be separately assessed; no unverified numeric group is newly assumed here. (2) Legacy Keychain migration across build/signature is not live-verified. Security API failures are injected; a disposable legacy-item upgrade check is recommended before release, without touching the owner's credentials. These are low risks, not asserted passing live evidence, and will be reported to the owner.

Only the CPU regression and this evidence were added after the clean Gemini state; production behavior is unchanged. Claude follow-up should verify its open findings, the exact prior state and test/evidence diff, with relevant callers retained.

Follow-up verification: `./scripts/check.sh` PASS, 578 tests /108 suites in 113.150 seconds, build, strict lint, plist and shell checks PASS. Driver `/private/tmp/blitz-six-cpu-full-check.log`, full logs `/private/var/folders/bp/z74tkpj56c9gdmhgf_336gdc0000gn/T/jang-command-cQFTzS/`. `git diff --check` PASS. No known in-scope must-fix reproduced; suspected busy-spin is rejected with measurements above. Checkout frozen for Claude follow-up.
