# Opossum Labs Awareness HUD - Script Architecture

Four scripts, one logical object. Each script lives in the LSL `default` state only, so the "states" below are conceptual: each script is a set of event handlers (timer, listen, touch, link_message, dataserver) sharing globals, plus a shared memory bus. Everything durable lives in linkset data under the `SMH.*` prefix, so any script can reset without losing settings, the watch list, logs, or encounters.

Current rounds: Core 108 (build 122326108), Data 110 (122526110), Registrar 108 (122326108), Companion 109 (122326109), all v1.1.

## The Big Picture

The Core holds configuration and drives the power light. The Data Script is the detection engine and serves the Watch+ picker and the manual update check. The Registrar does every account-data fetch (the memory-heavy work) and all listings. The Companion is the only script that talks to the wearer: menus, dialogs, and every chat line.

```mermaid
flowchart TB
  wearer["Wearer: touch, menus, typed text, chat"]
  region["Region: agent list, dilation"]
  ds["Dataserver: born dates, payment status"]
  repo["Repo: the VERSION file"]
  core["Core r108: settings, watch list, persistence, power light, failure sweep"]
  data["Data r110: detection engine, sweeps, watch alerts, Watch+ picker, update check"]
  reg["Registrar r108: arrival lookups, List All, census"]
  comp["Companion r109: menus, dialogs, every chat line, encounters"]
  subgraph lsd["Linkset data bus, SMH. prefix"]
    prefs["settings: owner, enabled, scope, range, ping, lastpt, cap"]
    watch["watch list CSV"]
    beats["heartbeats: corehb, hb, rhb, chb"]
    rings["rings: dlog, err, enc, gap, starve"]
  end
  wearer -->|"panel button touches"| core
  wearer -->|"menu clicks, typed UUID or radius"| comp
  comp -->|"UI_CMD: power, scope, watch edits, SCAN, CENSUS, WIPE, SYNC"| core
  core -->|"UI_STATE broadcast: enabled, scope, range"| data
  core -->|"UI_STATE + watch CSV"| reg
  core -->|"UI_STATE"| comp
  region -->|"llGetAgentList every 2 s"| data
  data -->|"LOOK key for each new arrival"| reg
  data -->|"CENSUS A on region adopt"| reg
  core -->|"SCAN and CENSUS relay"| reg
  comp -->|"NEAR, the Watch+ ask"| data
  reg -->|"born and pay queries"| ds
  data -->|"update check fetch"| repo
  reg <-->|"language ask and answer"| comp
  reg -->|"finished arrival row"| core
  core -->|"A: the arrival line"| comp
  reg -->|"C census"| comp
  data -->|"NR handshake"| comp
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
  data -->|"gap, err"| rings
  reg -->|"rdbg, err"| rings
  comp -->|"enc encounters, err"| rings
  comp -->|"chat lines"| wearer
  reg -->|"List All lines direct"| wearer
```

The two safety loops worth calling out:

- Core sweeps the three worker heartbeats (`hb`, `rhb`, `chb`); a stale one fails the power light to a red blink and writes a failure ring entry.
- The Companion watches Core the same way (`corehb`, stale after 120 seconds) because a dead Core cannot report itself. Whoever notices, the wearer sees the light.

## Core Script (r108) - settings, watch list, power light, language map

The Core owns every preference and the watch list, persists all of it to linkset data, and relays menu commands to the right worker. It publishes the language map at boot as one linkset-data key per language code. It relays the update check to the Data Script on LM_SWEEP_ASK: r105 hosted the check here and the Core booted at 432 bytes free under it, so r106 returned the Core to its r102 body. It never touches the in-world dataserver. It lives in the root prim by necessity: clicks on the unscripted button prims fall through to the root prim, so the Core only receives them from there. It never writes the setup marker: the Companion owns it, and a Core overwrite after a Wipe re-armed the welcome on a later self-heal (r96 field report). Since r108 the heartbeat, stall watch and failure sweep run at 15 seconds rather than every timer pass; the gap record and power light stay on the 5 second timer, and the watchdog threshold is the named constant `HB_STALE`, mirrored in the Companion with a keep-in-sync comment.

