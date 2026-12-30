// Opossum Labs Awareness HUD v1.2 - Companion Script
// Copyright (C) 2026 Opossum Labs (rachel.possum)
// Version 1.2 - draft release candidate for field testing
// (build 122926116).
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.
// The script is MPL-2.0 and must remain full permission and source-visible
// if you redistribute it.
//
// Source and docs: github.com/comraderachel/opossum-labs-awareness-hud
// This script owns the wearer's menus, dialogs and most formatted chat
// output, plus the Core watchdog and its own quiescent self-heal reset.
// Core, Data and Registrar print some ready lines and notices directly;
// Registrar prints List All directly. Round 111 removed the encounter log,
// debug-ring reader, update verdicts and nearest-avatar picker to restore
// memory headroom. Round 112 labels the direct UUID add button Watch+ to
// pair with Watch-. Round 113 corrects this header and Status Check text.

// Round 114 replaces Settings > Debug with direct Settings > Status Check.
// Round 115 removes routine boot canaries from the error ring and clarifies Status Check labels.
// Round 116 adds one-shot legacy name and username lookup to Watch+.
// UUID input stays direct; display names are not resolved by llRequestUserKey.
// Watch- waits for the Core watch-list broadcast before reopening its dialog.

// ---------- constants and globals ----------
integer LM_LANG_ASK = 19024;
integer LM_LANG_TELL = 19025;

integer LM_SAY = 19027;
integer LM_MENU_OPEN = 19028;
integer LM_UI_STATE = 19029;
integer LM_UI_CMD = 19030;
integer LM_WATCH_LIST = 19031;

integer LM_MEM_ASK = 19036;

integer LM_MEM_TELL = 19037;

integer MENU_TIMEOUT = 60;

string P = "SMH.";

string BUILD_NUM = "122926116";

string HUD_VERSION = "1.2";

integer ERR_LOG_SLOTS = 10;

// keep in sync with CoreScript HB_STALE (watchdog threshold)
integer HB_STALE = 120;

string NUDGE_CSV = "1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1";
string NUDGE_MINI = "1,1,1,1,1,1,1,1,1,1";

integer gChannel = -1;
integer gMode = 0;

integer gModeExpiry = 0;
integer gMenu = 0;

integer gRemPage;
integer gRemRefresh;

integer gMemShowT;

integer gLowLast = 0;

integer gHealLast = 0;

integer gBootFree;
integer gChbSent;
integer gCoreHbRead;

integer gCoreWatch;

integer gWatchBlink;
integer gLinkPowerC;

integer gWatchGrace;

integer gTickLast;

integer gWelcome = FALSE;

integer gSetupDue = 0;

integer gEnabled = TRUE;
integer gScope = 0;
integer gRange = 25;
list gWatch = [];

// Watch+ name resolution: one asynchronous request, bounded by the
// existing timer. Only the resolved UUID crosses the existing ADD wire.
key gNameQuery;
string gNameInput = "";
integer gNameDeadline = 0;
integer NAME_TIMEOUT = 30;

integer strBytes(string s)
{

    string b = llStringToBase64(s);
    integer n = llStringLength(b) * 3 / 4;
    if (llGetSubString(b, -1, -1) == "=")
        n = n - 1;
    if (llGetSubString(b, -2, -2) == "=")
        n = n - 1;
    return n;
}

string nameUri(key k)
{

    return "secondlife:///app/agent/" + (string)k + "/displayname";
}

string payText(string pay)
{

    if (pay == "")
        return "Unavailable";
    integer m = (integer)pay;
    if (m & PAYMENT_INFO_ON_FILE)
    {
        if (m & PAYMENT_INFO_USED)
            return "On File & Used";
        return "On File";
    }
    if (m & PAYMENT_INFO_USED)
        return "Previously Used";
    return "None";
}

string flagText(integer f)
{

    string s = "";
    if (f & 2)
        s += " [NEW ACCOUNT]";
    if (f & 8)
        s += " [WATCHED]";
    return s;
}

string ageText(string age)
{
    integer d = (integer)age;
    if (d < 0)
        return "?";
    if (d < 365)
        return (string)d + "d";
    integer y = d / 365;
    integer rem = d % 365;
    if (rem == 0)
        return (string)y + "y";
    return (string)y + "y " + (string)rem + "d";
}

