# Opossum Labs Awareness HUD - Version 1.2 Release Candidate

Status: v1.2 release candidate for field testing. Round 116 is pushed to GitHub main as a candidate, not as the final v1.2 release. Final tagging and publication remain gated on the outstanding field tests.

Suggested tag after validation: `v1.2`.

Current release-candidate builds: Core 122926116, Data 122926116, Registrar 122926116, and Companion 122926116, all round 116.

## Release history correction

Version 1.1 was introduced at round 96. Rounds 97-113 were still being presented as part of the v1.1 release even though they contain substantial later memory, resilience, and feature work. This draft regroups those rounds as the v1.2 development line. Round 114 was the first v1.2 release candidate and received an alt boot and Status Check test. Round 116 is the current release candidate.

The original build numbers and historical notes remain in CHANGELOG.md. The correction changes their release-line grouping, not the recorded build facts. Current navigation and update instructions come from the newest entry.

## Memory and resilience since v1.1

- Boot-relative memory guards replace fixed floors that refused ordinary work or fired resets on healthy boots. Registrar arrival rows, request tables, listing guards, and census work degrade honestly when memory is tight.
- Born dates are cached in linkset data. Known avatars need fewer account-data requests, reducing heap churn during arrivals and censuses.
- Script heartbeats and the failure sweep run every 15 seconds instead of every few seconds. Registrar housekeeping runs at 2 seconds while work is active and 10 seconds idle. The 120-second stale threshold is unchanged.
- Companion low-memory and self-heal decisions use both absolute floors and drops from its own boot reading. A garbage-collection nudge runs before the reading, and a fresh boot cannot trip either relative gate.
- The welcome setup marker has one owner, an ignored welcome expires after 60 seconds, and low-memory reports are throttled so they do not flood the error ring.
- Data seeds the parcel ID at boot, preventing a fresh owner or rewear from producing a duplicate adopt census. A genuine later parcel change still produces one new summary.

## Round 111: memory diet and feature removals

- Removed the Companion encounter log, including its arrival and departure writes, boot purge, dedup work, and Encounters menu. Scripted-agent detection and arrival summaries remain. No meeting history is kept.
- Removed the Companion Dump Log and Debug Log reader and toggle. Status Check still reports memory, recent errors, linkset-data space, and freeze notes.
- Removed Data's nearest-avatar Watch+ picker and manual update check, including their listener, HTTP path, expiry paths, globals, and update-only memory-reply collector. Watch+ uses direct UUID entry. Updates use Status Check and the repository VERSION file.
- Watch List keeps clickable name links, drops the duplicate UUID text, and flushes before a batch would exceed 900 bytes.
- Source size fell from 38,909 to 29,996 bytes in the Companion and from 31,658 to 21,321 bytes in Data during the diet. These are source-size proxies, not Mono measurements.

## Rounds 112 and 113

- Round 112 renamed Manual Add to Watch+ and paired it with Watch-. The UUID text box and ADD protocol are unchanged. The removed nearest-avatar picker is not restored.
- The first round-111 field boot measured Core 6,634 free, Data 31,372 free, Registrar 12,992 free, and Companion 16,110 free. Data gained 15,116 bytes and Companion gained 14,532 bytes against their pre-diet boot readings. These are boot canaries, not settled session readings.
- Round 113 corrected navigation, output ownership, language flow, adoption notices, self-heal wording, and feature-limit documentation. Core's missing-help message now names the main menu. Companion no longer claims that Trace shows freezes live.

## Round 114: direct Status Check

- Settings > Debug is replaced by Settings > Status Check.
- The Companion's Debug button, showDebugMenu function, menu state 7, listener branch, and Back branch are removed.
- The existing Status Check handler runs directly from Settings. Its report content is byte-identical to round 113.
- Core, Data, and Registrar change only their draft version headers and build stamps. Detection, protocols, memory gates, watch capacity, and the main menu are unchanged.

### Round 114 field result

- All four build-122726114 scripts compiled and booted on the alt. The new-owner reset cleared personal data and restored defaults. Settings > Status Check opened directly and returned all four matching builds.
- Boot free memory was Core 6,634, Data 31,372, Registrar 12,992, and Companion 16,622 bytes. Settled readings were Core 3,922, Data 30,548, Registrar 10,396, and Companion 16,622 bytes. Changes from boot were -2,712, -824, -2,596, and 0 bytes.
- Linkset data reported 124,959 bytes free at 4% used.
- The lines labeled Debug error were routine CBOOT boot-memory canaries, not errors. The latest was from the current boot; the others were retained history. This labeling issue is fixed in round 115.

## Round 115: Status Check cleanup

- Companion no longer writes routine CBOOT boot canaries to the diagnostic ring. At boot it deletes legacy Companion CBOOT entries left by earlier builds.
- Memory lines now start with Memory:, diagnostic ring lines with Diagnostic:, and freeze or starvation notes with History:.
- Watchdog, low-memory, self-heal, Data, and Registrar diagnostic entries remain in the report. The direct Settings > Status Check path is unchanged.
- Core, Data, and Registrar change only their draft headers and build stamps. Their executable code is unchanged.

### Round 115 fresh field result

- All four build-122726115 scripts compiled and completed setup on the alt. Direct Status Check returned matching builds, Memory: labels, Diagnostics: none recorded, and no CBOOT entries.
- Fresh post-setup free memory was Core 4,074, Data 30,696, Registrar 10,862, and Companion 16,524 bytes. Linkset data reported 129,586 bytes free at 1% used.
- These readings were taken immediately after setup, not after a settled wear session. They do not complete the settled-memory test or the full field battery.

