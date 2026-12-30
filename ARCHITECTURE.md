# Opossum Labs Awareness HUD - Script Architecture

Four scripts, one logical object. Each script lives in the LSL `default` state only, so the "states" below are conceptual: each script is a set of event handlers (timer, listen, touch, link_message, dataserver) sharing globals, plus a shared memory bus. Durable settings and the watch list live in linkset data under the `SMH.*` prefix, so any script can reset without losing them.

Current release-candidate rounds: Core 116, Data 116, Registrar 116, and Companion 116 all carry build 122926116 and the v1.2 release candidate. To test the candidate, paste all four scripts together and replace the help notecard. This also avoids mixing pre-108 endpoints. Round 114 removed the Debug submenu and ran Status Check directly from Settings. Round 115 keeps routine boot canaries out of the error ring and clarifies report labels. Round 116 adds one-shot Watch+ legacy-name and username resolution in the Companion and full UUID hex validation in the Core. Watch- now waits for the authoritative Core broadcast before rebuilding its dialog; detection, account-data protocols, and memory gates are unchanged.

## The Big Picture

The Core holds configuration and drives the power light. The Data Script is the detection engine. The Registrar does arrival and account-data fetches and the account-data listings. The Companion owns menus, dialogs, most formatted chat output, and Watch+ name resolution. Core, Data, and Registrar print some ready lines and notices directly, and Registrar prints List All directly. Round 111 removed the nearest-avatar picker, encounter log, debug-log reader, and manual update check to restore heap headroom. Round 112 labels the direct UUID add button Watch+ to pair with Watch-. Round 113 corrects stale instructions and claims without changing detection or protocols. Round 114 advances the v1.2 draft and simplifies Settings navigation. Round 115 clarifies Status Check output and removes routine boot canaries from the error ring. Round 116 adds Watch+ name resolution to the Companion and refreshes Watch- only after the Core broadcasts the updated list; the Registrar still owns arrival and account-data lookups.

```mermaid
flowchart TB
  wearer["Wearer: touch, menus, typed text, chat"]
  region["Region: agent list, dilation"]
  ds["Dataserver: born dates, payment status, Watch+ names"]
  core["Core r116: settings, watch list, persistence, power light, failure sweep"]
  data["Data r116: detection engine, sweeps, watch alerts"]
  reg["Registrar r116: arrival lookups, List All, census"]
  comp["Companion r116: menus, dialogs, formatted output, Watch+ names, Core watchdog"]
  subgraph lsd["Linkset data bus, SMH. prefix"]
    prefs["settings: owner, enabled, scope, range, ping, lastpt, cap"]
    watch["watch list CSV"]
    beats["heartbeats: corehb, hb, rhb, chb"]
    rings["rings: err, gap, starve; legacy dlog-gated debug and encounter keys remain"]
    langs["language names: lang.*"]
  end
  wearer -->|"panel button touches"| core
  wearer -->|"menu clicks, typed UUID, legacy name, username, or radius"| comp
  comp -->|"Watch+ legacy name or username"| ds
  comp -->|"UI_CMD: power, scope, UUID watch edits, SCAN, CENSUS, WIPE, SYNC"| core
  core -->|"UI_STATE broadcast: enabled, scope, range"| data
  core -->|"UI_STATE + watch CSV"| reg
  core -->|"UI_STATE"| comp
  region -->|"llGetAgentList every 2 s"| data
  data -->|"LOOK key for each new arrival"| reg
  data -->|"CENSUS A on region or parcel adopt"| reg
  core -->|"SCAN and CENSUS relay"| reg
  reg -->|"born and pay queries"| ds
  core -->|"publishes lang.* names"| langs
  reg -->|"reads and caches lang.* names"| langs
  reg -->|"finished arrival row"| core
  core -->|"A: the arrival line"| comp
  reg -->|"C census"| comp
  data -->|"N notes, D slowdown"| comp
  data -->|"BUSY blink, OUT, WIN, WOUT, WFOUND"| core
  core --> prefs
  core --> watch
  data -->|"hb"| beats
  reg -->|"rhb"| beats
  comp -->|"chb"| beats
  core -->|"corehb"| beats
  core -->|"failure sweep reads hb, rhb, chb"| beats
  comp -->|"Core watchdog reads corehb"| beats
  core -->|"legacy cdbg, dlog-gated"| rings
  data -->|"gap, err, legacy dbg"| rings
  reg -->|"err, legacy rdbg"| rings
  comp -->|"err"| rings
  comp -->|"menus and most formatted chat"| wearer
  core -->|"status, failure and help notices direct"| wearer
  data -->|"ready, adopt and resume notices direct"| wearer
  reg -->|"ready, List All and census refusals direct"| wearer
```

