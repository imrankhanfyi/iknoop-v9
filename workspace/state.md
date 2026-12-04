# NOOP — working state (v9 era)

_Last updated: 2026-08-14. This is the ongoing log for the active repo. Historical trail
(v1.61–v1.68) is in `~/Projects/NOOP-archive/repo-v1.61/workspace/state.md`._

> **On hold 2026-11-12 — phone-based upload + Hermes reading NOOP data.** The plan and open
> questions are in `~/Projects/hermes/NEXT_STEPS.md` → "NOOP × Hermes". The phone-upload half
> belongs in this repo; the Hermes half starts in the Hermes repo.

## NEXT PICKUP — verified BLE recovery + upstream maintenance (2026-08-14)

The pending bounded motion catch-up has now been verified on the real WHOOP 4.0.  On 2026-08-13 the
strap completed normal historical offload and returned to live data: motion/gravity reached 15:12:03,
then HR resumed at 15:12:43.  This ordinary 40-second frontier gap requires no bounded recovery, but
confirms the complete offload-to-live transition.  The persistent local `strapLog.tail` is the source
of this evidence; it is a rolling 2,000-event log in the app container, not a cloud service.

Completed and merged on `fork/no-network`:

1. `17f67c79 fix(ble): retain pending sentinel motion catch-up` — preserves a pending bounded motion
   request when a history response ends at the empty sentinel.  It was release-built, installed, and
   observed during the real 2026-08-13 strap session.
2. `53d293d7 fix(hrv): preserve same-second R-R emission order` — records the strap emission ordinal
   in additive Swift/Room migrations and uses it wherever same-second R-R samples are consumed.
   This prevents RMSSD/HRV from being biased by magnitude sorting.  Swift protocol/store/analytics
   suites and the macOS Release app build passed; Android JVM tests remain unrun because this Mac has
   no Java runtime.  Existing historical R-R rows remain readable with their legacy ordering; newly
   ingested equal-timestamp rows retain their real arrival order.  The Release app from this commit was
   installed at `/Applications/NOOP.app` on 2026-08-14; its sandbox entitlements include Bluetooth but
   no network-client entitlement.

Priority order for the next implementation session:

1. **Reconcile newer BLE empty-offload safeguards — high value, but never cherry-pick blind.** Review
   upstream `30921136`, `74454a40`, `d7e8a3b0`, and nearby post-offload work against our local commits
   `230ec370` → `384e04a1`. Preserve the local sentinel behaviour proven on 2026-08-11: even while
   `cursors.strap_trim == UInt32.max`, the bounded no-cursor retry persisted and scored the 2026-08-10
   night (22:18–06:28). Port compatible guards and tests only, then validate on the real WHOOP 4.0.
2. **Measured sleep-stage transition rule — useful separate follow-up.** Upstream `98d1d1ff` strongly
   discourages wake→deep/REM transitions. It has restrained validation and deliberately excludes a
   larger unvalidated retune. It can change stages/totals, so compare several historical nights before
   installing and keep it separate from sync work.
3. **Effort accuracy — separate follow-up if training scores matter.** Upstream `85cc0b4f` weights each
   HR reading by its actual time gap (with a 2-min ceiling); the associated upstream follow-up scores
   saved workouts using measured resting HR rather than a hard-coded 60. This corrects uneven streams
   and may revise Effort/calories, but is lower priority than HRV and BLE reliability.
4. **Latest-HR SQLite query shape — safe maintenance item, no longer urgent.** Upstream `495f25d3`
   rewrites a `MAX` over a `UNION` so SQLite can seek each stream. It was 4.3–5.8 s on their 746 MB
   store. Our live store was compacted losslessly on 2026-08-10 from 729 MB to ~355 MB; the equivalent
   query measured below 0.01 s on 2026-08-11. Take it in a later storage-maintenance batch, not as a
   response to a current load problem.
5. **Optional privacy UX:** upstream v9.3.0 warns that `.noopbak` archives are readable/unencrypted and
   retains scheduled debug exports. Worth adopting if those features are used; it does not replace the
   existing rule that biometric/personal data never goes to git.