string entryText(string name, string age, string pay, string lang, string flags,
    integer dist)
{
    integer f = (integer)flags;
    string lead = "";
    if (f & 1)
        lead = "AUTOMATED AGENT: ";
    if (lang == "")
        lang = "Unknown";

    string s = lead + name + " | Age:" + ageText(age) + " | Pay:" + payText(pay) +
        " | Lang:" + lang;
    if (dist >= 0)
        s += " | " + (string)dist + "m away";
    return s + flagText(f);
}

integer daysFromCivil(integer y, integer m)
{

    if (m <= 2)
        y -= 1;
    integer era = y / 400;
    integer yoe = y - era * 400;

    integer mp = m + 9;
    if (m > 2) mp = m - 3;
    integer doy = (153 * mp + 2) / 5;
    integer doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    return era * 146097 + doe - 719468;
}

integer civilFromDays(integer z)
{

    z += 719468;
    integer era = z / 146097;
    integer doe = z - era * 146097;
    integer yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    integer y = yoe + era * 400;
    integer doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    integer mp = (5 * doy + 2) / 153;
    integer d = doy - (153 * mp + 2) / 5 + 1;
    integer m = mp + 3;
    if (mp >= 10)
        m = mp - 9;
    if (m <= 2)
        y += 1;
    return y * 10000 + m * 100 + d;
}

string encP2(integer n)
{

    if (n < 10)
        return "0" + (string)n;
    return (string)n;
}

string sltFromUnix(integer u)
{

    integer ymd = civilFromDays(u / 86400);
    integer y = ymd / 10000;
    integer march1 = daysFromCivil(y, 3);
    integer nov1 = daysFromCivil(y, 11);
    integer start = (march1 + (7 - (march1 + 4) % 7) % 7 + 7) * 86400 + 36000;
    integer end = (nov1 + (7 - (nov1 + 4) % 7) % 7) * 86400 + 32400;
    integer off = 28800;
    if (u >= start && u < end)
        off = 25200;
    integer lu = u - off;
    ymd = civilFromDays(lu / 86400);
    integer ls = lu % 86400;
    return (string)(ymd / 10000) + "-" + encP2((ymd / 100) % 100) + "-" +
        encP2(ymd % 100) + " " + encP2(ls / 3600) + ":" +
        encP2((ls % 3600) / 60);
}

// ---------- functions ----------
string gapText(integer secs)
{

    string dur = (string)(secs / 60) + "m";
    if (secs >= 3600)
        dur = (string)(secs / 3600) + "h " + (string)((secs % 3600) / 60) + "m";
    return dur;
}