The two safety loops worth calling out:

- Core sweeps the three worker heartbeats (`hb`, `rhb`, `chb`); a stale one fails the power light to a red blink and prints a chat notice. Its legacy `cdbg` write is disabled when Companion boot clears `dlog`.
- The Companion watches Core the same way (`corehb`, stale after 120 seconds) because a dead Core cannot report itself. Whoever notices, the wearer sees the light.

## Core Script (r116) - settings, watch list, power light, language map

The Core owns every preference and the watch list, persists all of it to linkset data, and relays menu commands to the right worker. It publishes the language map at boot as one linkset-data key per language code. It still contains the legacy UPDCHK relay from r106, but the paired round-111 Companion and Data remove both endpoints, so that path is inert in the current set. Its legacy cdbg writer and dlog-gated Registrar debug reader also remain; Companion boot clears dlog, disabling those paths. It never touches the in-world dataserver. It lives in the root prim by necessity: clicks on the unscripted button prims fall through to the root prim, so the Core only receives them from there. It never writes the setup marker: the Companion owns it, and a Core overwrite after a Wipe re-armed the welcome on a later self-heal (r96 field report). Since r108 the heartbeat, stall watch and failure sweep run at 15 seconds rather than every timer pass; the gap record and power light stay on the 5 second timer, and the watchdog threshold is the named constant `HB_STALE`, mirrored in the Companion with a keep-in-sync comment.

```mermaid
flowchart TD
  boot["state_entry: load settings from linkset, place panel prims, broadcast UI_STATE, ask workers for SYNC"] --> idle["Idle: timer every 5 s, or 0.5 s while the light blinks"]
  idle -->|"touch: power button"| power["setPower: save pref, broadcast UI_STATE"]
  idle -->|"touch: other panel prims"| panel["help, ping sound, menu open"]
  idle -->|"owner chat command"| chatcmd["applyDefaultPlacement and confirmation"]
  idle -->|"UI_CMD from Companion"| uicmd["SYNC: push watch and settings mirrors, SCAN and CENSUS relayed, ADD with a UUID after Companion resolution, or REMOVE watch, WIPE, STATUS; legacy UPDCHK relay is inert in the current set"]
  uicmd --> watchedit["addWatch or removeWatchByIndex: save CSV to SMH.watch, broadcast LM_WATCH_LIST"]
  idle -->|"every pass"| hb["publish corehb heartbeat"]
  idle -->|"every pass"| sweep["checkFailures: hb, rhb, chb freshness"]
  sweep -->|"one stale"| fail["red failure blink and chat notice naming the script"]
  idle -->|"every pass"| light["lightTick: the power light vocabulary"]
  wipe["doWipe: delete every SMH key"] --> fresh["all scripts reboot into a clean HUD, welcome flow re-runs"]
```

The power light is a genuine state machine with a fixed priority: failure beats OFF, OFF beats busy.

```mermaid
stateDiagram-v2
  [*] --> On
  On --> Off : power off
  Off --> On : power on
  On --> Busy : a fetch starts, dim green blink
  Busy --> On : fetch done or 180 s safety stop
  Busy --> Slow : fetch over 30 s, yellow blink
  Slow --> On : fetch done
  On --> Fail : a heartbeat went stale, red with dark phase
  Off --> Fail : a heartbeat went stale
  Fail --> On : all heartbeats healthy again
```