```mermaid
flowchart TD
  boot["state_entry: load settings from linkset, place panel prims, broadcast UI_STATE, ask workers for SYNC"] --> idle["Idle: timer every 5 s, or 0.5 s while the light blinks"]
  idle -->|"touch: power button"| power["setPower: save pref, broadcast UI_STATE"]
  idle -->|"touch: other panel prims"| panel["scope, ping sound, reseat hint"]
  idle -->|"owner chat command"| chatcmd["handleCmd: reseat and friends"]
  idle -->|"UI_CMD from Companion"| uicmd["SYNC: push watch and settings mirrors, SCAN, CENSUS and UPDCHK relayed to the workers, ADD or REMOVE watch, WIPE, STATUS"]
  uicmd --> watchedit["addWatch or removeWatchByIndex: save CSV to SMH.watch, broadcast LM_WATCH_LIST"]
  idle -->|"every pass"| hb["publish corehb heartbeat"]
  idle -->|"every pass"| sweep["checkFailures: hb, rhb, chb freshness"]
  sweep -->|"one stale"| fail["red failure blink, ring entry naming the script"]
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

## Data Script (r110) - the detection engine, the Watch+ picker, the update check

One timer, one sweep loop, no dataserver. Every 2 seconds it fetches the region agent list, filters it to scope, and diffs it against what it already knows. It degrades honestly: a memory-guard ladder narrows the tracking cap in busy regions instead of crashing. Since r105 it also serves the Watch+ picker: the nearest-people dialog, Manual Add, and the paste-a-key box run here on the script with the most headroom, on the picker's own random channel. Since r106 it runs the manual update check too, fetching the repo VERSION file over HTTP and collecting the other three scripts' memory TELLs, because the check costs about 6 K of Mono bytecode wherever it lives and only this script boots deep enough to shrug at it. Since r108 the heartbeat write is throttled to 15 seconds; the 2 second sweep itself is unchanged. Since r110 `state_entry` seeds `gParcelId` from the current parcel, so a fresh owner or rewear cannot run a second adopt census when the first parcel check would otherwise see a null ID. A genuine later parcel change still re-adopts and runs one census.

```mermaid
flowchart TD
  boot["state_entry: seed parcel ID, ask SYNC, start 2 s timer"] --> loop["Timer every 2 s"]
  loop --> agents["llGetAgentList region-wide"]
  agents --> scope["scope filter: parcel, radius, or region, plus tracking-cap ladder"]
  scope --> tight["memory tight: cap ladder narrows, N MEMPAUSE note, timer drops to 10 s"]
  tight --> loop
  scope --> wd["watch diff against watch mirror"]
  wd -->|"watched person enters"| win["WIN or WFOUND event"]
  wd -->|"watched person leaves"| wout["WOUT event"]
  scope --> diff["arrival diff against the known pad"]
  diff -->|"new in scope"| look["LOOK key to the Registrar"]
  diff -->|"gone"| out["OUT event to Core"]
  diff -->|"first pass in a new region or parcel"| census["CENSUS A to the Registrar, silent adopt"]
  loop -->|"NEAR ask from Companion"| pick["Watch+ dialog: top-10 nearest, Manual Add, own channel"]
  loop -->|"UPDCHK relay from Core"| upd["update check: HTTP fetch, collect memory TELLs, verdict to the Companion"]
  loop --> dilate["dilation watch: D low or D ok note"]
  loop --> hbpass["publish hb heartbeat, record gap diagnostics"]
  agents --> corrupt["corrupt or empty list: drop the pass, ring entry"]
```

The Watch+ picker keeps the round-85 discipline in its new home: its state is the one thing that could wedge a script's recovery, so it expires.

```mermaid
stateDiagram-v2
  [*] --> NoPick
  NoPick --> PickOpen : NEAR accepted, top-10 nearest, dialog on its own channel, gPickDue set
  PickOpen --> PickOpen : pick made, ADD sent, dialog re-shown, deadline refreshed
  PickOpen --> ManualAdd : Manual Add box opens, deadline refreshed
  ManualAdd --> PickOpen : UUID submitted
  PickOpen --> NoPick : Back, or 120 s with no response
  ManualAdd --> NoPick : Back, or 120 s with no response
