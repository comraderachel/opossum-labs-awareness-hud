# Changelog

Opossum Labs Awareness HUD. A version is a build number: MMDDYY plus the
development round (121126093 = December 11 2026, round 93). Scripts changed in
the same round share one build number. Status Check (Settings > Status Check)
prints all four builds; compare them with this repository's VERSION file.
Entries are newest first, and each entry lists only the scripts that changed.
Builder notes in older entries are historical; use the newest entry for the
current update path.

## v1.2 development line, rounds 97-116

Release-line correction for this draft: v1.1 was introduced at round 96.
Rounds 97-115 are grouped here as v1.2 development instead of being presented
as part of the v1.1 release. Their build numbers and historical notes are
preserved. Round 116 is the current v1.2 release candidate, pushed to main as
a candidate. Final v1.2 tagging remains gated on field testing.

## Build 122926116 - round 116, 2026-12-29, v1.2 release candidate

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl, HelpNotecard.txt, README.md, ARCHITECTURE.md,
CHANGELOG.md, RELEASE_NOTES_V1_2_DRAFT.md, VERSION

- Added: Watch+ accepts an avatar UUID, a legacy name (First Last), or a
  username (first.last). The Companion resolves names with one asynchronous
  llRequestUserKey request, a 30 second timeout, and no self-heal while pending.
  UUID input remains direct, and only the resolved UUID crosses the ADD wire.
  Display names are not resolved because the native lookup does not accept
  them and they are not unique.
- Fixed: Core UUID validation now checks every hexadecimal digit and rejects
  the null key instead of relying on a key cast to validate input.
- Fixed: Watch- no longer reopens immediately from its stale local mirror after
  REM. It waits for the Core's updated LM_WATCH_LIST broadcast, so the removed
  avatar disappears from the next dialog without leaving and re-entering.
- Field data from a round-115 follow-up log: List All printed all 9 rows for
  a 9-avatar header. The roster showed the same 3 watched avatars that carried
  [WATCHED] in the listing. Ping, help delivery, and Detector OFF/ON responded.
  The text log did not verify clickable links, audible sound, light states, or
  busy-light cleanup.
- Unchanged: account-age calculation remains approximate and is not altered in
  this round. Calendar-exact age formatting remains a separate evaluation.
- Changed: all four scripts carry build 122926116. Data and Registrar have no
  executable change; Core and Companion carry the changes above.
- Field data from a round-116 smoke log: redacted-avatar-1 resolved to redacted-avatar-1 (redacted-avatar-key) and was added. redacted-avatar-2
  resolved and produced Already watching; Watch:4 followed. redacted-avatar-3
  returned the not-found message, without establishing whether the input was
  a display name, typo, or nonexistent legacy name. Status Check reported all
  four matching builds and Diagnostics: none recorded. Fresh free memory was
  Core 6,144, Data 29,004, Registrar 12,632, and Companion 13,672 bytes.
  Linkset data reported 123,441 bytes free at 5% used. These immediate
  readings are not settled measurements and do not test Watch- refresh,
  direct-UUID, timeout, throttle, offline, or display-name behavior.
- Field data from a round-116 Watch- follow-up at 20:50: redacted-avatar-4 was removed
  through a paged dialog, paging worked, and the refreshed dialog omitted the
  removed entry. This supports the refresh fix for the tested case. Repeated
  removals, the last entry on a page, the final list entry, and page-number
  edge cases remain unverified.
- Verification: static source, documentation, and canvas audits are clean.
  Round 116 subsequently compiled and passed the supplied smoke log and the
  paged Watch- removal follow-up. Settled wear-session readings and the full
  field battery remain. Round 116 is pushed to main as a release candidate.
  Do not tag it as the final v1.2 release until the remaining field testing is
  done.

## Build 122726115 - round 115, 2026-12-27, v1.2 draft

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl, HelpNotecard.txt, README.md, ARCHITECTURE.md,
CHANGELOG.md, VERSION

- Fixed: routine Companion CBOOT boot-memory canaries no longer enter the
  diagnostic ring. Companion boot deletes legacy CBOOT entries left by
  earlier builds. Watchdog, low-memory, self-heal, Data, and Registrar diagnostic
  entries remain.