Reseat recovery: `lastpt` records the panel position and the reseat command rebuilds the default placement. The Core publishes the owner-stable reseat channel to `SMH.resetchan` at boot, and Status Check prints it as the Reseat field; the menu Channel line is a different, per-boot random channel.

## Data Script (r116) - the detection engine

One timer, one sweep loop, no dataserver, no HTTP, and no dialog listener. Every 2 seconds it fetches the region agent list, applies its tracking cap to that returned list, filters the capped list to scope, and diffs it against what it already knows. The cap therefore applies before Area filtering in Parcel, Region, and Radius scope. It degrades honestly: a memory-guard ladder narrows the tracking cap in busy regions instead of crashing. Round 111 removed the nearest-avatar Watch+ picker and the manual update check, including their globals, listener, timer expiry paths, and memory-reply collector. The direct UUID add action stays in the Companion; round 112 labels its button Watch+. Round 113 corrects comments and the build stamp only. Round 114 advances the draft build only. Round 115 advances the draft build again with no worker behavior change. Round 116 advances the build only; detection is unchanged. Its legacy dbg writer also remains but is disabled when Companion boot clears dlog. Since r108 the heartbeat write is throttled to 15 seconds; the 2 second sweep itself is unchanged. Since r110 `state_entry` seeds `gParcelId` from the current parcel, so a fresh owner or rewear cannot run a second adopt census when the first parcel check would otherwise see a null ID. A genuine later parcel change still re-adopts and runs one census.

```mermaid
flowchart TD
  boot["state_entry: seed parcel ID, ask SYNC, start 2 s timer"] --> loop["Timer every 2 s"]
  loop --> agents["llGetAgentList region-wide"]
  agents --> scope["tracking cap, then scope filter: parcel, radius, or region"]
  scope --> tight["memory tight: cap ladder narrows, N MEMPAUSE note, timer drops to 10 s"]
  tight --> loop
  scope --> wd["watch diff against watch mirror"]
  wd -->|"watched person enters"| win["WIN or WFOUND event"]
  wd -->|"watched person leaves"| wout["WOUT event"]
  scope --> diff["arrival diff against the known pad"]
  diff -->|"new in scope"| look["LOOK key to the Registrar"]
  diff -->|"gone"| out["OUT event to Core"]
  scope -->|"first pass in a new region or parcel"| census["CENSUS A to the Registrar, adopt notice and summary"]
  loop --> dilate["dilation watch: D low or D ok note"]
  loop --> hbpass["publish hb heartbeat, record gap diagnostics"]
  agents --> corrupt["empty attached list: drop the pass without a ring entry"]
```

Everything above flows out as events and notes; the Registrar does the actual account lookups, so a slow dataserver never stalls detection. Data still answers LM_MEM_ASK for Status Check, but no longer collects LM_MEM_TELL replies for an update comparison.

## Registrar Script (r116) - lookups, listings, census

The fourth script exists for one reason: listing memory. Every arrival and account-data pipeline lives here against a nearly empty 64 KB Mono budget, so a listing collision can no longer kill detection. The Companion owns the separate one-shot Watch+ name query. All of its row-pipeline request kinds share one pipeline with memory guards priced against live population with reserves anchored to the boot floor. The adopt census parks while the arrival pipeline is busy and the timer starts it once the pipeline drains; since r105 even the region list build is guarded - the census refuses to build its list unless roughly 150 bytes per present agent plus the boot reserve are free, because r104 collided 20 seconds after boot building an unguarded list, and a manual Summary says so in chat when it refuses. Born dates are cached in linkset data, one key per avatar seen: a known person costs no born ask on arrival or census, a census over known people lands instantly, and the cache family is pool-bounded and cleared by Wipe. Every internal cap is priced against the same floor - arrival rows at 400 bytes each with a minimum of 1, request-table rows at 160 bytes - so a thin boot degrades arrivals to honest partial entries instead of colliding. The Watch+ picker moved out in r105 and the manual update check followed in r106 (both to Data), and round 111 removed both from Data; a helper-extraction diet tried in r103 was reverted in r104 when the field floor showed Mono's per-function overhead costs more than the dedupe saves. Since r108 the housekeeping timer is adaptive: 2 seconds while a listing, census or pipeline is in flight and 10 seconds idle, waking to the fast cadence the moment a link message arrives. Only the idle-to-fast transition resets the timer, so a message flood cannot starve housekeeping, and the heartbeat write is throttled to 10 seconds. Its legacy AE census emission and dlog-gated debug writer remain; the paired Companion clears dlog and has no AE handler. Round 113 corrects the scan-wave comment and build stamp only. Round 114 advances the draft build only. Round 115 advances the draft build again with no worker behavior change. Round 116 advances the build only; account lookups and memory gates are unchanged.

