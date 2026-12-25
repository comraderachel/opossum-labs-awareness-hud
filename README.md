# Opossum Labs Awareness HUD

A Second Life heads-up display that keeps an eye on who is around you: it
announces arrivals with account age, payment status and viewer language,
watches for scripted agents region-wide, and alerts the moment a watched
avatar appears. Everything runs inside the HUD - linkset data and script
memory only. No backend and no HTTP requests; account details come from
Second Life's own dataserver.

- Arrival announcements with age, payment status, language and flags
- Watch list with region-wide enter/leave alerts and a sound ping
- Scripted-agent detection and census counting
- List All, direct Watch+ by UUID, region census summary
- Parcel / radius / region scope, power button, in-world help notecard
- Self-monitoring: heartbeats, failure sweep, self-healing memory resets
- Status Check memory and build report; compare builds with VERSION

## The four scripts

| File | Role | Build |
|---|---|---|
| `CoreScript.lsl` | Settings, watch list, panel buttons, power light, persistence, failure sweep, language map | 122326108 |
| `DataScript.lsl` | Detection engine: arrivals, sweeps, watch alerts, region slowdown watch | 122526111 |
| `RegistrarScript.lsl` | Arrival lookups, List All, census, self-heal | 122326108 |
| `CompanionScript.lsl` | Menus, dialogs, all chat output, Watch+, Core watchdog, self-heal | 122526112 |
| `HelpNotecard.txt` | In-world help notecard | v1.1 |

Current patch: Companion 122526112 renames the direct UUID add button
Watch+ to pair with Watch-. Data 122526111, Core 122326108, and Registrar
122326108 are unchanged. Round-111 units paste Companion 112 alone and
replace the help notecard. Units on round 110 or earlier paste Data 111
and Companion 112 together; do not paste either one alone for that
upgrade. New builds paste all four scripts from the table above. The
first round-111 field boot measured Data at 31,372 free and Companion at
16,110 free; settled Status Check and the full field battery remain.

ARCHITECTURE.md has per-script state and data-flow diagrams (Mermaid
renders on GitHub).

## Quick start

1. Rez or wear the HUD object. Keep the Core Script in the root prim -
   clicks on the unscripted button prims fall through to the root, so
   the Core only receives them from there. The other three scripts may
   live in any prim of the linkset; the Core rebuilds its default panel
   placement on boot.
2. Create a new script in the object, paste one file into it, save, and
   repeat for all four scripts. For an update, round-111 units paste only
   CompanionScript.lsl build 122526112. Units on round 110 or earlier paste
   DataScript.lsl build 122526111 and CompanionScript.lsl build 122526112
   together. Settings > Debug > Status Check prints each script's build
   number and free memory. Compare the builds with VERSION to confirm what
   is running.
3. Create a notecard, paste the help notecard text, and name it exactly
   `Awareness Hud Help` (the Core looks for this name).
4. Wear the HUD. The first-time welcome flow walks you through the rest.

Comments in these files are deliberately short: each header carries
the repository address, and the why behind each design lives here and
in ARCHITECTURE.md, not in the code. Someone reading a script inside
Second Life cannot open the markdown pages, so the code comments
stand on their own.

## Design guide: making your own HUD from this code

The scripts find their buttons by prim name, so the look of the HUD is
entirely yours. This section is the physical contract: what the object
must contain, a step-by-step build with the Second Life edit tool, and
what you can change freely.

### What the HUD expects from the object

A linkset with one prim acting as the panel body. Make it the root
prim and name it `Avatar Awareness HUD`: the root prim's name becomes
the object's name when you take it into inventory.

Four button prims linked into that linkset, each named exactly
(case-sensitive): `Power Button`, `Help Button`, `Sound Button`,
`Menu Button`. Give each name to exactly one prim. The Core looks the
buttons up by name at boot, so if you rename a prim later, reset the
Core Script to make it pick the new name up.

Missing buttons degrade, they do not break:

- With no `Power Button` prim, the root prim acts as the power button.
- A missing Help or Sound prim just leaves that one click inert; both
  features stay reachable from the menu.
- With no `Menu Button` prim there is no way to open the dialogs at
  all, so every build needs one.
- Prims with other names never respond to clicks. Add as many
  decorative prims as you like, and never reuse the four button names
  on them.

The object's contents (the Core Script must sit in the root prim -
clicks on the unscripted button prims fall through to the root; the
other three scripts may sit in any prim of the linkset; they talk
over link messages):