- Changed: Status Check memory lines now start with Memory:, diagnostic ring
  lines with Diagnostic:, and freeze or starvation notes with History:.
  The direct Settings > Status Check path is unchanged.
- Field data from round 114 on an alt: all four scripts compiled and booted
  at build 122726114, the new-owner reset ran, and direct Status Check
  returned all four builds. Boot free memory was Core 6,634, Data 31,372,
  Registrar 12,992, and Companion 16,622 bytes. The supplied settled readings
  were Core 3,922, Data 30,548, Registrar 10,396, and Companion 16,622 bytes,
  changes of -2,712, -824, -2,596, and 0 bytes from boot. Linkset data
  reported 124,959 bytes free at 4% used. These are one session's readings,
  not a full field battery.
- Field finding: the four lines labeled Debug error were routine CBOOT boot
  canaries, not errors. The latest matched the current boot and the others
  were retained history. Round 115 corrects that misleading classification.
- Field data from round 115 on an alt: all four scripts compiled and completed
  setup at build 122726115. Direct Status Check returned matching builds,
  Memory: labels, Diagnostics: none recorded, and no CBOOT entries. Fresh
  post-setup free memory was Core 4,074, Data 30,696, Registrar 10,862, and
  Companion 16,524 bytes. Linkset data reported 129,586 bytes free at 1% used.
  These readings were taken immediately after setup, not after a settled wear
  session.
- Changed: all four scripts carry build 122726115. Core, Data, and Registrar
  have no executable change in this round.
- Verification: static source, documentation, and canvas audits are clean.
  Round 115 subsequently compiled, completed setup, and passed the fresh
  direct Status Check regression check on an alt. Settled wear-session
  readings and the full field battery remain. Do not push this draft as a
  release until field feedback is done.

## Build 122726114 - round 114, 2026-12-27, v1.2 draft

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl, HelpNotecard.txt, README.md, ARCHITECTURE.md,
CHANGELOG.md, VERSION

- Changed: Settings > Debug is replaced by Settings > Status Check. The
  Companion's Debug button, dialog function, menu state, and Back branch are
  removed. The existing Status Check handler runs directly and its report
  content is unchanged.
- Changed: all four scripts carry build 122726114 and the v1.2 draft header.
  Core and Companion show v1.2 in their user-facing version strings. Core,
  Data, and Registrar have no behavior change in this round.
- Release history: rounds 97-113 are reclassified as v1.2 development. This
  includes the memory and resilience work and the round-111 feature removals:
  the encounter log, Dump/Debug Log reader and toggle, nearest-avatar picker,
  and manual update check. Direct Watch+ UUID entry remains.
- Corrected: current documentation uses Settings > Status Check and the
  all-four build-122726114 draft update path. Older builder notes remain
  historical.
- Verification: static draft audits only. No round-114 Second Life compile or
  field run has been performed, and no new boot or settled memory reading is
  claimed. Do not push this draft as a release until field feedback is done.

## Build 122726113 - round 113, 2026-12-27

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl, HelpNotecard.txt, README.md, ARCHITECTURE.md,
CHANGELOG.md, VERSION

- Corrected: update instructions now require all four build 122726113
  scripts together for every existing unit, plus the replacement help
  notecard. This avoids the incomplete pre-108 upgrade paths in older
  builder notes. New installations use the same four scripts.
- Corrected: the main menu, Settings > Debug > Status Check navigation,
  missing Help and Sound button behavior, direct worker output, language
  lookup flow, adopt notices, List All and Summary caps, watch-alert pauses,
  and Second Life's 100-avatar list limit are described as the code
  behaves. Detection, Summary, and List All caps apply before Area
  filtering where the source does so.
- Corrected: retired Trace instructions and the claim that Companion prints
  every chat line are removed. Core's missing-help message now calls Menu
  the main menu. Data's header uses Watch+. Registrar's scan-wave comment
  no longer says the initial region list is never held in memory.
- Corrected: architecture notes no longer claim Core failure notices write
  a current ring entry or Data's empty attached-list path logs an error.
  Help now describes self-heal as gate-driven rather than periodic.