// the text valve: every worker code becomes one chat line
// (A arrivals, L left, W watch, C census, D slowdown, N notes)
handleSay(string str, key id)
{

    list f = llParseStringKeepNulls(str, ["|"], []);
    string kind = llList2String(f, 0);
    if (kind == "A")
    {

        integer dist = (integer)llList2String(f, 7);
        llOwnerSay("ARRIVED (" + llList2String(f, 1) + "): " +
            entryText(llList2String(f, 2), llList2String(f, 3),
                      llList2String(f, 4), llList2String(f, 5), llList2String(f, 6),
                      dist));

    }
    else if (kind == "L")
    {
        string t = "LEFT (" + llList2String(f, 1) + "): " + llList2String(f, 2);
        if (llList2String(f, 3) == "1")
            t += " [WATCHED]";
        llOwnerSay(t);
    }
    else if (kind == "W")
    {
        string t = "WATCHED: " + llList2String(f, 1);
        if (llList2String(f, 2) == "1")
            t += " entered the region.";
        else if (llList2String(f, 2) == "2")
            t += " is already in the region.";
        else
            t += " left the region.";
        llOwnerSay(t);

    }
    else if (kind == "C")
    {

        string label = "ARRIVAL SUMMARY";
        if (llList2String(f, 6) == "M")
            label = "SUMMARY";
        string newT = llList2String(f, 3);
        if (newT == "-1")
            newT = "not counted (low script memory)";
        else if (llList2Integer(f, 9) > 0 &&
            llList2Integer(f, 9) < llList2Integer(f, 2))
            newT = newT + " (only " + llList2String(f, 9) +
                " of " + llList2String(f, 2) + " checked)";

        string extra = "";
        integer more = llList2Integer(f, 7);
        if (more > 0)
            extra = " | and " + (string)more + " more (low memory)";
        integer capCtx = llList2Integer(f, 8);
        if (capCtx > 0 && llList2Integer(f, 2) > capCtx)
            extra += " | detection tracking the first " + (string)capCtx;
        llOwnerSay(label + " (" + llList2String(f, 1) + "): " +
            llList2String(f, 2) + " avatars | Scripted agents: " + llList2String(f, 4) +
            " | New accounts: " + newT +
            " | On watch list: " + llList2String(f, 5) + extra);
    }
    else if (kind == "D")
    {

        if (llList2String(f, 1) == "low")

            llOwnerSay("REGION SLOWDOWN: the sim is running at " +
                llList2String(f, 2) + "% of normal speed. " +
                "You will hear when it recovers.");
        else
            llOwnerSay("Region speed recovered: " + llList2String(f, 2) +
                "% of normal.");
    }
    else if (kind == "N")
    {

        string code = llList2String(f, 1);
        if (code == "MEMPAUSE")
            llOwnerSay("Low memory - alerts are paused so the HUD does not crash, and come back as the region quiets. Settings > Status Check shows the numbers.");
        else if (code == "BUSY")
        {

            if (llGetListLength(f) > 4 && llList2String(f, 4) == "1")
                llOwnerSay("Very busy region (" + llList2String(f, 2) + " avatars) - tracking the first " + llList2String(f, 3) + " only.");
            else
                llOwnerSay("Low script memory - tracking the first " + llList2String(f, 3) + " of " + llList2String(f, 2) + " for now. Widens again as memory recovers.");
        }
        else if (code == "SCANBUSY")
            llOwnerSay("A scan is already running.");

        else if (code == "SCANMEM")

            llOwnerSay("Too little memory to list people here - Summary still works.");
        else if (code == "SCANEMPTY")
            llOwnerSay("No avatars currently in " + llList2String(f, 2) + ".");

        else if (code == "SUMSTOCK")
            llOwnerSay("Still taking stock of this region - try Summary again in a few seconds.");

        else if (code == "PAUSE")
        {

            llOwnerSay("Scanning was paused for " +
                gapText((integer)llList2String(f, 2)) +
                " - scripts disabled on the parcel, or a sim too busy. Scanning has resumed.");
        }
        else if (code == "GAP")
        {

            llOwnerSay("Detection made no pass for " +
                gapText((integer)llList2String(f, 2)) +
                ", ending " + sltFromUnix((integer)llList2String(f, 3)) +
                " SLT - frozen, detached or logged out.");
        }
    }
}

string scopeLabel()
{
    if (gScope == 1)
        return (string)gRange + "m radius";
    if (gScope == 2)
        return "parcel";
    return "region";
}

string memPct(integer freeBytes)
{

    return (string)freeBytes + " free (" +
        (string)((100 * (65536 - freeBytes)) / 65536) + "% used)";
}

string lsdPct(integer freeBytes)
{

    return (string)freeBytes + " free (" +
        (string)((100 * (131072 - freeBytes)) / 131072) + "% used)";
}

string uiStatus()
{
    string onoff = "OFF";
    if (gEnabled)
        onoff = "ON";

    string area = scopeLabel();
    area = llGetSubString(llToUpper(area), 0, 0) + llDeleteSubString(area, 0, 0);
    return onoff + " | Area: " + area +
        " | Watch:" + (string)llGetListLength(gWatch);
}

showMainMenu()
{

    gMode = 0;
    gMenu = 0;
    llDialog(llGetOwner(), "Opossum Labs Awareness HUD v" + HUD_VERSION + "\n" + uiStatus(),
        ["Summary", "List All", "Watch+",
         "Watch-", "Watch List", "Status", "Settings"],
        gChannel);
}

showSettingsMenu()
{

    gMode = 0;
    gMenu = 1;
    llDialog(llGetOwner(),
        "Settings\n" + uiStatus(),
        ["Area", "Status Check", "Wipe", "Back"],
        gChannel);
}

showAreaMenu()
{

    gMode = 0;
    gMenu = 2;
    llDialog(llGetOwner(),
        "Where should it watch?\nCurrently: " + scopeLabel() +
        "\n\nParcel - the parcel you are standing on" +
        "\nRegion - the whole region (busy areas: first ~20)" +
        "\nRadius - a sphere around YOU that travels with you",
        ["Parcel", "Region", "Radius",
         "Back"],
        gChannel);
}