Not priorities for this Mac/WHOOP-4.0 user: Android-only/iOS-widget work, Oura work, WHOOP 5/MG
protocol probes, or AI Coach (the latter conflicts with this fork's permanent zero-network guarantee).
The tracker-recovery plist under `workspace/recovery/` remains deliberately untracked because it
contains personal health/medication tracker data.

## NEXT PICKUP — SideStore move, PAUSED mid-install (2026-12-04) — deadline ~Dec 7

**Why urgent:** NOOP on the phone runs on AltStore's 7-day signature from about Nov 30. When it lapses,
the app won't launch and strap collection stops. **Never delete NOOP to "fix" an install**: that erases its
data. The last phone backup is `iCloud Drive/NOOP/noop-backup-20261203-200407.noopbak`; it was verified intact,
with HR from 11-30 11:19 to 12-03 12:04 and 3 nights.

Done:
- iloader 2.4.3 is installed in /Applications (notarized, Coxson Engineering 42Q7QX86GV). LocalDevVPN is on the phone.
- SideStore was installed via iloader, and the first install died with "no longer available". Likely cause:
  **AltServer is still running and in login items**, competing for the free Apple ID's certificate (unconfirmed).
- SideStore sign-in failed with ADI -45063. Fixed with the docs' recipe: On-Device Anisette OFF, server
  "SideStore (new)", auto-rotation OFF, Remote Server Sync → overrides, Reset adi.pb.
- The SideStore refresh shows "Repository could not save notification. Source is not authorized", but the badge reads 7 DAYS.
- The IPA is in iCloud Drive/NOOP; SideStore's picker only sees On My iPhone, so copy it there via Files.
- **Installing NOOP via SideStore "+" hangs** (bar fills in about 1 s, then stalls), twice. The 2nd time,
  "Remove App Extensions" was chosen. **Still, View App IDs (10:12) shows `com.noopapp.noop.QVN65PMTJH` and
  `….widgets` registered with 7 DAYS.** So Apple registration succeeded and the hang is at install-to-phone.
  AltStore uses the same team (`com.QVN65PMTJH.com.rileytestut.AltStore`), so the AltStore-installed NOOP very likely
  has the same bundle ID, and an in-place update would keep its data (likely, not proven).

Next, in order:
1. Does NOOP still open? This was asked and never answered. If it's blocked, collection has already stopped.
2. Refresh the pairing file: iloader → Manage Pairing File → Place next to SideStore. Restart the phone,
   reconnect LocalDevVPN, and retry "+".
3. Fallback: iloader → **Import IPA** (`~/Downloads/noop-v12-ipa/NOOP-ios-unsigned-v12.0.0.ipa`) over USB.
   Unknown whether SideStore will then auto-refresh it.
4. Last resort before ~Dec 7: restart AltServer and refresh NOOP via AltStore (+7 days). This may revoke SideStore's cert again.
- Watch for: a second NOOP icon means a different bundle ID; delete neither. Decline any "revoke certificates" prompt.
- After the move: delete AltStore, remove AltServer from login items (ask first), then run the 7-day renewal test.

## NEXT PICKUP — iOS build branch `ios/v12-direct` (2026-12-03)

Phone test PASSED (see the next section). The permanent phone build is local branch **`ios/v12-direct`**,
cut from tag v12.0.0. **It is not pushed, so there is no off-machine copy.** It has 4 commits:
`1bd498ca` drop NOOPWatch embed · `473df65f` zone-3 workout gate (re-port cf15df50) · `5ddd0bf9` update check
off by default · `0555d487` RR-density resting-HR gate (re-port 37fa3640; 6 real nights match the fork,
07-22 42→57). StrandAnalytics `swift test` gives 2142 tests with 0 failures; the NOOPiOS Release build succeeds.
- Decided: keep the AI/Oura/UpdateChecker code. Only the update check runs unasked, and it now defaults to off. Audit with App Privacy Report.
- `rhrBinGateDiagnostic` still models #1943 alone. It does not know about the RR gate (log-only).
- **No current IPA.** Package one from the branch AFTER the SideStore move. Before installing, compare
  the phone app's bundle ID with `com.noopapp.noop`. The official v12 IPA isn't on disk any more.
- Open: nights stock v12 already stored may keep a bad resting HR (AnalyticsEngine only fills a nil).
  Check whether v12 re-analyzes stored sessions on launch or upgrade.
- Probe harness: `workspace/probes/rhr-v12/` (untracked, reads the container DB read-only).

## NEXT PICKUP — strap→iPhone direct test (started 2026-11-30)

Plan and pass/fail rules: Claude project memory `noop-direct-phone-plan.md`. State as of 2026-11-30 ~13:30:
- The Mac DB was fully caught up at 13:19:35 (gravity frontier = wall time). The strap was then paired to
  upstream **v12.0.0 NOOPiOS**, sideloaded via AltStore. History import was skipped.
- Mac NOOP has been quit and **removed from login items** (re-add: System Settings → General → Login Items).
- **Phone-publish LaunchAgent paused**: `launchctl disable` + `bootout`. Plist untouched. Undo with
  `launchctl enable gui/$(id -u)/com.noopapp.noop-phone-publish && launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.noopapp.noop-phone-publish.plist`.
- Mac stall evidence (bond loop before relaunch): `workspace/recovery/strap-log-2026-11-29-bond-loop.txt`.
- **2026-12-03 result (Imran's report, informal — no nightly checks):** wake time updates "definitely more
  promptly" than the Mac did; the app feels faster and more responsive; battery: one unplugged night went **70% → ~50%
  (~20%)**, over the ≤~10% rule fixed in advance. NOOP's own share, from iOS Battery screenshots
  taken 12-03 10:28: about 5% (Mon), 9% (Tue 12/1), 10% (Wed) for the whole day, and 4% for Thu up to 10:28. That's
  at most ~10% per 24 h, so NOOP is a minority of the ~20% drop → **gate PASSED** (rule: small share = other cause).
  The percentage could be share of usage or share of capacity; either reading passes. AltStore's 7-day signature from the ~Nov 30 install
  runs out around **Dec 7**: export the phone's `.noopbak` before switching to SideStore or re-signing.

## `workspace/noop-phone/` v2 (in progress 2026-11-18; superseded if the phone test passes)

Spec: `docs/superpowers/specs/2026-11-18-noop-phone-v2-design.md`. Handoff: `workspace/noop-phone/README.md`.
Decision: the phone viewer replaces the desktop app for Imran's daily use (sleep, workouts, HRV/RHR trends,
lifestyle check-ins + effects); the Mac is an unattended collector. NOOP.app was added to login items
2026-11-18 (it had been off 11-11 → 11-18 because it never restarted after reboots).

- **Done:** Phase 0 (15-min frontier-triggered publish, gravity-keyed guard, safe failure reasons), Phase 1
  (4-tab viewer; v2 files + payload deployed to `/srv/noop-health` 2026-11-18, v1 backed up under
  `/root/noop-backups/viewer-v1-*`; that backup was deleted 2026-11-19, superseded by `viewer-v2-*`), Phase 2 server half (`receiver/`, live at `:8444/inbox`).
- **LaunchAgent re-enabled 2026-11-18 17:57** (was paused during Phase 2); wrapper now passes
  `--max-age-hours 240`. First real v2 publish: `bytes=69731 frontier=1794446844`.
- **Phases 2 and 3 deployed 2026-11-18** (checklist + workout edits via the inbox; Effects via vendored
  `EffectRanker` + answered-days adapter).
- **2026-11-19:** real-iPhone round trip verified (17 checklist answers → `inbox committed=17`). Envelope
  v2 + "remember on this phone" deployed (viewer `app.js?v=5`, live viewer backed up as
  `/root/noop-backups/viewer-v2-*`); browser test passed in headless Chrome, Safari/iPhone reopen unconfirmed.
  NOOP stalled in "Pairing…" for ~80 min after a 09:01 reconnect (bond ack never came; quit and reopen
  fixed it). **Fixed and installed 11:40 the same day:**
  - **WHOOP 4 bond watchdog** (`BLEManager.armBondWatchdog`): bounces a still-unbonded link after 30s,
    backing off to 5 min, and never while reconnect is paused. Android already had `BOND_WATCHDOG_MS`.
  - **Sync card** (`SyncStatusPill` in HealthView): "Pairing…" now outranks the last-sync stamp. A stamp
    older than 3h shows "Last full sync", because `lastSyncedAt` is stamped only on HISTORY_COMPLETE.
    Android is not mirrored: Imran has no Android device, so this fork skips Android parity.
  - **Viewer self-update** (`app.js?v=6`): re-fetches index.html bypassing the cache and reloads once on
    a version change. A Home Screen icon resumed after more than 10 min reloads.
  - Rollback app: `~/Projects/NOOP-archive/installed-app-backup-2026-11-19` (the pre-fix build). It is
    now the ONLY one: the 2026-11-04 backup was deleted with Imran's approval.
  - **Unverified on hardware:** the watchdog's bounce path, since a lost ack can't be reproduced on demand.
  - **Caution:** `xcodebuild test` launches a NOOP test host in the PRODUCTION container. It caused no
    disruption on 2026-11-19, but prefer `-only-testing` runs that last seconds. Lifestyle items (17) live in `~/Library/Application Support/noop-phone/items.json` —
  never in git (medication names).
- **2026-11-20: "slow sync" was really sleep plus a post-wake stall; wake check and persistent log installed.**
  - **Lid closed = no offload.** `pmset -g log` shows `Clamshell Sleep` at 14:10:02 on 11-19, and the gravity
    frontier stopped at that moment. Overnight Bluetooth DarkWakes (~80/h) kept live HR landing, so it
    *looked* on. While awake the offload ran at 14–19×, so throughput is not the problem.
  - **The bug:** after the 09:39 wake on 11-20, the link stayed up and unchanged but no history came for
    ~55 min. The Sync button was greyed out, and a relaunch fixed it. The 11-19 09:01 stall has the
    same signature. The cause was never captured, because the strap log was in-memory only.
  - **Fix 1 — `StrapLogFile`:** every `BLEManager.log` line is also written to the container's
    `Application Support/OpenWhoop/strap-log.txt` (rotates to `.1` at 1 MB). Read this file instead of
    asking Imran for screenshots.
  - **Fix 2 — wake check** (`BLEManager.handleSystemWake`, macOS `didWakeNotification` + 8s). It ends a
    sync with no frame for >60s wall time, bounces a connected-but-unbonded link (clearing the bond-loop
    pause), and kicks `requestSync(.manual)`. It always logs `Wake check: …` with the link state.
  - Installed 10:58. Rollback copy: `~/Projects/NOOP-archive/installed-app-backup-2026-11-20` (the 11-19
    bond-watchdog build). It replaced the 11-19 copy.
  - **Unverified on hardware:** the wake check. **Next pickup:** after the next lid-close and wake, grep
    `strap-log.txt` for `Wake check:`. If a stall recurs, the line shows which flag was stuck. If it shows
    `bondLoopPaused=true` on a fresh link, do the deferred fix 3: don't carry an overnight bond-loop pause
    into a new connection.
  - **Caution:** `xcodebuild test` (`CODE_SIGNING_ALLOWED=NO`) runs an *unsandboxed* test host. It attached
    to the live strap link 3× and wrote to the non-container `~/Library/Application Support/OpenWhoop/`.
    The offload survived.
  - The Live Body Console's "LAST SYNC 1 wk. ago" is `lastSyncedAt` (last HISTORY_COMPLETE, 11-10 20:09).
    It was not relabelled like the Health pill (small optional fix).
- **Open — offload slowing:** on 2026-11-18 the gravity frontier advanced ~10× real time at 17:00, ~4–6× at
  17:20, ~2.7× by 17:57 (7-day backlog). **Mostly answered 2026-11-20:** measured rates are 14–19× when
  awake and connected; the long delays were stalls and lid-closed sleep (above). The 11-18 2.7× figure
  may itself have been a stall. Instrument chunk→ack timing in `Strand/Collect/Backfiller.swift` only if
  a normal awake catch-up measures well under ~10×. The store has no `dailyMetric` rows between 2026-08-26 and 2026-11-04.

Nothing here is a NOOP.app change, so no Android twin and no migration is involved.

## Where things stand (2026-07-18)

- **Active repo:** `~/Projects/NOOP` (this repo), branch **`fork/no-network`**, based on
  `ryanbr/noop`. **Rebased onto `origin/main` on 2026-07-18** — pulled 19 upstream commits past
  the v9.0.1 tag; our local patches replayed cleanly on top (0 conflicts).
- **Two permanent local patches** (ride the rebase stack forever — see `CLAUDE.md` banner):
  1. Strip `com.apple.security.network.client` → OS sandbox hard-blocks all egress.
  2. Production identity `com.noopapp.noop` / `NOOP` (upstream ships this fork as `.staging`).
- **Installed build (current):** the 2026-11-20 wake-check + strap-log build (binary mtime Nov 20 10:58;
  see the 2026-11-20 entry above). The text below describes the 2026-11-04 install and is kept for its
  version-string notes.
- **Installed build (2026-11-04):** `/Applications/NOOP.app` = Release build of `edbf4660` (code through
  `6853aa17`, incl. migration `v31-sleep-detected-end`) ditto'd 2026-11-04 (binary mtime
  Nov 4 11:50). About shows "9.0.1 (198)" for EVERY macOS build — `project.yml` hardcodes the Strand
  target's `CFBundleVersion: "198"` — so identify a build by binary mtime or a `grep -c` for a
  known string, never by the About box. (Never re-signed — that strips the sandbox.) Reads the live container
  `~/Library/Containers/com.noopapp.noop/.../OpenWhoop/whoop.sqlite` (~479k HR rows, growing).