- The four scripts, each pasted into its own new script and saved.
  Current viewers compile LSL as Mono by default, which is what these
  scripts require.
- A notecard named exactly `Awareness Hud Help`: the Help button's
  target. If it is missing, the HUD says so in chat instead of
  breaking.
- Optional: a sound named `notification` for the watch ping. Without it
  the HUD works, just silently.

Design around one scripted behavior: the Core recolors the Power
Button and the Sound Button itself - all sides, green for healthy or
enabled, red for off or a failure, amber when memory caps narrow, and
blinking while busy or failing. Give those two prims plain faces you
are happy to see tinted. Textures, labels, shapes, sizes, positions
and prim count are all yours.

### Building the HUD with the edit tool

1. Rez a prim and shape it as your panel. Name it
   `Avatar Awareness HUD`. This will be the root.
2. Rez four button prims. Name them exactly `Power Button`,
   `Help Button`, `Sound Button` and `Menu Button`.
3. Arrange them however you like. A simple starting point is a 2x2
   grid on the panel face: each button's center sits a quarter of the
   panel's size in from the panel's edge on each axis. Nothing about
   position or layout is scripted.
4. Select the four buttons first and the panel last, then press
   Ctrl+L to link. The last prim selected is the root, so the panel
   must be selected last.
5. Open the edit window's Contents tab and add the four scripts
   (New Script, paste one file, save, repeat), the
   `Awareness Hud Help` notecard, and the `notification` sound if you
   want pings.
6. Take the object into inventory, then wear it on any HUD position.
   On its first wear it seats itself on screen (designed and tested
   on the top right; other HUD positions get a sensible seat too).
   After that you can drag it anywhere and it stays where you put it.
   If it ever ends up off screen, the help notecard's troubleshooting
   section documents the reseat command that brings it back; Status
   Check prints the reseat channel.
7. Press the Menu Button and run Status Check: it prints all four
   build numbers, which should match the builds table above.

### Changing the fixed names

The names are constants at the top of the Core Script:
`BUTTON_POWER`, `BUTTON_HELP`, `BUTTON_SOUND`, `BUTTON_MENU`,
`HELP_CARD` and `PING_SOUND`. Edit them there if you want different
names, and keep each button name unique in the linkset. Everything
else about the design - shapes, sizes, colors, textures, layout,
prim count - needs no script changes at all.

### Why the four scripts are shaped this way

If you fork this, keep the architecture unless you have a reason not to.
It exists because of how Second Life's scripting runtime works.

One job, one script, one heap. Every LSL script gets its own ~64 KB Mono
heap, and a HUD that mixes detection, listings and menus in one script
will hit Stack-Heap Collisions under load. The split here is by
volatility: the detection loop (Data Script) must never share a heap
with burst-heavy listing work (Registrar), and neither may share one
with the UI (Companion). A crash in one script cannot take down the
core function.

All durable state lives in linkset data. The `SMH.*` keys hold every
setting, the watch list, and the diagnostic rings, so any script can
be reset at any time without losing settings or watch entries. This is what makes the
self-heal resets safe: a worn-down script resets itself at a quiet
moment and reads its state back from the bus on boot.

One script owns the user's eyes. The Companion prints every line and
builds every dialog. Workers send compact pipe-coded messages (see the
channel table in ARCHITECTURE.md); the full human-readable text exists
in exactly one heap. Full text strings are the most expensive thing in
LSL - never duplicate them across scripts.

Mirrors, not requests. Core broadcasts the settings and the watch list
as mirrors (LM_UI_STATE, LM_WATCH_LIST). Workers ask for a SYNC push
at boot instead of querying Core synchronously, so a restarting script is
fully functional within one timer pass.

Degrade honestly, never crash. Every memory-heavy path has a guard
priced against live population (a listing costs roughly 102 bytes per
avatar in the region), with the reserve anchored to the script's boot
floor, a fit-cap that trims counts instead of failing, and an honest
refusal line when the work genuinely does not fit.
`llGetFreeMemory()` under-reports until Mono's lazy collector runs, so
every guard nudges the collector before reading. Copy this pattern if
you copy nothing else.