- Unchanged: detection, protocols, memory gates, watch-list capacity, and
  menu behavior. Core and Companion each change one output string; Data and
  Registrar change comments and build stamps only.
- Verification: static source and documentation audits only. No round-113
  Second Life compile or field run has been performed, and no new boot or
  settled memory reading is claimed.
- Note for builders: paste all four build 122726113 scripts together and
  replace the help notecard. Confirm all four builds with Settings > Debug >
  Status Check and the repository VERSION file. The old Settings > Update
  button remains removed.

## Build 122526112 - round 112, 2026-12-25

Changed: CompanionScript.lsl, HelpNotecard.txt

- Changed: the direct UUID add button is now Watch+ instead of Manual Add,
  pairing with Watch-. The menu listener changed with the label. The UUID
  text box, ADD protocol, and watch-list behavior are unchanged; the removed
  nearest-avatar picker is not restored.
- Field data: the first round-111 boot reported Core 6,634 free, Data 31,372
  free, Registrar 12,992 free, and Companion 16,110 free. Data gained 15,116
  bytes and Companion gained 14,532 bytes against their pre-diet boot
  readings. Core and Registrar matched their previous boots. These are fresh
  Mono boot canaries, not settled Status Check readings. The same boot printed
  one summary with 13 avatars, 1 scripted agent, 0 new accounts, and 0 watched.
- Note for builders: a round-111 unit pastes Companion 122526112 alone and
  replaces the help notecard. A unit on round 110 or earlier pastes Data
  122526111 and Companion 122526112 together. Core and Registrar remain at
  122326108. Settled Status Check readings and the full field battery remain.

## Build 122526111 - round 111, 2026-12-25

Changed: CompanionScript.lsl, DataScript.lsl, HelpNotecard.txt

- Removed: the Companion encounter log and its arrival, departure, boot,
  and menu paths. Scripted-agent detection, arrival flags, watch alerts,
  Summary, and List All remain. No meeting history is recorded.
- Removed: the Companion Dump Log and Debug Log reader and toggle. Status
  Check still prints memory per script, recent errors, linkset-data space,
  and freeze notes. Companion boot clears the legacy SMH.dlog flag.
- Removed: Data's nearest-avatar Watch+ picker and manual update check,
  including the picker listener, HTTP request, update globals, timer
  expiry paths, and update-only memory-reply collector. Manual Add is now
  a direct Companion main-menu action. Updates use Status Check plus the
  repository VERSION file.
- Changed: Watch List prints clickable name links without the duplicate
  UUID and uses per-line byte accounting to flush before a batch exceeds
  900 bytes.
- Field data: the pre-diet Companion settled at 1,578 free and recorded
  genuine low/self-heal entries at 204, 24, and 316 free, each followed by
  a CBOOT near 1,578. One script also had a stack memory overflow. The
  four low/self-heal pairs printed during one Status Check were historical
  ring entries, not four new resets during that check.
- Source size fell from 38,909 to 29,996 bytes in the Companion and from
  31,658 to 21,321 bytes in Data. These are source proxies, not Mono
  measurements; fresh boot and settled canaries are required.
- Note for builders: paste Data 122526111 and Companion 122526111 together.
  Core and Registrar remain at 122326108. The Core's legacy UPDCHK relay
  and the Registrar's AE emission remain in those unchanged scripts but
  have no current endpoint or Companion handler in the paired set.

## Build 122526110 - round 110, 2026-12-25

Changed: DataScript.lsl

- Fixed: a fresh owner or rewear in parcel scope could run the adopt
  census and then immediately run it again when the parcel check saw
  an uninitialized parcel ID. Data now seeds that ID at boot, so the
  first adopt produces one summary. A genuine later parcel change
  still triggers its own census.
- Field data: handing a round-108 Data / round-109 Companion HUD to an
  alt produced two identical 19-avatar parcel summaries. Companion
  booted at 2,144 free on build 122326109, above both relative gates.
- Note for builders: paste Data 122526110 only. Core and Registrar
  remain at 122326108, Companion at 122326109. No memory diet is included.

## Build 122326109 - round 109, 2026-12-23