- **Tests (2026-07-18):** all packages green — WhoopProtocol 286/286, WhoopStore 266/266,
  StrandAnalytics 1096/1096, StrandImport 207/207 (1 env-gated skip).

## Folder layout (rationalized 2026-07-18)

- `~/Projects/NOOP` — active (this repo).
- `~/Projects/NOOP-archive/repo-v1.61` — frozen v1.61 archive + full v1.62–1.68 investigation trail.
- `~/Projects/NOOP-archive/migration-backup-2026-07-17` — pre-migration container DB + v1.68 app.
- ~~`~/Projects/NOOP-archive/pre-rebase-app-2026-07-18`~~ — deleted 2026-10-28 (disk cleanup), along with
  the 07-22/07-27/07-28 app-bundle copies; the git tag still marks the pre-rebase source state. Git safety tag for that state: `backup/pre-rebase-2026-07-18` (also on `personal`).
- `~/Projects/NOOP-archive/installed-app-backup-2026-11-20` (94M) — the ONE rollback copy: the 2026-11-19
  bond-watchdog build, installed until the 2026-11-20 wake-check install. It replaced the 2026-11-19 copy,
  which was deleted. Replace it, don't add beside it.

Claude Code memory lives under `~/.claude/projects/-Users-imrankhan-Projects-NOOP/` — now correctly
keyed to THIS repo (the active folder is named `NOOP` again after the cleanup). Launch Claude from here.