Liveness is a design, not an afterthought. Every script publishes a
heartbeat to linkset data on a 15 second cadence (10 seconds for the
Registrar), independent of its work timer; Core sweeps the three
workers on the same cadence, and the Companion watches Core (a dead
Core cannot report itself). The stale threshold is 120 seconds, one
named constant mirrored in Core and Companion, so a frozen script is
reported within about two and a half minutes. The Data script's 2
second detection sweep is separate and unchanged, and the Registrar's
housekeeping timer is adaptive: 2 seconds while work is in flight,
10 seconds idle. Whoever notices, the power light tells the wearer.
The Registrar resets when free memory has halved against its boot floor.
The Companion resets below 2,000 free and below half its CBOOT reading;
its low report requires below 2,500 and a drop of more than 25%. Both
reset only when all work is quiet - the quiescence gates matter, a reset
mid-listing would be worse than low memory. The Companion reads free
memory only after a garbage-collection nudge (r107), so uncollected
churn alone no longer fires a reset. Since r109 a fresh Companion boot
cannot trip either relative gate.

Invariants to respect when editing:

- LSL compiles top-down: declare a global before any use of it.
- The watch mirror holds CSV strings, not keys - cast before matching.
- Fetches run in capped waves; never hold a whole region in one list.
- Flush listing output at 10 lines or 900 bytes (llOwnerSay caps at 1024).
- Paste only the scripts changed in the round. Round-111 units paste
  Companion 122526112 alone; units on round 110 or earlier paste Data
  122526111 and Companion 122526112 together. Per-script build stamps can
  differ; read them back from Status Check and compare each one with VERSION.
- User functions are defined above `default`; only event handlers live
  inside it. Audit function placement, global declarations, define-before-use,
  and every removed function's call sites, not just brace balance.
- Heartbeat cadences and `HB_STALE` are a matched set across scripts;
  change them together, never in one script alone.

## Documentation

- ARCHITECTURE.md - every script's states, flows and the message bus,
  with diagrams.
- CHANGELOG.md - major changes and fixes between builds, newest first.
- The help notecard - end-user documentation (CC BY-SA 4.0), readable
  outside Second Life too.
- Each script header - a short license notice, what the script owns,
  and the repository address.

## Known issues and limitations

- The watch list holds at most 20 entries.
- In busy regions the memory guards trip on purpose: List All answers
  with a short memory note until the region quiets down. The HUD degrades
  instead of intentionally exceeding its memory guards.
- Watch+ requires an avatar UUID. Watch List shows clickable name
  links, not the raw UUID text; copy keys from a profile or ask the resident.
- Round 111 reduced source size. The first fresh field boot measured Data
  at 31,372 free and Companion at 16,110 free; settled in-world readings
  and the full field battery are still required.
- Under memory pressure the Data Script tracks fewer avatars and slows
  its sweep from 2 s to 10 s, and says so in chat.
- On parcels that disallow scripts the HUD is dormant - no detection,
  no menus - and wakes itself up when you leave. That is Second Life's
  rule, not a fault.
- Arrival details (account age, payment status) come from the
  dataserver and can lag a few seconds behind the arrival itself.
- Crossing a region border or teleporting aborts any listing in
  progress; the HUD re-adopts the new region silently on its first pass.
- Sim freezes are Second Life scheduling, not HUD faults: the HUD waits
  them out and catches up by itself, and Trace shows them.
- Second Life itself reports at most 100 avatars per pass to scripts,
  so in extreme crowds (100+) the HUD cannot see or announce everyone,
  watched people included.

## Compatibility

Second Life regions (LSL, Mono runtime). No database, no listener ports,
and no HTTP requests. Account details use Second Life's dataserver.
Works as an attachment in any linkset.

## License and branding

The code - the four .lsl scripts - is MPL-2.0. See LICENSE for
the full text. The scripts carry the standard per-file notice in their
headers.
The script is MPL-2.0 and must remain full permission and source-visible if you redistribute it.
Anything you build around it in the product carries no such requirement.
Keep the license headers intact and point recipients at this repository
for the source - the help notecard already does.

The help notecard text is documentation, not code, and is separately
licensed under Creative Commons Attribution-ShareAlike 4.0 (CC BY-SA
4.0). You may share and adapt it, including commercially, as
 long as you
credit Opossum Labs and share adaptations under the same license.

The name "Opossum Labs" and this project's branding are not part of
either license and are not licensed for use in derived works. If you
build your own product from this code, give it your own name and your
own branding: do not sell or present it as an Opossum Labs product,
and do not present yourself as an authorized representative of Opossum
Labs. Stating truthfully that your work is based on or derived from
this project is fine and needs no permission.

(c) 2026 Opossum Labs - rachel.possum in-world.

## Credits

Most of this code was written by an AI coding assistant (Vibe, built by Mistral AI) using Mistral Large and GLM models; comraderachel directed the design, review, and field testing.