Changed: CompanionScript.lsl

- Fixed: the round-108 repo file placed `gcNudge()` inside the
  `default` state, where LSL permits only event handlers. The function
  is now above `default` with the other helpers. Its logic is unchanged.
- Changed: the low-memory report now requires below 2,500 free AND a
  drop of more than 25% from the CBOOT reading. Self-heal requires
  below 2,000 free AND a drop of more than 50% from CBOOT. A fresh boot
  cannot trip either relative gate. The absolute caps, GC nudge,
  quiescence checks, and 1,800/600 second throttles are unchanged.
- Field data: round 108 booted at 1,542, 1,584 and 2,262 free. The old
  low report fired at the 2,262 boot, and Status Check later read 1,876,
  inside the old absolute self-heal line without a meaningful drop.
- Note for builders: paste Companion 122326109 only. Core, Data and
  Registrar remain at 122326108. No memory diet is included.

## Build 122326108 - round 108, 2026-12-23

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl

- Changed: script heartbeats and the failure sweep now run at a 15
  second cadence instead of every 2-5 seconds (10 seconds for the
  Registrar). The 120 second stale threshold is unchanged, so a
  frozen script is reported within about two and a half minutes
  instead of two. Idle linkset-data traffic drops by roughly 75-80
  percent, lowering heap churn in all four scripts. The Data
  script's 2 second detection sweep is untouched.
- Changed: the Registrar's housekeeping timer is adaptive: 2 seconds
  while a listing or census is in flight, 10 seconds idle, waking to
  the fast cadence the moment work arrives. A message flood cannot
  starve housekeeping, because only the idle-to-fast transition
  resets the timer.
- Changed: the watchdog threshold is one named constant (HB_STALE)
  mirrored in the Core and Companion with keep-in-sync comments, and
  the watchdog ownership matrix is documented in ARCHITECTURE.md.
  No behavior change.
- Note for builders: paste all four scripts together. The Companion
  at this build includes the round-107 changes, so a unit still on
  121426101 can paste this set directly.

## Build 122326107 - round 107, 2026-12-23

Changed: CompanionScript.lsl

- Fixed: the encounter-log dedup check read and parsed all 50 log
  slots on every arrival and departure. It now scans backwards from
  the newest entry and stops at the first entry older than 24 hours,
  which is all the dedup rule can ever match. Same answers, a
  fraction of the heap churn.
- Added: a garbage-collection nudge before the low-memory and
  self-heal gates read free memory, the same medicine the Data and
  Registrar scripts carry. A reading pinned by uncollected churn no
  longer fires a pointless reset; only genuine pressure does.
- Added: each boot records its free memory in the debug ring as a
  CBOOT entry, the data for the round that re-prices the self-heal
  line. No threshold, menu or wording changes in this round.

## Build 121526106 - round 106, 2026-12-15

Changed: CoreScript.lsl, DataScript.lsl

- Fixed: the r105 Core hosted the manual update check and booted at
  432 bytes free, then collided. The subsystem costs about 6 K of
  Mono bytecode wherever it lives, so it moved to the Data Script,
  the only one with the headroom to host it. The Core is back to its
  r102 body and relays UPDCHK to Data on the sweep wire.
- Note for builders: this round pairs with the round-105 Registrar
  Script (121526105); paste Core 121526106, Data 121526106 and
  Registrar 121526105 together. The Companion is unchanged.

## Build 121526105 - round 105, 2026-12-15

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl

- Changed: the Registrar no longer hosts the Watch+ picker or the
  manual update check. The picker moved to the Data Script and the
  update check to the Core, so the memory-thin lookup script carries
  nothing idle-heavy; menus, dialogs and chat lines behave exactly as
  before.
- Fixed: the adopt census now guards its region list build - it
  refuses to build anything unless roughly 150 bytes per present
  agent plus the boot reserve are free. r104 collided 20 seconds
  after boot building that list with no guard. A manual Summary says
  so in chat when it refuses.
- Changed: the arrival-row and request-table caps are repriced
  honestly at 400 and 160 bytes per row, with a minimum of one
  arrival row on the thinnest boot.
- Note for builders: the Companion is unchanged; paste all three
  changed scripts together.