showRadiusMenu()
{

    gMode = 0;
    gMenu = 5;
    llDialog(llGetOwner(),
        "Radius size\nCurrently: " + (string)gRange + "m" +
        "\n\nPick a size, or Custom:",
        ["10m", "25m", "50m",
         "100m", "Custom", "Back"],
        gChannel);
}

// first boot or post-Wipe setup flow
showWelcomeMenu()
{

    gMode = 0;
    gMenu = 6;
    gModeExpiry = llGetUnixTime() + MENU_TIMEOUT;
    llDialog(llGetOwner(),
        "Welcome to your Opossum Labs Awareness HUD v" + HUD_VERSION + "!\n\n" +
        "It tells you when someone enters where you are " +
        "watching - their account age, payment status and " +
        "language. Only you see it.\n\n" +
        "To start, WHERE should it watch?\n" +
        "Parcel - where you are standing (suggested)\n" +
        "Region - the whole region (busy areas: first ~20)\n" +
        "Radius - a sphere around you (pick next)\n\n" +
        "Change it later in Settings > Area. " +
        "Ignore keeps the defaults.",
        ["Parcel", "Region", "Radius"],
        gChannel);
}

finishSetup()
{

    gWelcome = FALSE;
    gMenu = 0;
    llOwnerSay("Setup complete. Menu button: watch lists and settings; Help button: the full guide.");
}

// Watch-: pages of six names
showRemoveMenu()
{

    integer n = llGetListLength(gWatch);
    if (n == 0)
    {
        llOwnerSay("The watch list is empty.");
        return;
    }
    gMenu = 4;
    integer pages = (n + 5) / 6;
    if (gRemPage >= pages)
        gRemPage = 0;
    integer start = gRemPage * 6;
    integer end = start + 6;
    if (end > n)
        end = n;

    string body = "Remove who?\n";
    list buttons;
    integer i;
    for (i = start; i < end; i++)
    {
        body += (string)(i + 1) + ". " + nameUri(llList2Key(gWatch, i)) + "\n";
        buttons += [(string)(i + 1)];
    }
    if (pages > 1)
        buttons += ["More"];
    buttons += ["Back"];
    llDialog(llGetOwner(),
        body + "Page " + (string)(gRemPage + 1) + " of " + (string)pages,
        buttons, gChannel);
}

// Watch List: clickable names, batched without re-encoding the whole buffer
showRoster()
{
    integer n = llGetListLength(gWatch);
    if (n == 0)
    {
        llOwnerSay("The watch list is empty.");
        return;
    }

    string out = "Watch list (" + (string)n + "):\n";
    integer outBytes = strBytes(out);
    integer i;
    for (i = 0; i < n; i++)
    {
        key k = llList2Key(gWatch, i);
        string line = (string)(i + 1) + ". " + nameUri(k) + "\n";
        integer lineBytes = strBytes(line);
        if (outBytes + lineBytes > 900 && out != "")
        {
            llOwnerSay(out);
            out = "";
            outBytes = 0;
        }
        out += line;
        outBytes += lineBytes;
    }
    if (out != "")
        llOwnerSay(out);
}

// error ring entries (SMH.err)
watchRing(string what)
{

    integer i = (integer)llLinksetDataRead(P + "errNext");
    if (i < 0 || i >= ERR_LOG_SLOTS)
        i = 0;
    string ts = llGetSubString(llGetTimestamp(), 0, 18);
    ts = llDumpList2String([llGetSubString(ts, 0, 9), " ",
        llGetSubString(ts, 11, -1)], "");
    llLinksetDataWrite(P + "err" + (string)i,
        ts + "|Companion|" + what);
    i = i + 1;
    if (i >= ERR_LOG_SLOTS)
        i = 0;
    llLinksetDataWrite(P + "errNext", (string)i);
}

integer findPowerLink()
{

    integer n = llGetNumberOfPrims();
    integer i;
    for (i = 1; i <= n; i++)
    {
        if (llGetLinkName(i) == "Power Button")
            return i;
    }
    return LINK_ROOT;
}