### Round 115 follow-up field result

- A List All log reported 9 avatars and printed all 9 rows. The three roster entries were the same three avatars tagged [WATCHED] in the listing.
- Ping OFF/ON, help delivery, and Detector OFF/ON produced the expected responses. The text log did not establish clickable-link behavior, audible sound, power-light states, or busy-light cleanup.

## Round 116: Watch+ name entry

- Watch+ accepts an avatar UUID, a legacy name such as First Last, or a username such as first.last. Legacy-name and username lookup works grid-wide, including for offline avatars.
- The Companion allows one asynchronous llRequestUserKey request at a time. The existing timer expires it after 30 seconds, late answers are ignored, and self-heal is blocked while it is pending.
- UUID input bypasses name lookup. Only the resolved UUID crosses the existing ADD protocol. Display names are not resolved because the native function does not accept them and they are not unique.
- Core now checks every UUID hexadecimal digit and rejects the null key. Data and Registrar have no executable change.
- Watch- now waits for the Core's updated watch-list broadcast before reopening. The removed avatar no longer remains in the refreshed dialog.
- Account-age calculation remains approximate and unchanged. Calendar-exact age formatting is still a separate evaluation.

### Round 116 smoke field result

- A user-supplied build-122926116 log showed redacted-avatar-1 resolving to redacted-avatar-1 (redacted-avatar-key) and being added. redacted-avatar-2 resolved and produced Already watching, with Watch:4 afterward. redacted-avatar-3 returned the not-found message; the log does not establish whether that input was a display name, typo, or nonexistent legacy name.
- Status Check reported all four matching builds and Diagnostics: none recorded. Fresh free memory was Core 6,144, Data 29,004, Registrar 12,632, and Companion 13,672 bytes. Linkset data reported 123,441 bytes free at 5% used.
- Against Round 115 fresh readings, free-memory deltas were Core +2,070, Data -1,692, Registrar +1,770, and Companion -2,852 bytes; linkset data was -6,145 bytes. Different sessions and occupancy make these descriptive, not controlled measurements.
- These immediate readings do not complete settled-memory testing or the full field battery. Watch- refresh, direct UUID entry, timeout, throttle, offline, and display-name cases remain untested by this log.

### Round 116 Watch- follow-up

- At 20:50, a user-supplied log reported `Removed redacted-avatar-4 from the watch list.` Paging worked and the refreshed dialog omitted the removed entry. This supports the Watch- refresh fix for the tested paged removal.
- This single report does not verify repeated removals, the last entry on a page, the final list entry, or every page-number edge case. Direct UUID entry, timeout, throttle, offline, display-name, settled-memory, and full field testing also remain outstanding.

## Limits that remain

- Watch+ name lookup runs one request at a time, expires after 30 seconds, and shares the native lookup throttle with other scripts owned by the same owner in the region. Display names are not resolved.
- Account-age calculation uses approximate year and month lengths. Calendar-exact age formatting is not changed in round 116.
- The watch list holds at most 20 entries. Watch checks use the region list while detection runs, and low memory can pause alerts.
- Second Life returns at most 100 avatars per pass. Extreme crowds can omit people from detection, watch checks, Summary, and List All.
- Detection applies its tracking cap before Area filtering in every scope.
- List All starts with at most 100 region-list entries, filters to Area, then shows at most 20. Account-data requests start in waves of 3.
- Summary samples at most 60 region-list entries before Area filtering. Memory guards can reduce or refuse reports, and partial new-account checks are labeled.

## Release-candidate update and test path

1. Paste all four build-122926116 release-candidate scripts together: Core Script, Data Script, Registrar Script, and Companion Script. Do not paste only Companion for the full release-candidate test.
2. Replace the help notecard with the v1.2 release-candidate text.
3. Open Settings and confirm the buttons are Area, Status Check, Wipe, and Back. Confirm there is no Debug submenu.
4. Choose Status Check directly from Settings. Confirm the report appears without an intermediate dialog and all four scripts report build 122926116. Confirm memory lines start with Memory: and that no routine CBOOT entry appears in diagnostic history.
5. Record all four fresh boot lines and settled Status Check readings plus linkset-data space. Boot headroom alone does not prove settled memory improvement.
6. Test Watch+ with a UUID, a legacy name, a username, an offline avatar, an unknown name, and a display name that differs from the legacy name. Confirm direct UUID entry, successful resolution, honest failure, one pending request, timeout handling, and no self-heal during lookup.
7. Check Back from Area and Radius, Wipe and Cancel, Summary, List All, Watch+, Watch-, Watch List, arrivals, watch alerts, and scripted-agent counts. Remove several Watch- entries in a row, including the last entry on a page and the final list entry. Confirm each refreshed dialog omits the removed avatar immediately and page numbers remain valid.
8. Confirm saved settings and the watch list survive the update. Encounter history, the nearest-avatar picker, Debug Log, Dump Log, and Settings > Update remain removed.

## Verification status

Rounds 114 and 115 have each compiled, completed setup, and returned direct Status Check readings on an alt. Round 115 fresh output had matching builds, corrected labels, and no CBOOT entries. Its follow-up List All log accounted for all 9 listed rows and all 3 watch tags. Round 116 has now compiled and passed the supplied smoke log for username, legacy-name, duplicate, and not-found paths. A 20:50 follow-up also passed the tested paged Watch- removal and refreshed-dialog check. Static source, documentation, and canvas audits are clean. Settled memory, repeated Watch- edge cases, direct-UUID, timeout, throttle, offline, display-name, and full field testing remain outstanding. Round 116 is pushed to GitHub main as a release candidate. Final release tagging and publication wait for that field feedback.