## Build 121526104 - round 104, 2026-12-15

Changed: RegistrarScript.lsl

- Fixed: the r103 helper extraction backfired - Mono charges each
  user function hundreds of bytes of fixed overhead, so the six
  new helpers cost more than the duplicated blocks they replaced
  (the field boot floor dropped from 1824 free to 800). All six
  helpers are inlined back exactly as they were in r102, and the
  merged scope filter is back to the three flat loops.
- Kept: every r103 cap fix - the arrival-row minimum of 2, the
  boot-priced request-table cap, the 12-pair language-cache
  ceiling - plus one string-literal merge in the update-check
  URL. No wording or menu changes.

## Build 121526103 - round 103, 2026-12-15

Changed: RegistrarScript.lsl

- Fixed: the r102 build crashed at boot in the field (1824 bytes
  free, Stack-Heap Collision on the first arrival burst after a
  wipe). The old absolute caps were priced at a 10 KB boot: a
  forced minimum of 8 arrival rows overcommits a thin boot's
  reserve, and the 30-row request table can bank kilobytes of
  request keys. Every cap is now priced against the boot floor -
  the arrival-row minimum is 2, and the request-table cap shrinks
  with the floor - so a thin boot degrades arrivals to honest
  partial entries instead of colliding.
- Changed: a bytecode diet in the same script to buy floor back
  (shared helpers replace the duplicated flush, busy, timestamp,
  request-drop, and census-counter blocks; the three scope loops
  merged into one), and the language-name cache ceiling dropped
  from 20 pairs to 12. No wording or menu changes; the born-date
  cache and every guard read exactly as before.

## Build 121426102 - round 102, 2026-12-14

Changed: CoreScript.lsl, RegistrarScript.lsl

- Added: a born-date cache in linkset data, one key per avatar
  the HUD has looked up. Born dates never change, so a known
  person now costs no born-date ask: an arrival makes one
  dataserver request instead of two, and a census over people
  the HUD already knows lands instantly with everyone counted.
  The ask budget stretches across only the genuinely new, so
  busy-region censuses check more people. Fewer requests also
  means less list churn, which is what drives the Registrar's
  memory fragmentation and its self-heal resets.
- Changed: Wipe clears the cache family in one call, and the
  cache stops writing while the linkset-data pool is low.
- No wording or menu changes; the census disclosure reads the
  same, with cached people counted as checked.

## Build 121426101 - round 101, 2026-12-14

Changed: CoreScript.lsl, CompanionScript.lsl, HelpNotecard.txt

- Fixed: after round 100 removed the boot reseat hint, the
  notecard pointed at Status Check's Channel line for the
  reseat command - but that line is the per-boot random menu
  channel, not the owner-stable channel the reseat listener
  actually uses, so the documented command would fail
  silently. The Core now publishes the reseat channel to
  linkset data at boot and Status Check prints it as a
  Reseat field; the notecard's troubleshooting item and the
  README's quick start now point at that field.
- No other behavior change. Detection, menus and memory
  guards are untouched.

## Build 121426100 - round 100, 2026-12-14

Changed: CoreScript.lsl, HelpNotecard.txt

- Removed: the reseat hint from the Core's boot greeting, at
  Rachel's order. The help notecard's troubleshooting section
  already documents the command, and Status Check prints the
  channel, so the boot message no longer repeats it. The reseat
  listener, the reseat chat command, and the Status Check channel
  line are unchanged. This also fixed a stray line break that
  split the sentence mid-word in the README's quick start.
- Changed: the notecard's troubleshooting item 5 now points to
  Status Check for the channel instead of the boot greeting.
  No other behavior change.

## Build 121426099 - round 99, 2026-12-14

Changed: RegistrarScript.lsl, CompanionScript.lsl, HelpNotecard.txt

- Fixed: the post-wipe adopt census ran while the arrival burst was
  still in the pipeline, so its memory guards priced a loaded heap -
  a field log in an 11-avatar parcel counted 4 of 11 with "and 7
  more (low memory)" and new accounts "not counted". The census now
  parks until the arrival pipeline drains (never mid-listing; a 30
  second deadline runs it anyway rather than starve it) and the
  timer starts it on a clean heap, where the boot-relative guards
  can count everyone.