// force Mono's lazy GC so free-memory readings are honest.
// Same medicine Data (r74) and the Registrar (r79) carry.
gcNudge()
{

    integer nf = llGetFreeMemory();
    if (nf > 2600)
    {
        list junk = llCSV2List(NUDGE_CSV);
        junk = llCSV2List(NUDGE_CSV);
        junk = llCSV2List(NUDGE_CSV);
    }
    else if (nf > 500)
    {
        list junk = llCSV2List(NUDGE_MINI);
        junk = llCSV2List(NUDGE_MINI);
        junk = llCSV2List(NUDGE_MINI);
    }
}

// ---------- events ----------
default
{
// boot: reload every mirror from linkset data
state_entry()
    {

        gChannel = -(integer)llFrand(1000000000) - 1000000000;
        llListen(gChannel, "", llGetOwner(), "");

        gHealLast = (integer)llLinksetDataRead(P + "cheal");

        llSetTimerEvent(5);

        gWatchGrace = llGetUnixTime() + 30;

// round 111 removes the Companion reader and clears the legacy enable flag
        llLinksetDataDelete(P + "dlog");

        integer fresh = (llLinksetDataRead(P + "setup") != "1");
        string storedOwner = llLinksetDataRead(P + "owner");
        if (storedOwner != "" && (key)storedOwner != llGetOwner())
            fresh = TRUE;
        if (fresh)
        {
            gWelcome = TRUE;
            llLinksetDataWrite(P + "setup", "1");
            gSetupDue = llGetUnixTime() + 8;
        }

        llMessageLinked(LINK_SET, LM_UI_CMD, "SYNC", "");

        llMessageLinked(LINK_SET, LM_LANG_TELL, "ping=ok", "");
        gBootFree = llGetFreeMemory();
        llOwnerSay("Companion ready (Build " + BUILD_NUM +
            "). Memory: " + memPct(gBootFree));
// round 115 keeps routine boot memory out of the error ring and
// removes legacy CBOOT entries left by earlier builds
        integer bootIndex;
        for (bootIndex = 0; bootIndex < ERR_LOG_SLOTS; bootIndex++)
        {
            string bootKey = P + "err" + (string)bootIndex;
            if (llSubStringIndex(llLinksetDataRead(bootKey), "|Companion|CBOOT|") != -1)
                llLinksetDataDelete(bootKey);
        }
    }

// owner change resets everything
    changed(integer change)
    {

        if (change & CHANGED_OWNER)
            llResetScript();
    }

// every 5 s (0.5 s while the Core watchdog blinks): menu expiries
// and gates every tick, heartbeat and Core watchdog at 15 s
    timer()
    {

        integer now = llGetUnixTime();

// a late answer after this deadline is ignored because the query handle
// has been cleared; the wearer can retry or use a UUID instead
        if (gNameQuery != NULL_KEY && now >= gNameDeadline)
        {
            string requested = gNameInput;
            gNameQuery = NULL_KEY;
            gNameInput = "";
            gNameDeadline = 0;
            llOwnerSay("Name lookup timed out for " + requested +
                ". Try again or paste a UUID.");
        }

        if (now - gChbSent >= 15)
        {
            gChbSent = now;
            llLinksetDataWrite(P + "chb", (string)now);
        }

        if (gTickLast != 0 && now - gTickLast > 60)
            gWatchGrace = now + 30;
        gTickLast = now;
        if (now >= gWatchGrace && now - gCoreHbRead >= 15)
        {
            gCoreHbRead = now;
            integer cb = (integer)llLinksetDataRead(P + "corehb");
// Core watchdog: a dead Core cannot report itself
            if (!gCoreWatch && cb != 0 && now - cb > HB_STALE)
            {
                gCoreWatch = TRUE;
                llSetTimerEvent(0.5);
                llOwnerSay("Core Script not responding - re-wear the HUD to fix it.");
                watchRing("corewatch: corehb stale " +
                    (string)(now - cb) + "s");
            }
            else if (gCoreWatch && (cb == 0 || now - cb <= HB_STALE))
            {
                gCoreWatch = FALSE;
                llSetTimerEvent(5);
                llOwnerSay("The Core Script is responding again.");
                watchRing("corewatchok: hb=" + (string)cb);
            }
        }
        if (gCoreWatch)
        {

            if (gLinkPowerC == 0)
                gLinkPowerC = findPowerLink();
            gWatchBlink = !gWatchBlink;
            if (gWatchBlink)
                llSetLinkPrimitiveParamsFast(gLinkPowerC,
                    [PRIM_COLOR, ALL_SIDES, <0.90, 0.25, 0.25>, 1.0]);
            else
                llSetLinkPrimitiveParamsFast(gLinkPowerC,
                    [PRIM_COLOR, ALL_SIDES, <0.03, 0.03, 0.03>, 1.0]);
        }

        integer cf = llGetFreeMemory();
        if (cf < 3000)
        {
// honest reading before the gates decide: reclaim uncollected
// churn first, so a pinned reading does not fire a pointless reset
            gcNudge();
            cf = llGetFreeMemory();
        }
// low report: the absolute ceiling AND a 25% drop from this boot.
// A thin boot must not report low merely because its floor is low.
        if (cf < 2500 && cf * 4 < gBootFree * 3 &&
            llGetUnixTime() - gLowLast >= 1800)
        {
            gLowLast = llGetUnixTime();
            integer i = (integer)llLinksetDataRead(P + "errNext");
            if (i < 0 || i >= ERR_LOG_SLOTS)
                i = 0;
            string ts = llGetSubString(llGetTimestamp(), 0, 18);
            ts = llDumpList2String([llGetSubString(ts, 0, 9), " ",
                llGetSubString(ts, 11, -1)], "");
            llLinksetDataWrite(P + "err" + (string)i,
                ts + "|Companion|low: " + (string)cf + " free");
            i = i + 1;
            if (i >= ERR_LOG_SLOTS)
                i = 0;
            llLinksetDataWrite(P + "errNext", (string)i);
        }

// self-heal: below 2000 free AND below half this boot's floor,
// at a quiescent moment with no name lookup pending, at most once per 600 s.
// The relative gate
// cannot fire on a fresh boot; the r108 field log caught the old
// absolute line firing at 1542/1584 boot and again at 1876 after a
// 2262 boot. The timestamp is written to linkset data and read back
// at boot: a plain global re-arms on every reset (the r94 field log
// caught looped resets 2 s apart), so the stamp must survive the
// reset it gates
        if (cf < 2000 && cf * 2 < gBootFree &&
            gMode == 0 && gNameQuery == NULL_KEY && !gWelcome && gSetupDue == 0 && !gCoreWatch &&
            now - gHealLast >= 600)
        {
            gHealLast = now;
            llLinksetDataWrite(P + "cheal", (string)now);
            watchRing("selfheal: reset at " + (string)cf + " free");
            llResetScript();
        }

        if (gMode != 0 && llGetUnixTime() > gModeExpiry)
            gMode = 0;

// an ignored welcome must not block the self-heal gate forever
// (finishSetup only runs on a button answer) - clear it when the
// welcome dialog expires
        if (gWelcome && gMode == 0 && gSetupDue == 0 &&
            llGetUnixTime() > gModeExpiry)
        {
            gWelcome = FALSE;
            gMenu = 0;
        }

        if (gSetupDue != 0 && llGetUnixTime() >= gSetupDue)
        {
            gSetupDue = 0;
            string storedOwner = llLinksetDataRead(P + "owner");
            if (storedOwner == "" || (key)storedOwner == llGetOwner())
                showWelcomeMenu();
        }

    }

// name answers arrive here; unrelated dataserver traffic is ignored.
// If another script shares this prim, its own dataserver handler also
// sees the event and ignores this unknown query handle in the same way.
    dataserver(key queryId, string data)
    {
        if (gNameQuery == NULL_KEY || queryId != gNameQuery)
            return;
        string requested = gNameInput;
        gNameQuery = NULL_KEY;
        gNameInput = "";
        gNameDeadline = 0;
        if (data == (string)NULL_KEY)
        {
            llOwnerSay("No avatar found for " + requested +
                ". Use First Last, first.last, or a UUID. Display names are not resolved.");
            return;
        }
        llMessageLinked(LINK_SET, LM_UI_CMD, "ADD|" + data, "");
    }

// menu clicks and typed input (UUID, legacy name, username, radius)
    listen(integer channel, string name, key id, string msg)
    {
        if (channel != gChannel || id != llGetOwner())
            return;
        msg = llStringTrim(msg, STRING_TRIM);

        if (gMode == 1)
        {
            gMode = 0;
            if (msg == "")
            {
                llOwnerSay("Enter an avatar UUID, legacy name, or username.");
                return;
            }
// UUID-shaped input keeps the old zero-lookup path. The Core performs
// the full hex validation before anything enters the watch list.
            if (llStringLength(msg) == 36)
            {
                llMessageLinked(LINK_SET, LM_UI_CMD, "ADD|" + msg, "");
                return;
            }
            if (gNameQuery != NULL_KEY)
            {
                llOwnerSay("A name lookup is already running. Please wait.");
                return;
            }
            gNameInput = msg;
            gNameDeadline = llGetUnixTime() + NAME_TIMEOUT;
            gNameQuery = llRequestUserKey(msg);
            if (gNameQuery == NULL_KEY)
            {
                gNameInput = "";
                gNameDeadline = 0;
                llOwnerSay("Name lookup could not start. Try again shortly or paste a UUID.");
                return;
            }
            llOwnerSay("Looking up avatar: " + msg);
            return;
        }
        if (gMode == 2)
        {
            gMode = 0;

            llMessageLinked(LINK_SET, LM_UI_CMD, "SCOPE|1", "");
            llMessageLinked(LINK_SET, LM_UI_CMD, "RANGE|" + msg, "");
            if (gWelcome)
                finishSetup();
            return;
        }

        if (msg == "Summary")
        {

            llMessageLinked(LINK_SET, LM_UI_CMD, "CENSUS", "");
            return;
        }
        if (msg == "List All")
        {
            llMessageLinked(LINK_SET, LM_UI_CMD, "SCAN", "");
            return;
        }
        if (msg == "Area")
        {
            showAreaMenu();
            return;
        }
        if (msg == "Settings")
        {
            showSettingsMenu();
            return;
        }
        if (msg == "Watch+")
        {
            if (gNameQuery != NULL_KEY)
            {
                llOwnerSay("A name lookup is already running. Please wait.");
                return;
            }
            gMode = 1;
            gModeExpiry = llGetUnixTime() + MENU_TIMEOUT;
            llTextBox(llGetOwner(),
                "Enter an avatar UUID, legacy name (First Last), or username (first.last):",
                gChannel);
            return;
        }
        if (msg == "More")
        {

            gRemPage = gRemPage + 1;
            showRemoveMenu();
            return;
        }
        if (msg == "Watch-")
        {
            showRemoveMenu();
            return;
        }
        if (msg == "Watch List")
        {
            showRoster();
            return;
        }

        if (msg == "Status")
        {
            llMessageLinked(LINK_SET, LM_UI_CMD, "STATUS", "");
            return;
        }
        if (msg == "Status Check")
        {

// reseat channel from the Core; absent on a pre-r101 Core, so
// the field is skipped rather than printed empty
            string rc = llLinksetDataRead(P + "resetchan");
            string rline = "";
            if (rc != "")
                rline = " | Reseat: " + rc;
            llOwnerSay("Opossum Labs Awareness HUD v" + HUD_VERSION +
                " | " + uiStatus() +
                " | Channel: " + (string)gChannel +
                rline +
                " | LinksetData: " + lsdPct(llLinksetDataAvailable()));

            integer en = (integer)llLinksetDataRead(P + "errNext");
            if (en < 0 || en >= ERR_LOG_SLOTS)
                en = 0;
            integer shown = 0;
            integer ek;
            for (ek = 0; ek < ERR_LOG_SLOTS; ek++)
            {
                string e = llLinksetDataRead(
                    P + "err" + (string)((en + ek) % ERR_LOG_SLOTS));
                if (e != "")
                {
                    llOwnerSay("Diagnostic: " + e);
                    shown = shown + 1;
                }
            }
            if (shown == 0)
                llOwnerSay("Diagnostics: none recorded.");
            gMemShowT = llGetUnixTime();
            llMessageLinked(LINK_SET, LM_MEM_ASK, "", "");
            return;
        }

        if (msg == "Wipe")
        {
            llDialog(llGetOwner(), "Erase ALL saved settings and the watch list from this HUD?",
                ["Confirm Wipe", "Cancel"], gChannel);
            return;
        }
        if (msg == "Confirm Wipe")
        {
            llMessageLinked(LINK_SET, LM_UI_CMD, "WIPE", "");
            return;
        }
        if (msg == "Cancel" || msg == "Back")
        {

            if (gMenu == 5)
            {
                if (gWelcome)
                    showWelcomeMenu();
                else
                    showAreaMenu();
            }
            else if (gMenu == 2)
                showSettingsMenu();
            else
                showMainMenu();
            return;
        }
        if (msg == "Radius")
        {

            showRadiusMenu();
            return;
        }
        if (msg == "Region")
        {
            llMessageLinked(LINK_SET, LM_UI_CMD, "SCOPE|0", "");
            if (gWelcome)
                finishSetup();
            return;
        }
        if (msg == "Parcel")
        {
            llMessageLinked(LINK_SET, LM_UI_CMD, "SCOPE|2", "");
            if (gWelcome)
                finishSetup();
            return;
        }
        if (msg == "10m" || msg == "25m" || msg == "50m" || msg == "100m")
        {

            llMessageLinked(LINK_SET, LM_UI_CMD, "SCOPE|1", "");
            llMessageLinked(LINK_SET, LM_UI_CMD,
                "RANGE|" + llGetSubString(msg, 0, llStringLength(msg) - 2), "");
            if (gWelcome)
                finishSetup();
            return;
        }
        if (msg == "Custom")
        {

            gMode = 2;
            gModeExpiry = llGetUnixTime() + MENU_TIMEOUT;
            llTextBox(llGetOwner(),
                "Radius in meters (5-256), then Submit:",
                gChannel);
            return;
        }

        integer num = (integer)msg;
        if (num > 0 && (string)num == msg && gMenu == 4 &&
            num <= llGetListLength(gWatch))
        {
            gMenu = 0;
// Linked-message handlers run after this listen handler returns. Reopening
// here would use the old mirror and show the removed avatar again. The Core
// broadcasts the authoritative list after REM; that handler reopens Watch-.
            gRemRefresh = TRUE;
            llMessageLinked(LINK_SET, LM_UI_CMD, "REM|" + (string)num, "");
            return;
        }
    }

// text valve input, UI_STATE mirror, memory replies
    link_message(integer sender_num, integer num, string str, key id)
    {
        if (num == LM_MENU_OPEN)
        {
            showMainMenu();
            return;
        }

        if (num == LM_UI_STATE)
        {
            list f = llParseString2List(str, ["|"], []);
            gEnabled = (llList2String(f, 0) == "1");
            gScope = llList2Integer(f, 1);
            gRange = llList2Integer(f, 2);

            return;
        }

        if (num == LM_WATCH_LIST)
        {
            if (str == "")
                gWatch = [];
            else
                gWatch = llParseString2List(str, [","], []);
            if (gRemRefresh)
            {
                gRemRefresh = FALSE;
                showRemoveMenu();
            }
            return;
        }

        if (num == LM_SAY)
        {
            handleSay(str, id);
            return;
        }

        if (num == LM_MEM_ASK)
        {

            llMessageLinked(LINK_SET, LM_MEM_TELL,
                "Companion Script|" + (string)llGetFreeMemory() +
                "|" + BUILD_NUM, "");
            return;
        }

        if (num == LM_MEM_TELL)
        {
            if (llGetUnixTime() - gMemShowT > 10)
                return;

            list f = llParseString2List(str, ["|"], []);
            string mline = "Memory: " + llList2String(f, 0) + " - " +
                memPct((integer)llList2String(f, 1));
            string bld = llList2String(f, 2);
            if (bld != "")
                mline = mline + " | Build:" + bld;
            llOwnerSay(mline);

            if (llList2String(f, 0) == "Core Script")
            {
                string cg = llLinksetDataRead(P + "coregap");
                if (cg != "")
                {
                    list gf = llParseString2List(cg, ["|"], []);
                    llOwnerSay("History: Core made no pass for " +
                        gapText((integer)llList2String(gf, 0)) +
                        ", ending " + sltFromUnix((integer)llList2String(gf, 1)) +
                        " SLT - frozen, detached or logged out.");
                }
            }

            if (llList2String(f, 0) == "Data Script")
            {
                string sv = llLinksetDataRead(P + "starve");
                if (sv != "")
                {
                    list sf = llParseString2List(sv, ["|"], []);
                    if (llGetListLength(sf) == 3)
                        llOwnerSay("History: sim starved the HUD " +
                            llList2String(sf, 0) + " time(s) while worn, longest " +
                            llList2String(sf, 1) + "s, last at " +
                            sltFromUnix(llList2Integer(sf, 2)) +
                            " SLT.");
                }
            }
            return;
        }

        if (num != LM_LANG_ASK)
            return;

        if (str == "ping")
            llMessageLinked(LINK_SET, LM_LANG_TELL, "ping=ok", "");
    }
}