```mermaid
flowchart TD
  req["Requests: LOOK from Data, SCAN and CENSUS from Core"]
  req --> guard{"memory guards: census list needs population x 150 + boot reserve before it builds, then fit-cap, ask budget, boot-priced caps"}
  guard -->|"refused"| refuse["honest refusal: too-busy dialog or trimmed count, RREFUSE in ring"]
  guard -->|"passes"| ask["askAgent rows: born and pay queries to the dataserver"]
  ask --> pend["gPending rows, each with an expiry"]
  pend --> reply["dataserver replies"]
  reply --> entry["sendEntry by row kind"]
  entry --> kindA["A: finished arrival row to Core"]
  entry --> kindS["S: List All buffer, flushed to chat every 10 lines or 900 bytes"]
  entry --> kindX["X: census counters, then one C summary to the Companion"]
```

List All fetches Second Life's region list, caps that input at 100, filters to scope, and trims output to 20. Account-data requests then run in waves of 3. The initial region list can therefore hold up to 100 keys; the wave pipeline limits pending account lookups, not that initial list. Summary samples at most 60 region-list entries before scope filtering. The census counts new accounts, scripted agents, and watched people in one summary line, with born-date asks budgeted against free memory; partial checks are labeled.

Self-heal: at a quiescent moment with free memory halved against this boot's floor, the Registrar gcNudges, re-reads, logs a `selfheal` ring entry, stamps `SMH.rheal`, and resets itself - at most once per 600 s, and the stamp is read back at boot so the limit survives the reset it gates. The gates: no scan wave (`gScanCount`), no census (`gCensusLeft`), no buffered listing lines (`gScanLines`), no pending rows (`gPending`). The 600 s rate-limit timestamp lives in linkset data because a plain global re-arms on every reset - the r94 field log caught looped resets 2 s apart despite the r91 limit.

```mermaid
stateDiagram-v2
  [*] --> Boot
  Boot --> Work : SYNC asked, mirrors back within one pass
  Work --> SelfHeal : free memory halved against this boot's floor and all gates quiet
  SelfHeal --> Boot : llResetScript, at most once per 600 s, stamp read back at boot
```

## Companion Script (r116) - menus, dialogs, most formatted output