```

Everything above flows out as events and notes; the Registrar does the actual account lookups, so a slow dataserver never stalls detection.

## Registrar Script (r108) - lookups, listings, census

The fourth script exists for one reason: listing memory. Every dataserver pipeline lives here against a nearly empty 64 KB Mono budget, so a listing collision can no longer kill detection. All of its row-pipeline request kinds share one pipeline with memory guards priced against live population with reserves anchored to the boot floor. The adopt census parks while the arrival pipeline is busy and the timer starts it once the pipeline drains; since r105 even the region list build is guarded - the census refuses to build its list unless roughly 150 bytes per present agent plus the boot reserve are free, because r104 collided 20 seconds after boot building an unguarded list, and a manual Summary says so in chat when it refuses. Born dates are cached in linkset data, one key per avatar seen: a known person costs no born ask on arrival or census, a census over known people lands instantly, and the cache family is pool-bounded and cleared by Wipe. Every internal cap is priced against the same floor - arrival rows at 400 bytes each with a minimum of 1, request-table rows at 160 bytes - so a thin boot degrades arrivals to honest partial entries instead of colliding. The Watch+ picker moved out in r105 and the manual update check followed in r106 (both to Data); a helper-extraction diet tried in r103 was reverted in r104 when the field floor showed Mono's per-function overhead costs more than the dedupe saves. Since r108 the housekeeping timer is adaptive: 2 seconds while a listing, census or pipeline is in flight and 10 seconds idle, waking to the fast cadence the moment a link message arrives. Only the idle-to-fast transition resets the timer, so a message flood cannot starve housekeeping, and the heartbeat write is throttled to 10 seconds.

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

List All runs in capped waves so the heap never holds the whole region at once. The census counts new accounts, scripted agents, and watched people in one summary line, with born-date asks budgeted against free memory.

Self-heal: at a quiescent moment with free memory halved against this boot's floor, the Registrar gcNudges, re-reads, logs a `selfheal` ring entry, stamps `SMH.rheal`, and resets itself - at most once per 600 s, and the stamp is read back at boot so the limit survives the reset it gates. The gates: no scan wave (`gScanCount`), no census (`gCensusLeft`), no buffered listing lines (`gScanLines`), no pending rows (`gPending`). The 600 s rate-limit timestamp lives in linkset data because a plain global re-arms on every reset - the r94 field log caught looped resets 2 s apart despite the r91 limit.

```mermaid
stateDiagram-v2
  [*] --> Boot
  Boot --> Work : SYNC asked, mirrors back within one pass
  Work --> SelfHeal : free memory halved against this boot's floor and all gates quiet
  SelfHeal --> Boot : llResetScript, at most once per 600 s, stamp read back at boot
```

## Companion Script (r109) - menus, dialogs, the text valve

Every word the wearer reads comes from here, including the system notes whose full text is far too big to keep in the workers. It owns the menu tree, the welcome flow, the encounter log, the update verdicts, and the self-heals. The welcome dialog expires after 60 seconds: an ignored welcome no longer blocks the self-heal gate. Since r107 the encounter-log dedup scans backwards from the newest slot and stops at the first entry older than 24 hours (the ring is chronological, so the answer is identical to the old 50-slot scan at a fraction of the reads), a garbage-collection nudge precedes every low-memory and self-heal reading, and each boot records its free memory as a CBOOT ring entry. Since r109 `gcNudge` is defined above `default` with the other helpers; r108 placed it inside the state and failed to compile.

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
  Settings --> Diagnostics
  Diagnostics --> Settings : Back
  Settings --> UpdChk : Update
  UpdChk --> Settings : verdict said in chat
  Settings --> ConfirmWipe : Wipe
  ConfirmWipe --> Settings : Cancel or confirm
  Settings --> Main : Back
  Main --> WatchWait : Watch+, NEAR sent, 10 s safety net armed
  WatchWait --> Main : Data dialog takes over, NR ok stands the net down
  Main --> Remove : Watch-, pages of six names
  Remove --> Main : Back
  Main --> Typing : Manual Add UUID or custom radius, gMode set
  Typing --> Idle : submitted or expired
  Main --> ChatOut : Summary, List All, Watch List, Encounters, Status fire their requests and print
```