- Fixed: a partial new-account check now says so. The census can
  only afford born-date asks for some of the people in a busy
  region, and the summary used to report that partial count as if
  everyone was checked. The summary now reads "N (only M of T
  checked)" when the check was partial, the notecard documents it,
  and a manual Summary supersedes a parked adopt census.

## Build 121426098 - round 98, 2026-12-14

Changed: CompanionScript.lsl, HelpNotecard.txt

- Memory relief: 661 bytes of chat and dialog wording trimmed
  across the Companion's long lines, per the approved wording
  diet. Every line keeps its meaning: the memory-pause, pause-
  resume and busy-region notes, the welcome and area dialogs,
  the setup-complete, update-check, manual-add and radius
  prompts, and the debug dialog descriptions are all shorter
  and more direct. Details the strings used to carry now live
  in the help notecard instead, and two notecard samples were
  synced to the new wording. The target is the settled free
  memory reading moving above the 2,500 low-water line.

## Build 121426097 - round 97, 2026-12-14

Changed: CoreScript.lsl, CompanionScript.lsl

- Fixed: the welcome flow could re-ask its area question hours or days
  after a Wipe, with no data loss. The Wipe sequence resets the
  Companion before the Core; the Companion's boot writes the
  setup-done marker, and the Core's own boot then overwrote it back
  to empty. The next Companion reset - a self-heal, hours later -
  read the marker as missing and re-ran the welcome. The Core no
  longer writes the setup marker at all: the Companion owns it, and
  the new-owner and fresh-device cases are already caught by the
  Companion's own owner check.
- Fixed: an ignored welcome blocked the Companion's self-heal gate
  forever, because only a dialog button answer cleared the welcome
  flag. The welcome dialog now expires after 60 seconds and clears
  the flag, so the self-heal gate reopens by itself.
- The low-memory self-report now logs at most once per 30 minutes
  instead of every 10 minutes, so a Companion settled just under the
  low-water line no longer floods the ten-slot error ring and evicts
  real errors from Status Check.

## Earlier build history

## Build 121426096 - round 96, 2026-12-14

Changed: CoreScript.lsl, DataScript.lsl, RegistrarScript.lsl,
CompanionScript.lsl

- Relicensed: the four scripts now carry the Mozilla Public License
  2.0 header notice instead of the GPL-3.0 notice. The script is
  MPL-2.0 and must remain full permission and source-visible if you
  redistribute it. Copies already distributed under GPL-3.0 remain
  GPL-3.0; this relicensing applies going forward.
- Version 1.1 was introduced in this round: the script headers marked
  Version 1.1 as the release carrying the most recent fixes, and the
  boot ready lines, main menu and first-wear welcome read v1.1 (they
  read v1.0 before). No behavior changed in this round. Later rounds
  are grouped by the release-line note at the top of this file.

## Build 121326095 - round 95, 2026-12-13

Changed: CoreScript.lsl, RegistrarScript.lsl

- Fixed: five memory guard floors in the Registrar were absolute numbers
  priced when the script booted with about 10 KB free. At the current
  3.4 KB boot floor they refused ordinary work: a field log showed a
  6-avatar region counting 1 avatar and "5 more (low memory)", new
  accounts "not counted (low script memory)", and List All refusing even
  in an empty region. All five floors are now anchored to the script's
  own boot-free memory instead of fixed byte counts.
- Fixed: the Registrar resolved an uncached viewer language by reading
  the entire ~2.5 KB language map into its heap, which collapsed a
  3.4 KB heap and fired a self-heal reset on the first arrival after
  every boot. The Core now publishes the language map as one linkset-data
  key per language code, and the Registrar reads and caches a single
  small key per language.

## Build 121126094 - round 94, 2026-12-11

Changed: RegistrarScript.lsl, CompanionScript.lsl