The Companion owns menus, dialogs, and most formatted chat output. Core, Data, and Registrar print some ready lines and notices directly, and Registrar prints List All directly. The Companion owns the menu tree, welcome flow, Watch+ UUID, legacy-name, and username entry, Watch List, Status Check, Core watchdog, and self-heal. Round 111 removed the encounter log, Dump/Debug Log reader and toggle, update verdicts, and Watch+ handshake. Round 112 renamed the direct UUID add button from Manual Add to Watch+ and updated its listener; the text box and ADD protocol are unchanged. Round 113 removes stale Trace wording from Status Check and corrects the header. Round 114 removes the Debug submenu: Settings > Status Check now invokes the existing report directly. Round 115 preserves that direct path, changes the report labels, and cleans legacy boot canaries from the error ring. Round 116 keeps UUID input direct and resolves legacy names and usernames with one asynchronous `llRequestUserKey` request. The existing timer expires it after 30 seconds, late answers are ignored, and self-heal cannot run while it is pending. Display names are not resolved. Only the resolved UUID crosses the existing ADD wire. Watch- sets a refresh flag when REM is sent and rebuilds its dialog from the next LM_WATCH_LIST broadcast, rather than reopening immediately with the stale mirror. The main menu is Summary, List All, Watch+, Watch-, Watch List, Status, Settings. The welcome dialog expires after 60 seconds: an ignored welcome no longer blocks the self-heal gate. A garbage-collection nudge precedes every low-memory and self-heal reading. Each boot stores free memory in `gBootFree` for the relative gates. Round 115 stops routine boot canaries from entering the error ring and deletes legacy Companion CBOOT entries at boot. Status Check labels memory lines `Memory:`, diagnostic ring entries `Diagnostic:`, and freeze notes `History:`. Since r109 `gcNudge` is defined above `default` with the other helpers; r108 placed it inside the state and failed to compile. Boot also clears the legacy `SMH.dlog` enable flag, disabling the legacy worker debug writers and the Core's old debug reader.

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Welcome : first boot or after Wipe, setup key gone
  Welcome --> Idle : setup finished, setup key written
  Idle --> Main : menu button touched
  Main --> Settings
  Settings --> Area
  Area --> Radius
  Radius --> Area : Back
  Area --> Settings : Back
  Settings --> ChatOut : Status Check
  Settings --> ConfirmWipe : Wipe
  ConfirmWipe --> Settings : Cancel or confirm
  Settings --> Main : Back
  Main --> Remove : Watch-, pages of six names
  Remove --> Main : Back
  Main --> Typing : Watch+ UUID/name or custom radius, gMode set
  Typing --> Idle : UUID submitted, input expired, or radius submitted
  Typing --> NameLookup : legacy name or username submitted
  NameLookup --> Idle : resolved, not found, or timed out
  Main --> ChatOut : Summary, Watch List, Status and List All requests
```

Alongside the menu tree, the timer runs four standing jobs:

- Watch+ name timeout: one `llRequestUserKey` request can be pending. The existing 5 second timer clears it at the 30 second deadline, and a late answer is ignored. The query handle, input, and deadline are Companion globals only, never persisted; a reset cancels the lookup. Self-heal is blocked while the query is pending.

- Core watchdog: `corehb` over `HB_STALE` (120 seconds) stale means Core is dead or hung, so the Companion takes the power light and blinks red itself, with a `corewatch` ring entry. Since r108 the watchdog reads on a 15 second cadence rather than every timer pass.
- Low-water self-report: below 2,500 free AND after a drop of more than 25% from the boot reading (`cf * 4 < gBootFree * 3`), throttled to once per 30 minutes. The reading is taken after a garbage-collection nudge. A fresh boot cannot trip the relative test.
- Self-heal: below 2,000 free AND below half the boot reading (`cf * 2 < gBootFree`) at a quiescent moment (no typed-input mode, no pending Watch+ name lookup, no welcome flow active or scheduled, no live Core watchdog) it writes a `selfheal` ring entry and resets itself, at most once per 600 s. The stamp lives in `SMH.cheal` and is read back at boot, so the limit survives the reset it gates. The relative gate prevents a fresh-boot reset while the absolute cap remains.

The text valve decodes worker codes into owner chat: `A` arrivals, `L` departures, `W` watch in/out, `C` census summaries, `D` region slowdown, and `N` system notes. Legacy `AE`, `NR`, and `UPD` payloads have no current handler. Watch List prints clickable name links without the duplicate UUID and flushes before a batch would exceed 900 bytes.

## One Arrival, End To End

The busiest path in the HUD: a stranger walks into scope.

```mermaid
sequenceDiagram
  participant R as Region
  participant D as Data
  participant G as Registrar
  participant S as Dataserver
  participant C as Core
  participant M as Companion
  participant W as Wearer
  R ->> D: avatar appears, seen on the 2 s sweep
  D ->> D: scope filter, watch diff, arrival diff
  D ->> G: LOOK key
  G ->> S: born date and payment queries
  S -->> G: answers
  G ->> G: read the lang.code key if not cached, one small key per code published by Core
  G ->> C: finished arrival row
  C ->> C: flags, ping sound if flagged, distance snapshot
  C ->> M: A, scope, name, age, pay, language, flags, distance
  M ->> W: the arrival line in chat
