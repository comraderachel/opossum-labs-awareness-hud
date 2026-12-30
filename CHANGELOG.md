# Changelog

Opossum Labs Awareness HUD. Build numbers use MMDDYY plus the development
round. Settings > Status Check reports all four script builds; compare them
with VERSION. This summary groups the history by major version instead of
listing every development round.

## Beta

- Built the core HUD feature set: arrival announcements with account age,
  payment status and viewer language, watch-list enter/leave alerts with a
  sound ping, scripted-agent detection, List All, and region census summaries.
- Added parcel, radius, and region scopes, a power button, and the in-world
  help notecard.
- Split the original scripts into Core, Companion, Data, and Registrar so
  detection, listing, and dialog bursts do not share one heap. Durable settings
  and the watch list moved to linkset data.
- Added dynamic tracking caps, population-priced listing guards, heartbeats,
  failure sweeps, and self-healing resets. Teleport races, no-script parcels,
  login floods, and sim freezes are handled with honest pause or resume notes.

## 1.0

- First production release: four scripts plus the help notecard, with
  no-modify distribution and watch-list migration when the owner changes.
- Included the nearest-first Watch+ picker and encounter logging. Original
  script headers used GPL-3.0.

## 1.1

- Added the public repository and Settings > Update build comparison.
- Fixed duplicate arrival summaries after login, reset loops, self-heal
  cooldowns that reset with the script, and excessive language-map memory use.
- Relicensed new script copies to MPL-2.0. Scripts must remain full permission
  and source-visible when redistributed. Copies already distributed under
  GPL-3.0 remain GPL-3.0.

## 1.2 RC

Current candidate: build 122926116 for Core, Data, Registrar, and Companion.
Paste all four scripts together and replace the help notecard. Final v1.2
tagging remains gated on field testing.

- Reduced memory pressure with born-date caching, boot-relative guards,
  less frequent heartbeats, adaptive Registrar housekeeping, and honest
  partial-census reporting.
- Removed encounter history, Dump Log and Debug Log tools, the nearest-avatar
  picker, and the manual update checker. Watch List uses clickable names, and
  build checks use Status Check plus VERSION.
- Replaced Settings > Debug with direct Settings > Status Check and kept
  routine boot canaries out of diagnostic history.
- Watch+ accepts a UUID, legacy name, or username, including offline lookups.
  One asynchronous lookup runs at a time with a 30-second timeout. Display
  names are not resolved. Core now validates every UUID hexadecimal digit and
  rejects the null key.
- Watch- waits for the authoritative updated watch list before reopening, so
  a removed avatar does not remain in the refreshed dialog.
- Field smoke tests covered username and legacy-name resolution, duplicate
  handling, not-found handling, and one paged Watch- removal. Direct UUID and
  malformed-key cases, offline and display-name cases, timeout and throttle
  behavior, repeated pagination edges, settled memory, and the full field
  battery remain outstanding.