- Fixed: the self-heal rate limit could be defeated by the resets it gates.
  The 600 second timestamp was a script global, which re-arms to zero on
  every reset - a script whose settled memory sat under its heal line
  could reset every 2 seconds, one reset erasing the cooldown as it fired.
  A field log caught five self-heals in one evening, three of them within
  16 seconds. The timestamp now lives in linkset data (SMH.rheal in the
  Registrar, SMH.cheal in the Companion) and is read back at boot, so the
  limit holds across resets. Worst case for any mis-set threshold is now
  honestly one reset per 10 minutes. A Wipe clears the stamps with the
  rest of the saved state.

## Build 121126093 - round 93, 2026-12-11

Changed: RegistrarScript.lsl, CompanionScript.lsl

- Update check: the Registrar now waits for the other three scripts to answer
  its memory poll before comparing builds against the VERSION file, instead
  of comparing with whatever had arrived when the download finished. It seeds
  its own entry, counts replies, and finishes the moment all are in; a 10
  second fallback compares anyway and records which replies were missing.
- Update check: a script that is stopped or whose reply was dropped is now
  named in the verdict, either as not running or with your build against the
  current one. Before this fix a missing reply made a script compare as
  empty, and the check could print "no differences found" while a script was
  missing from the comparison.

## Build 121126092 - round 92, 2026-12-11

Changed: RegistrarScript.lsl

- Fixed: Settings > Update answered "an update check is already running" on
  its first click. The busy handle was an unassigned key global that never
  read as idle at boot, so every click was refused. The idle state is now an
  empty string, a request that cannot be dispatched reports an error, and a
  90 second expiry clears the busy state if a reply is ever lost.

## Build 121126091 - round 91, 2026-12-11

Changed: RegistrarScript.lsl, CompanionScript.lsl

- Self-heal resets in both scripts are rate-limited to one per 10 minutes.
  Before, a script whose settled memory sat below its own heal line would
  reset every 2 seconds forever. The worst case for any mis-set threshold is
  now a single reset, which is the documented self-heal behavior.

## Build 121126090 - round 90, 2026-12-11

Changed: RegistrarScript.lsl

- Fixed: the Registrar reset itself in a loop every few seconds at boot. The
  self-heal threshold was an absolute 6,000 bytes, priced when a fresh boot
  left about 10 KB free; this build's compile floor is about 5.5 KB, so a
  healthy boot sat permanently under the line. The gate is now boot-relative
  - it fires only when free memory has halved against this boot's reading -
  and scales to future builds by itself.

## Build 121126089 - round 89, 2026-12-11

Changed: CoreScript.lsl, RegistrarScript.lsl, CompanionScript.lsl

- New: the Settings > Update button. It fetches the VERSION file from this
  repository, compares each script's build, and reports up to date, the
  scripts that are behind, or an error. This is the HUD's only network use.
- The repository turned public at this round.

## Build 121210088 - round 88, 2026-12-10

Changed: DataScript.lsl

- Fixed: the ARRIVAL SUMMARY printed twice after logging in. The away-gap
  resume census no longer duplicates the rewear adopt census.

## v1.0 development line, rounds 1-87 (October 2026 onward)

The HUD took shape through 87 rounds before per-script build numbers
existed. The major arcs, for the record:

- Architecture: two scripts became four (Core, Companion, Data, Registrar),
  split by volatility so listing bursts and dialog work never share a heap
  with the detection loop. All durable state moved to linkset data, which is
  what makes any script safe to reset.
- Detection: arrival announcements with account age, payment status and
  language, watch-list enter/leave alerts with a sound ping, region-wide
  scripted-agent detection, the region census summary, the nearest-first
  Watch+ picker, and the encounter log.
- Memory: dynamic tracking caps, population-priced listing guards, adaptive
  sweep backpressure, and honest degradation notes instead of Stack-Heap
  Collisions in busy regions.
- Self-monitoring: heartbeats, the Core failure sweep, the Companion's
  watchdog on Core, the debug log ring with Status Check, and self-healing
  memory resets with quiescence gates.
- Resilience: teleport and region-crossing event races fixed, no-script-parcel
  dormancy with a resume notice, login stale-flood purges, and sim freezes
  waited out and reported rather than fought.
- Retail model: no-modify scripts, watch-list migration on owner change,
  GPL-3.0 headers, the help notecard under CC BY-SA 4.0, and this repository.