Alongside the menu tree, the timer runs three standing jobs:

- Core watchdog: `corehb` over `HB_STALE` (120 seconds) stale means Core is dead or hung, so the Companion takes the power light and blinks red itself, with a `corewatch` ring entry. Since r108 the watchdog reads on a 15 second cadence rather than every timer pass.
- Low-water self-report: below 2,500 free AND after a drop of more than 25% from the CBOOT reading (`cf * 4 < gBootFree * 3`), throttled to once per 30 minutes. The reading is taken after a garbage-collection nudge. Since r109 a fresh boot cannot trip the relative test.
- Self-heal: below 2,000 free AND below half the CBOOT reading (`cf * 2 < gBootFree`) at a quiescent moment (no typed-input mode, no pending Watch+ safety net, no welcome flow active or scheduled, no live Core watchdog) it writes a `selfheal` ring entry and resets itself, at most once per 600 s. The stamp lives in `SMH.cheal` and is read back at boot, so the limit survives the reset it gates. Since r109 the relative gate prevents a fresh-boot reset while the absolute cap remains.

The text valve decodes worker codes into owner chat: `A` arrivals, `L` departures, `W` watch in/out, `AE` scripted-agent encounters, `C` census summaries, `D` region slowdown, `N` system notes, `NR` the Watch+ handshake.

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
  M ->> M: encounter logged to SMH enc
```

Variations on this path: a watched arrival also fires a `WFOUND` or `WIN` event with the alert ping; the first arrival in a new region also triggers the adopt census, which comes back as the one-line ARRIVAL SUMMARY; a scripted agent is named in an `AE` encounter; and a sim running slow adds the short `D` slowdown line.

## Reference: The Bus

Link messages (all scripts, `LINK_SET` broadcast, each script matches only its own literals):

| Channel | Who sends | Carries |
|---|---|---|
| LM_UI_CMD 19030 | Companion to Core | menu actions: SYNC, SCAN, CENSUS, ADD, REMOVE, WIPE, STATUS, UPDCHK (relayed onward to Data) |
| LM_UI_STATE 19029 | Core to all | enabled, scope, range mirror |
| LM_WATCH_LIST 19031 | Core to all | watch list CSV mirror |
| LM_SWEEP_ASK 19034 | mixed | NEAR and UPDCHK to Data (UPDCHK relayed by Core), REBASE answered by Data, SCAN and CENSUS from Core and LOOK and CENSUS A from Data to the Registrar |
| LM_SAY 19027 | workers to Companion | text-valve codes: A, L, W, AE, C, D, N, NR |
| LM_EVENT 19035 | Data to Core, Companion | OUT, BUSY, WIN, WOUT, WFOUND |
| LM_LANG_ASK / TELL 19024 / 19025 | Core to Companion and back | boot liveness ping: Core asks, Companion answers ping=ok |
| LM_DATA_ASK / TELL 19032 / 19033 | Core to Data and back | ping handshake |
| LM_MEM_ASK / TELL 19036 / 19037 | any script | Debug line: name, free bytes, build; the update check seeds the Data Script's own entry and counts the other three TELLs, waiting up to 10 s for dropped ones |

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
| dlog, cdbg, rdbg, dbg | each script | debug ring entries |
| err0 to err9, errNext | Data, Registrar, Companion | error ring, ten slots |
| enc, encdays | Companion | encounter log and retention |
| lang.* (38 keys) | Core | one key per language code, its full display name; the Registrar caches what it reads |

### Watchdog ownership (r108)

Core's failure sweep watches Data (`hb`), the Registrar (`rhb`) and the Companion (`chb`); Core also runs a Data stall watch on `hb`. The Companion watches Core (`corehb`), the only position from which a dead Core can be reported. All thresholds are `HB_STALE` = 120 seconds, one named constant mirrored in Core and Companion with keep-in-sync comments. Worst-case notice latency is about 135 seconds plus sweep granularity, against roughly 125 before r108.

<!-- ARCHITECTURE.md mirrors the awareness-hud-architecture canvas. Update this file when script rounds or flows change. -->