## Open items (watch / low-priority — none blocking)

1. **Reconnect churn.** Under v9, seen as an *intermittent* ~45–60s re-attach/re-bond loop that is
   **relaunch-recoverable** — NOT the constant 1–4 min drop of the archive era. Benign when last
   observed; watch over a longer window before treating as a defect. v9 already has real machinery:
   `MarginalRadioDetector` (#80), `PostBondTimeoutLoopDetector` (#617), bond-refusal epitaph (#747).
   The 2026-07-18 rebase added **experimental** faster-offload / 2M-PHY toggles (#533/#536–538) that
   *might* help — untested. See memory `noop-strap-reconnect`.
2. **`pairedDevice.model` is bare `"WHOOP"`** → `DeviceFamily.forRegistryModel` defaults it to
   `.whoop5`. LATENT ONLY: skin-temp would decode on the 5/MG scale, but `skinTempDevC` is null across
   all days, so no visible harm. Does NOT affect the live connection (that uses
   `selectedWhoopModel="WHOOP 4.0"` from UserDefaults). A one-line registry correction someday.
3. **MarkdownUI image-provider gap** (`CoachView.swift:456`): an LLM reply containing image markdown
   fires an ungated outbound GET. On macOS this is currently blocked ONLY by the stripped network
   entitlement (patch 1). If ever restoring the entitlement to enable AI Coach, first set a no-op /
   allowlist `imageProvider`. Worth reporting upstream regardless.
4. **INVESTIGATE: store growth — 411 MB, ~half of it index overhead.** Raised 2026-07-28. The
   container DB is 413,741,056 bytes for **one year** of data (`hrSample` spans 2025-07-30 →
   2026-07-29, 1,321,682 rows), i.e. ~400 MB/yr monotonic. Per-table (`dbstat`, MB):

   ```
   gravitySample|56   sqlite_autoindex_rrInterval_1|32   spo2Sample|32
   sqlite_autoindex_hrSample_1|30          hrSample|30   sqlite_autoindex_spo2Sample_1|29
   sqlite_autoindex_skinTempSample_1|29    sqlite_autoindex_respSample_1|29
   sqlite_autoindex_gravitySample_1|29     rrInterval|29 skinTempSample|28   respSample|28
   ```

   Two observations worth chasing, neither yet a diagnosed defect:
   - **The autoindexes are as large as the tables they index.** Every per-second table is
     `PRIMARY KEY (deviceId, ts)` with `deviceId` a TEXT column, so a short string is duplicated
     ~7M times across the store. Interning `deviceId` to an INTEGER id (or reordering to an
     `INTEGER PRIMARY KEY` rowid + covering index) could plausibly reclaim a large fraction.
   - **The decoded streams are never pruned, by design.** `Database.swift:542-545` says so
     explicitly, and `PrunePolicy`'s ~50 MB cap governs **only** `rawBatch`. There is no retention
     policy for `hrSample`/`rrInterval`/`spo2Sample`/`skinTempSample`/`respSample`/`gravitySample`.
     A downsample-after-N-months policy (keep per-second for the recent window, roll older data to
     per-minute aggregates) is the obvious candidate — but note `Repository.reconcileWorkoutHrWithTrace`
     recomputes historical workout avg/max HR from `hrSample` on every read, so pruning raw samples
     silently changes displayed history. Resolve that coupling first.

   Any change here needs a versioned migration + test (never mutate an existing migration) and an
   Android twin per the parity contract. Measure with `VACUUM INTO` on a copy before/after — do not
   experiment on the live container store.
5. **The sleep-stage palette fails a colour-vision-deficiency separation check.** Raised 2026-07-29
   while building `workspace/noop-phone/`. The three hypnogram tokens
   (`Packages/StrandDesign/Sources/StrandDesign/Palette.swift:206-208`) are all violet-magenta:

   ```
   206: sleepLight  light "#7B78E0"  dark "#A7A4F4"
   207: sleepDeep   light "#C13EC1"  dark "#FD96FD"
   208: sleepREM    light "#8E3BD6"  dark "#AE5BEF"
   ```

   The `dataviz` skill's `validate_palette.js` **FAILS** the deep/REM and light/REM pairs on both CVD
   separation and the normal-vision floor — worst normal-vision ΔE ≈ **10.7–13.5 against a floor of
   15**, i.e. they are hard to tell apart even with unimpaired colour vision, and near-identical under
   deuteranopia/protanopia. This affects `SleepView`'s stage chart and legend in the shipped app, not
   just the side project. Scope note: only the **default** palette was measured; the `isClassic`
   variants (`cSleepLight`/`cSleepDeep`/`cSleepREM`) were not evaluated. The phone viewer kept these
   colours deliberately (its job is to match the app) and mitigated with an always-visible text legend,
   a stage-totals table, and a `forced-colors`/`prefers-contrast` texture overlay — the same three
   mitigations would work in SwiftUI. **Upstream-reportable and not fork-specific;** a token change is
   also a design-system change, so it is `ryanbr/noop`'s call, not ours.

## Recently done

- 2026-11-04: **reinstalled from HEAD; explained a missing night.** The installed app was the
  Aug 18 14:59 build, an hour older than `6853aa17` (no `v31-sleep-detected-end` in the binary), yet
  the live DB already had v31 applied by some since-deleted test build. Result: the 8 sleepSession rows
  from 08-19..08-26 (written by the old app) have `detectedEndTs` NULL, and v31 won't re-run to backfill
  them — edit behaviour on those nights is untested. Rebuilt Release, verified (sandbox + bluetooth, no
  network.client, v31 string present), ditto'd, relaunched; live HR resumed within 20s.
  Missing night of 11-03→04 is **unrecoverable, not an app bug**: the strap's battery died while
  unused (`RTC_LOST` + `BOOT` events 2026-09-03), and a 4.0 stores no biometrics with an invalid clock
  (Claude memory `noop-rtc-recording-fix`). v9's ClockPolicy re-latched it on connect (`SET_RTC(16)` 11:07:23);
  gravity rows start 11:07:24. Last sleepSession is still 2026-08-26 — confirm tonight records one.

- 2026-08-09: **overnight validation found and corrected a motion-catch-up scheduling race**
  (`188d33e8`, reviewed). The installed build established a genuine WHOOP 4.0 bond, then persisted
  large historical batches, but every offload timed out and gravity remained at 2026-08-07 while live
  HR reached 2026-08-08. This was not a partial-pair case. The backfiller's session counters reflect
  rows SQLite actually inserted, ruling out a decoded-to-dropped persistence mismatch. The new
  catch-up check was losing to the older auto-continuation: it woke after that continuation had
  started, returned because `backfilling` was true, and an empty continuation tail could erase the
  original trim-progress evidence. `motionCatchUpPending` now retains that evidence across the legacy
  chain, logs the deferral, and evaluates the request after its tail exits; it still clears on catch-up,
  unsafe state, cap, or disconnect. The new `HistoryCatchUpPolicyTests` regression was observed red
  (missing `nextPendingIntent`) and then green in the user-run macOS test target. The merged production
  branch then passed the full `Strand` suite (**942 tests, 0 failures, 1 environment-gated skip**), and
  a successful Release build was installed to `/Applications/NOOP.app` via `ditto` without re-signing.
  Post-install verification confirmed `com.noopapp.noop`, app sandbox + Bluetooth entitlements, and no
  network-client entitlement; `422dccad` and this record are pushed to `personal/fork/no-network`.
  **Still required:** observe a real overnight/current-night backlog reaching the `motion catch-up
  remains pending` then `motion frontier remains behind` logs and advancing gravity; the contemporaneous
  Bluetooth-off/on disruptions remain a separate radio-stability observation.

- 2026-08-07: **desktop history catch-up + partial secure-pair recovery** (`230ec370`,
  `4fe11332`, `bccecf81`). Diagnosed the slow-new-day sleep result from the installed app's persisted
  strap log: historical motion arrived in small oldest-first slices while live HR continued, and the
  strap's reported newest-history timestamp was stale. `HistoryCatchUpPolicy` now uses the persisted
  gravity/HR frontiers (not that stale range) to request up to six bounded delayed follow-up offloads
  when gravity trails the newer HR/wall frontier by more than five minutes; it requires an encrypted
  link and trim progress, and does not change protocol bytes or persist-before-ack semantics.
  `SecurePairRetryPolicy` now retries a WHOOP 5/MG standard-HR-only partial link at 5 min, 15 min,
  then hourly through a controlled disconnect→`didDisconnect` reconnect. It cancels on genuine bond,
  intentional disconnect, auth/peer-removal failure, or the existing bond-loop pause. History sync and
  its UI now require `encryptedBond`, not merely live HR. Design and implementation records:
  `docs/superpowers/specs/2026-08-07-desktop-history-catchup-and-pair-recovery-design.md` and
  `docs/superpowers/plans/2026-08-07-desktop-history-catchup-and-pair-recovery.md`.
  Verified: `HistoryCatchUpPolicyTests` + `BondLoopHardeningTests`, **20 tests / 0 failures**; macOS
  app target compile; user-run Release build succeeded; Release was installed to `/Applications/NOOP.app`
  via `ditto` without re-signing. Pushed to `personal/fork/no-network`. **Still required:** real-strap
  observation of the automatic partial-pair retry and an overnight motion backlog; no Android change is
  needed because this is Apple app-layer scheduling/UI gating only, with no shared stored-value or
  analytics change.

- 2026-07-29: **`workspace/noop-phone/` — encrypted read-only NOOP viewer for the iPhone.** See the
  NEXT PICKUP section above for status and the README for the full handoff. Recording here only the
  findings that are **about NOOP itself** and would otherwise be lost with the side project:
  1. **Workout avg/max HR are recomputed at render and never persisted**
     (`Repository.reconcileWorkoutHrWithTrace`), and the reconcile spends a **300-row budget in
     newest-first order** (`Repository.swift:2053` sorts descending *before* reconciling). Any
     consumer that reads the stored `avgHr` column, or that iterates oldest-first, is wrong: the 834
     imported `apple-health` rows all have `avgHr IS NULL` so all are eligible and eat the whole
     budget. Measured divergence on this store: detected rows read **114/123 stored vs 118/124
     reconciled**. This is also the coupling that blocks naive `hrSample` pruning (open item 4).
  2. **Night/bout dismissals live in UserDefaults, not SQLite** (`sleep.dismissedSessions`,
     `workouts.dismissedDetected` in the container plist). Both empty today. Any exporter that reads
     only the DB resurrects every deleted night.
  3. **`dailyMetric` sleep is not derivable from `sleepSession`** — they reconcile on 14 of 16 nights;
     2026-07-14 differs because the daily row was scored from a differently-bridged detection pass.
     Never sum sessions to make a daily total.
  4. **`AnalyticsEngine.Rest.composite` reproduced exactly** (weights .50/.20/.20/.10, needHours 8.0,
     restorativeTarget .50, deepShareTarget .13, deepFloorFactor .5, neutralConsistency .5) →
     2026-07-28 = 90.54, 2026-07-13 = 49.09, matching the persisted `metricSeries`.
  5. **`respRateBpm` is no longer null on the 4.0** — 15/20 rows, 13.33–16.0 bpm. Memory
     `noop-resp-rate-4-limitation` was marked superseded in part. Still null 20/20: `spo2Pct`,
     `skinTempDevC`, `steps`.
- 2026-07-28: **user-editable sidebar: a "Favourites" section pinned at the top** (macOS sidebar +
  iPhone More tab). New pure `Strand/App/NavFavouritesPrefs.swift` (key `nav.favourites`, comma-joined
  stable ids in display order, empty = none), modelled on `MoreSectionPrefs`. Right-click (Mac) /
  long-press (iPhone) any row for Add to Favourites · Move to Top · Move Up · Move Down · Remove.
  **Three design constraints worth remembering:**
  1. A favourited row is **promoted, not duplicated** — a `List(selection:)` cannot carry two rows with
     the same `.tag(item)`.
  2. The subtraction happens **only inside `visibleItems(in:)`**, never by rebuilding `NavGroup` values
     with a shortened `items`. The render loop branches on `group.items.count == 1` to choose bare-row
     vs `DisclosureGroup`, so a 6-row BODY group with 5 favourites would otherwise silently lose its
     header. This also keeps `NavGroup.all` provably unmutated, so the M5 gate
     (`StrandTests/MoreListParityTests.swift`, every `NavItem` in exactly one group) holds by
     construction — that test file is unchanged.
  3. `"favourites"` is **never** inserted into `expandedGroups` (the block owns no expansion state), so
     `initialExpandedGroups(for:)` and the `preSearchExpansion` snapshot/restore round-trip are
     untouched. The three home-group auto-expand sites are each guarded, plus a fourth case the plan
     missed: un-favouriting the *selected* row demotes it without firing the `selection` observer, so
     `toggleFavourite` expands the home group on removal.
  Ids are snake_case, shaped like Android's existing `Destination` routes (`insights_hub`,
  `smart_alarm`, `lab_book`, `mi_band`, …) — **never** `NavItem.rawValue`, which is an English display
  label. Deliberately absent from the `.noopbak` whitelist and **no Android twin** (display-only, no
  stored value or scoring changes; no Android SDK here).
  The iOS More tab's 25 hardcoded `MoreRow(...)` literals became data (`MoreDestination` gained
  `title`/`icon`/`favouriteID`/`CaseIterable` + `static let groups`), with a `#if DEBUG` assert standing
  in for the absent iOS test target. Its Favourites header is a plain `Text(...).strandOverline()`, NOT
  a `moreSection(_:)` call — that helper's header writes the tapped title into the `more.expandedSections`
  CSV, which is a byte-identical Android contract.
  Verified: macOS `Strand` target builds; full `StrandTests` suite green (including
  `MoreListParityTests` unmodified, plus 17 new `NavFavouritesPrefsTests` + 10 new
  `SidebarFavouritesTests`); Release built with `CODE_SIGN_IDENTITY="-"` and `ditto`'d to
  `/Applications` (never re-signed — post-install `com.noopapp.noop`, adhoc signature, `app-sandbox` +
  bluetooth entitlements and NO network client all re-checked; existing container reached, no
  onboarding). Prior bundle backed up to `~/Projects/NOOP-archive/installed-app-backup-2026-07-28/`.
  **The iOS half is compile-verified too:** `** BUILD SUCCEEDED **` for `NOOPiOS` on an iPhone 17
  simulator (iOS 26.5). That closes the 2026-07-27 "NOOPiOS does not build on this machine" gap, and
  the *how* is the reusable part:
  1. `xcodebuild -downloadPlatform iOS` — 8.52 GB, iOS 26.5 runtime 23F77. `-showdestinations` went
     from **zero eligible** to a full iPhone/iPad list.
  2. The scheme then stops on a **second** platform: *"This scheme builds an embedded Apple Watch app.
     watchOS 26.5 must be installed in order to run the scheme."* Only watchOS 11.5 is present.
  3. **No watchOS download is needed.** Comment out the one `- target: NOOPWatch` line in `project.yml`
     (the iOS target's embed, ~line 316), `xcodegen generate`, build, then
     `git checkout -- project.yml && xcodegen generate`. Fully disposable — `Strand.xcodeproj` is
     generated and untracked so nothing can leak into a commit; re-check
     `grep -c com.apple.security.network.client Strand/Resources/Strand.entitlements` → 0 after the
     final regenerate. Imran has no Apple Watch and doesn't intend to get one, so this probe is the
     standing answer rather than a second ~8 GB `-downloadPlatform watchOS`.
  4. What does NOT work: `-target NOOPiOS -sdk iphonesimulator` fails to resolve every SPM product
     (`NetworkImage`, `GRDB`, `StrandDesign`, `WhoopProtocol`, `OuraProtocol`) even immediately after
     `-resolvePackageDependencies` reports success — SPM products only resolve through a scheme. That is
     the same `NetworkImage` symptom the 2026-07-27 entry recorded; the package was just the first error
     alphabetically, not the cause.
  **`.contextMenu` inside a sidebar `List(selection:)` WORKS** — confirmed by Imran on the shipped
  build. It had no precedent in this tree (the only other `.contextMenu` uses are custom rows in scroll
  containers, `Strand/Screens/WorkoutsView.swift:1191`/`:1263`), and it was the reason the design chose
  context-menu commands over `.onMove`, so it's worth knowing the pattern is available for future
  sidebar work. **Still unverified:** iOS runtime behaviour — the simulator build was never launched.
  **Deliberately NOT in `CHANGELOG.md`.** An `## Unreleased` heading was tried and reverted: this
  changelog's convention is that entries land with a version bump in a release-prep commit, and a new
  top-of-file section in an upstream-tracked file is maximum conflict surface on the next rebase for a
  feature that is fork-local. The user-facing description lives in `docs/FEATURES.md`; the contract
  lives in `docs/CROSS_PLATFORM.md`; whoever cuts a version that includes this should write the
  changelog entry from the diff then.
- 2026-07-27: **renamed the branch `local/no-network` → `fork/no-network`, and closed the backup gaps.**
  The branch was always fully pushed to `personal`, but the name's "local" token (meaning *local to this
  fork*, as `CLAUDE.md` uses it for the two "local patches") read as "not pushed" and caused real
  confusion about whether a backup existed. `fork/` states the actual meaning. Renamed on GitHub too
  (default branch moved first — GitHub refuses to delete a repo's default branch), and the reference
  updates were committed **before** the first push so the rename and the docs explaining it travelled
  together. Backup topology confirmed correct and deliberately left alone: `imrankhanfyi/iknoop-v9` is a
  **standalone private repo, not a fork**, because GitHub forks inherit the parent's visibility — a
  private fork of public `ryanbr/noop` is impossible. Standalone also means the push carried every
  ancestor commit, so it restores with no dependency on upstream still existing. There is deliberately
  no `main` on `personal`: this branch IS the trunk.
  Gaps closed: `AGENTS.md` is now tracked (it had never been added, so the one file in the tree with
  **zero** presence in the backup); the immutable semver release tags are pushed (deliberately NOT
  `--tags` — `testing-latest`, `noop-staging`, `ci-appbuild` are *moving* upstream tags that nothing on
  `personal` tracks, so copies there would freeze stale and mislead); and the archive repo's one missing
  commit is pushed. Cadence stays **manual** — `/ship` already pushes.
  **Out of scope but recorded because it is the real exposure:** Time Machine's destination is
  `Macintosh HD` (a *local* destination) and currently fails to mount, so nothing outside git has a
  working off-machine backup. That matters for `NOOP-archive/migration-backup-2026-07-17` (133M), which
  holds the container SQLite — biometric data, which by hard rule can never go to a git remote.
- 2026-07-27: **"still syncing" badge on a provisional sleep night** (`ca0fbcc4`, `c5d21d66`).
  Investigated "NOOP says I slept til 1:30am, I actually slept til 5am": nothing was wrong with the
  analytics. `gravitySample` lands ONLY via the historical offload while `hrSample` also streams live
  over 0x2A37, and `SleepStager` builds its still-spine from gravity, so the displayed wake was the
  **motion-offload frontier**, not a wake. It self-corrected with no code change (01:46 → 03:50 →
  05:15 → 05:08; resting HR 72 → 64). See memory `noop-partial-night-offload-frontier` — and **never
  hand-edit such a night**, `userEdited` then pins `endTs` against every recompute.
  Shipped: `latestGravitySampleTs` (`Reads.swift`), `Repository.streamFrontiers()`, and a pure
  `SleepReadout.isNightProvisional` driving the existing "Syncing strap history…" pill on the newest
  night's window row (`SleepView.sleepWindowRow`, gated to `nightOffset == 0`). Two OR'd terms:
  `backfilling`, and motion trailing HR by > `provisionalMotionLagS`.
  **Two values were set by evidence, not by the plan** (both documented in
  `docs/superpowers/specs/2026-07-27-sleep-syncing-badge-design.md`):
  1. Threshold is **60 min, not 30**. A probe disproved its own premise: the caught-up lag is a
     **sawtooth**, not a floor (fell 5007s → 18s, then climbed 49/82/109/136/178/205/219s as gravity
     stopped at a burst end while HR streamed on). The bound is the offload cadence —
     `backfillIntervalSeconds` 900s, stretched to `lowBatteryBackfillIntervalSeconds` **2700s** —
     so 30 min would badge a *finished* night every cycle on a low-battery strap.
  2. Term 1 is **gated** on `nightCouldStillGrow` (`SleepStager.nightContinuationGapMin`, 90 min).
     Unqualified it fires on every 15-min periodic offload, painting the pill under an
     already-correct wake time all day. Term 2 is deliberately NOT gated the same way: the recompute
     lags the frontier (night read 01:46 against an 03:13 frontier = 87 min, only 3 min inside the
     bound), so gating it would nearly have suppressed the real signal.
  Verified: all packages green (286/268/1117/207/32/9, 0 failures); Strand macOS target builds;
  installed Release to `/Applications` via `ditto` (never re-signed — sandbox + `com.noopapp.noop`
  identity re-checked after install; prior bundle backed up to
  `~/Projects/NOOP-archive/installed-app-backup-2026-07-27/`). Both **suppression** paths confirmed
  on live data in the shipped binary: at 13:21:32 an offload advanced gravity while the pill stayed
  hidden because the gate was shut (night end 05:08 vs frontier 13:21).
  **Still unverified:** the *positive* render — nobody has seen the pill drawn. Next morning's
  backfill exercises both terms at once (87-min delta opens the gate, multi-hour gap trips term 2);
  glance at the Sleep screen before the offload catches up. Also `NOOPiOS` does **not** build on this
  machine (iOS 26.5 *platform* not installed; bypassing the scheme fails in `swift-markdown-ui`'s
  `NetworkImage` — unrelated to these files), and there is **no Android twin** (display-only
  predicate, no stored value/scoring/migration, and no Android SDK here).
- 2026-07-22: fixed CrossFit/interval workouts silently not auto-logging. `WorkoutDetector`'s
  intensity gate (`z2plus < 0.50` average time-in-zone) rejects interval bouts because rest periods
  between efforts drag the average below the bar, even when the working intervals are near-max —
  this is the same bug the pre-v9 fork fixed in `07278b41` (2026-07-14), which never made it
  upstream into v9. Ported the fix: qualify a bout on `z2plus ≥ 0.50` **OR** ≥60s sustained
  (time-weighted) at Edwards zone 3+ (`peakQualZone`/`peakQualMinSeconds` in
  `Packages/StrandAnalytics/Sources/StrandAnalytics/WorkoutDetector.swift`). Validated against the
  real container DB: recovered 4 previously-dropped `detected` workouts (07-14, 07-15, 07-16, and
  07-21's CrossFit session, 4:23–5:41pm EDT, matching the reported 4:30–5:35pm). Android twin
  (`android/.../analytics/WorkoutDetector.kt`) ported line-for-line but **unverified** — this
  machine has no Android SDK (only a JDK was installed via brew for the attempt); low priority since
  this fork's daily use is macOS-only.
- 2026-07-18: upstream rebase (19 commits), rebuild, ditto to `/Applications`, full test pass.
- 2026-07-18: folder cleanup (4 dirs → `NOOP` + `NOOP-archive/`), ~4G build artifacts reclaimed,
  path references in CLAUDE.md + Claude memory updated, this `workspace/` layer created.