```

Variations on this path: a watched arrival also fires a `WFOUND` or `WIN` event with the alert ping when enabled; arriving in a new region or parcel also triggers the adopt census on the first detection pass, which comes back as the one-line ARRIVAL SUMMARY; a scripted agent is marked in the arrival line and census count; and a sim running slow adds the short `D` slowdown line. No encounter history is written.

## Reference: The Bus

Link messages (all scripts, `LINK_SET` broadcast, each script matches only its own literals):

| Channel | Who sends | Carries |
|---|---|---|
| LM_UI_CMD 19030 | Companion to Core | menu actions: SYNC, SCAN, CENSUS, ADD with a UUID after any name resolution, REMOVE, WIPE, STATUS |
| LM_UI_STATE 19029 | Core to all | enabled, scope, range mirror |
| LM_WATCH_LIST 19031 | Core to all | watch list CSV mirror |
| LM_SWEEP_ASK 19034 | mixed | REBASE from Core to Data and Registrar; RESET, LOOK and CENSUS A from Data to Registrar; SCAN and CENSUS from Core to Registrar. The legacy Core UPDCHK relay is inert in the current set |
| LM_SAY 19027 | workers to Companion | text-valve codes: A, L, W, C, D, N. Legacy AE, NR and UPD payloads have no current Companion handler |
| LM_EVENT 19035 | Data to Core, Companion | OUT, BUSY, WIN, WOUT, WFOUND |
| LM_LANG_ASK / TELL 19024 / 19025 | Core to Companion and back | boot liveness ping: Core asks, Companion answers ping=ok |
| LM_DATA_ASK / TELL 19032 / 19033 | Core to Data and back | ping handshake |
| LM_MEM_ASK / TELL 19036 / 19037 | any script | Status Check line: name, free bytes, build; the Companion prints the replies |

Linkset data keys (`SMH.*`), the only durable state:

| Key | Owner | Holds |
|---|---|---|
| owner, enabled, scope, range, ping | Core | settings, written on every change |
| watch | Core | watch list CSV |
| lastpt | Core | panel position; the reseat command rebuilds from it |
| resetchan | Core | the owner-stable reseat channel, printed by Status Check |
| bd.* | Registrar | born-date cache, one key per avatar seen; pool-bounded, Wipe clears the family |
| setup | Companion | welcome done marker, deleted by Wipe |
| cap | Data | tracking cap, read for busy-context lines |
| corehb, hb, rhb, chb | each script | liveness heartbeats at 15 s (Registrar 10 s) since r108; the failure sweep and watchdog read them, stale threshold `HB_STALE` = 120 s mirrored in Core and Companion |
| gap, coregap, starve | Core, Data | freeze and starvation diagnostics |
| dlog, cdbg, rdbg, dbg | Core, Data, Registrar | legacy debug rings and enable flag; Companion boot clears dlog, disabling these writers and the Core's old reader; no Companion debug menu remains |
| err0 to err9, errNext | Data, Registrar, Companion | genuine error ring, ten slots, printed by Status Check; routine Companion boot canaries are excluded since r115 and legacy CBOOT entries are deleted at Companion boot |
| enc, encNext, encdays | legacy Companion | old encounter keys; r111 does not read or write them |
| lang.* (38 keys) | Core | one key per language code, its full display name; the Registrar caches what it reads |

### Watchdog ownership (r108)

Core's failure sweep watches Data (`hb`), the Registrar (`rhb`) and the Companion (`chb`); Core also runs a Data stall watch on `hb`. The Companion watches Core (`corehb`), the only position from which a dead Core can be reported. All thresholds are `HB_STALE` = 120 seconds, one named constant mirrored in Core and Companion with keep-in-sync comments. Worst-case notice latency is about 135 seconds plus sweep granularity, against roughly 125 before r108.

<!-- ARCHITECTURE.md mirrors the awareness-hud-architecture canvas. Update this file when script rounds or flows change. -->
