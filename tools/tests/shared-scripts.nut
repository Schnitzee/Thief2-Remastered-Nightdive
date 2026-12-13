// Standalone Squirrel tests for message handling. Engine services are mocked.
class SqRootScript
{
    self = 42;
    input = null;
    data = null;
    timers = null;
    timerSequence = 0;
    reply = null;
    constructor() { data = {}; timers = {}; }

    function message() { return input; }
    function GetTime() { return input.time; }
    function IsDataSet(name) { return name in data; }
    function SetData(name, value) { data[name] <- value; }
    function GetData(name) { return data[name]; }
    function ClearData(name) { data.rawdelete(name); }
    function SetOneShotTimer(name, seconds, payload = null) { timers[++timerSequence] <- [name, seconds, payload]; return timerSequence; }
    function KillTimer(id) { timers.rawdelete(id); }
    function Reply(value) { reply = value; }
}

eDoorStatus <- { kDoorClosed = 0, kDoorOpen = 1, kDoorClosing = 2, kDoorOpening = 3 };
eTweqType <- { kTweqTypeJoints = 2 };
eTweqDirection <- { kTweqDirForward = 0, kTweqDirReverse = 1 };
eTweqOperation <- { kTweqOpHaltTweq = 2, kTweqOpFrameEvent = 5 };
eTweqDo <- { kTweqDoActivate = 0, kTweqDoForward = 6, kTweqDoReverse = 7 };
orbCameraParent <- 55;
orbPlayerModel <- "playbox";
orbCrouched <- false;
orbFlashCount <- 0;
Camera <- {
    DynamicAttach = function(obj) { orbCameraParent = obj; if (orbCrouched) orbPlayerModel = "garcrh"; },
    GetCameraParent = function() { return orbCameraParent; }
};
DrkPowerups <- { TriggerWorldFlash = function(player) { assert(player == 55); ++orbFlashCount; } };
ePhysScriptMsgType <- { kCollisionMsg = 1 };
eAIScriptAlertLevel <- { kNoAlert = 0, kModerateAlert = 2, kHighAlert = 3 };
eAIMode <- { kAIM_Dead = 5 };
doorState <- eDoorStatus.kDoorClosed;
doorSuspicion <- false;
locked <- false;
lockedCultivatorGoal <- false;
jointState <- { AnimS = 0, Joint1AnimS = 0, Joint2AnimS = 0 };
fixturePosition <- -0.06;
followerPosition <- -0.065;
outputs <- [];
blueprintTargets <- [];
antennaLinks <- [];
antennaPositions <- {};
terrainChanges <- [];
requirementInputs <- [738, 508];
requirementActive <- {};
capacitorIntervals <- { [587] = 120, [273] = 80 };
contacts <- [];
visited <- [];
alertFloor <- 0;
alertLevel <- 0;
hitPoints <- 4;
slays <- [];
metaproperties <- {};
signals <- [];
posted <- [];
sent <- [];
physicsSubscriptions <- [];
secretFlags <- 4;
discoveries <- [];
lootProperties <- {};
destroyedObjects <- [];
patrolStates <- {};
PostMessage <- function(obj, name, data = null) { posted.append([obj, name, data]); };
SendMessage <- function(obj, name) { sent.append([obj, name]); };
Physics <- {
    SubscribeMsg = function(obj, kind) { physicsSubscriptions.append([obj, kind]); },
    UnsubscribeMsg = function(obj, kind) { physicsSubscriptions.pop(); }
};
questValues <- {};
questExpressions <- {};
trapFlags <- {};
routeNote <- "m15b";
Quest <- {
    Get = function(name) { return questValues.rawin(name.tolower()) ? questValues[name.tolower()] : 0; },
    Exists = function(name) { return questValues.rawin(name.tolower()); },
    Set = function(name, value) { questValues[name.tolower()] <- value; },
    SubscribeMsg = function(obj, name) {},
    UnsubscribeMsg = function(obj, name) {}
};
Engine <- { ConfigIsDefined = function(name) { return false; } };
Door <- { GetDoorState = function(obj) { return doorState; } };
Locked <- { IsLocked = function(obj) { return obj == 161 ? lockedCultivatorGoal : locked; } };
Sound <- { PlayEnvSchema = function(...) {} };
AI <- {
    GetAlertLevel = function(obj) { return alertLevel; },
    SetMinimumAlert = function(obj, value) { alertFloor = value; },
    Signal = function(obj, signal) { signals.append(signal); }
};
Damage <- { Slay = function(victim, culprit) { slays.append(victim); } };
ActReact <- {
    React = function(reaction, intensity, obj, source, type, action) {
        jointState.AnimS = action == eTweqDo.kTweqDoForward ? 1 : 3;
        jointState.Joint2AnimS = jointState.AnimS;
    },
    BeginContact = function(source, target) { contacts.append(["begin", source, target]); },
    EndContact = function(source, target) { contacts.append(["end", source, target]); }
};
AnimTexture <- {
    ChangeTexture = function(obj, oldFamily, oldTexture, newFamily, newTexture) {
        terrainChanges.append([oldTexture, newTexture]);
    }
};
Link <- {
    BroadcastOnAllLinks = function(obj, event, relation) {
        if (relation == "ControlDevice")
        {
            outputs.append(event);
            if (obj == 897 && event == "TurnOn")
                foreach (receiver in blueprintTargets)
                    receiver.OnTurnOn();
        }
    },
    GetAll = function(relation, obj, destination = null) {
        if (relation == "ControlDevice" && obj in patrolTargets)
            return patrolTargets[obj];
        if (relation == "Route")
            return [133];
        if (relation == "~ControlDevice")
            return obj == 731 ? requirementInputs : antennaLinks;
        return relation == "ScriptParams" && obj == destination ? ["1:0", "1:11", "1:x"] : [];
    },
    GetOne = function(relation, source, dest = null) {
        if (relation == "ScriptParams" && source == 731)
            return dest in requirementActive ? dest : 0;
        if (relation == "ScriptParams" && source == 273 && dest == 273)
            return "15";
        return 0;
    },
    Create = function(relation, source, dest) { requirementActive[dest] <- true; return dest; },
    Destroy = function(link) { if (link != 9400) requirementActive.rawdelete(link); }
};
LinkDest <- function(link) { return link; };
LinkTools <- { LinkGetData = function(link, field) { return link; } };
DarkGame <- {
    SetAutomapLocationVisited = function(page, room) { visited.append([page, room]); },
    FoundObject = function(obj) { discoveries.append(obj); secretFlags = secretFlags & ~4; }
};
Object <- {
    InheritsFrom = function(obj, target) {
        return (obj == 50 && target == "Creature") || (obj == 134 && target == 133);
    },
    Named = function(name) { return name == "Player" ? 55 : 0; },
    Destroy = function(obj) { destroyedObjects.append(obj); },
    AddMetaProperty = function(obj, name) { metaproperties[name] <- true; },
    RemoveMetaProperty = function(obj, name) { metaproperties.rawdelete(name); },
    HasMetaProperty = function(obj, name) { return name in metaproperties; }
};
Property <- {
    Possessed = function(obj, prop) {
        if (prop == "Loot")
            return obj in lootProperties;
        if (prop == "TrapFlags")
            return obj in trapFlags;
        if (prop == "ScriptTiming")
            return obj in capacitorIntervals;
        if (obj == 508 && (prop == "Book" || prop == "TrapQVar"))
            return true;
        if (obj == 684 && (prop == "JointPos" || prop == "CfgTweqJoints"))
            return true;
        if (obj in antennaPositions && (prop == "JointPos" || prop == "CfgTweqJoints"))
            return true;
        return prop == "SuspObj" || prop == "StTweqJoints" || (obj == 364 && prop == "DarkStat");
    },
    Add = function(obj, prop) {
        assert(prop == "Loot");
        lootProperties[obj] <- { Gold = 0, Gems = 0, Art = 0, Special = 0 };
    },
    Get = function(obj, prop, field = null) {
        if (obj == 55 && prop == "ModelName")
            return orbPlayerModel;
        if (prop == "TrapFlags")
            return trapFlags[obj];
        if (prop == "ScriptTiming")
            return capacitorIntervals[obj];
        if (prop == "StTweqJoints")
            return jointState[field];
        if (obj == 684 && prop == "JointPos" && field == "Joint 2")
            return fixturePosition;
        if (obj == 684 && prop == "JointPos" && field == "Joint 1")
            return followerPosition;
        if (obj == 684 && prop == "CfgTweqJoints")
        {
            if (field == "Primary Joint")
                return 2;
            assert(field == "    rate-low-high2");
            return { x = 0.02, y = -0.065, z = 0.0 };
        }
        if (obj in antennaPositions && prop == "JointPos" && field == "Joint 1")
            return antennaPositions[obj];
        if (obj in antennaPositions && prop == "CfgTweqJoints" && field == "    rate-low-high")
            return { x = 12.0, y = -35.0, z = 35.0 };
        if (prop == "TerrRepOn")
            return "fam\\test\\on";
        if (prop == "TerrRepOff")
            return "fam\\test\\off";
        if (prop == "AI_AlertCap" && field == "Min level")
            return alertFloor;
        if (prop == "HitPoints")
            return hitPoints;
        if (prop == "TrapQVar")
            return questExpressions[obj];
        if (obj == 508 && prop == "Book")
            return routeNote;
        if (prop == "DarkStat")
            return secretFlags;
        throw "Unexpected property " + prop;
    },
    Set = function(obj, prop, field, value) {
        if (prop == "SuspObj" && field == "Is Suspicious")
            doorSuspicion = value;
        else if (prop == "StTweqJoints")
            jointState[field] = value;
        else if (obj == 684 && prop == "JointPos" && field == "Joint 1")
            followerPosition = value;
        else if (prop == "Loot")
            lootProperties[obj][field] = value;
        else
            throw "Unexpected property " + prop;
    },
    SetSimple = function(obj, prop, value) {
        if (obj == 55 && prop == "ModelName")
        {
            orbPlayerModel = value;
            return;
        }
        if (obj == 508 && prop == "Book")
        {
            routeNote = value;
            return;
        }
        if (prop == "AI_Patrol")
        {
            patrolStates[obj] <- value;
            return;
        }
        assert(prop == "Locked");
        if (obj == 161)
            lockedCultivatorGoal = value;
        else
        {
            assert(obj == 897 || obj == 329 || obj == 454);
            locked = value;
        }
    }
};

dofile("campaign/sq_scripts/t2_object_scripts.nut");
dofile("campaign/sq_scripts/t2_quest_devices.nut");
dofile("campaign/sq_scripts/t2_double_button.nut");
dofile("campaign/sq_scripts/t2_manufacturing.nut");
dofile("campaign/sq_scripts/t2_miss15.nut");
dofile("campaign/sq_scripts/t2_gen_ai.nut");
dofile("campaign/sq_scripts/t2_running_interference.nut");
dofile("campaign/sq_scripts/t2_miss4.nut");
dofile("campaign/sq_scripts/t2_inventory_carryover.nut");
dofile("campaign/sq_scripts/t2_gen.nut");
dofile("campaign/sq_scripts/t2_rotate_lever.nut");
dofile("campaign/sq_scripts/t2_scouting_orb.nut");
dofile("campaign/sq_scripts/t2_miss7.nut");
dofile("campaign/sq_scripts/t2_clock.nut");

{
    local priorProperty = Property;
    local minutes = 0;
    local joints = {};
    local clock = BigClockFace();
    clock.self = 860;
    Property = {
        Possessed = function(obj, name) { return true; },
        Get = function(obj, name) { assert(obj == 860 && name == "ScriptTiming"); return minutes; },
        SetSimple = function(obj, name, value) { assert(obj == 860 && name == "ScriptTiming"); minutes = value; },
        Set = function(obj, name, field, value) { assert(obj == 860 && name == "JointPos"); joints[field] <- value; },
    };
    clock.input = { starting = true };
    clock.OnSim();
    assert(joints["Joint 1"] == 0.0 && joints["Joint 2"] == 0.0 && clock.timers[1][1] == 60.0);
    minutes = 718;
    clock.input = { name = "ClockMinute" };
    clock.OnTimer();
    assert(joints["Joint 1"] == 359.5 && joints["Joint 2"] == 354.0);
    clock.OnTimer();
    assert(joints["Joint 1"] == 0.0 && joints["Joint 2"] == 0.0 && minutes == 0);
    Property = priorProperty;
}

{
    local vault = NonAutoDoor();
    local toggles = 0;
    Door.ToggleDoor <- function(obj) { assert(obj == vault.self); ++toggles; };
    doorState = eDoorStatus.kDoorClosed;
    locked = true;
    vault.input = { Abort = false, Frobber = 55 };
    vault.OnFrobWorldEnd();
    assert(toggles == 0);
    locked = false;
    assert(!("OnNowUnlocked" in vault) && toggles == 0);
    vault.OnFrobWorldEnd();
    assert(toggles == 1);
    vault.input.Abort = true;
    vault.OnFrobWorldEnd();
    assert(toggles == 1);
    Door.rawdelete("ToggleDoor");
}

local weatherFlag = null;
local ambientFlags = 0x23;
local rain = RainSound();
local originalConfig = clone Engine;
local originalProperty = Property;
int_ref <- function() { return { value = 0, tointeger = function() { return value; } }; };
Engine.ConfigGetInt <- function(name, ref) {
    assert(name == "render_weather");
    ref.value = weatherFlag;
    return weatherFlag != null;
};
Property = {
    Possessed = function(obj, name) { return obj == rain.self && name == "AmbientHacked"; },
    Get = function(obj, name, field) { return ambientFlags; },
    Set = function(obj, name, field, flags) { ambientFlags = flags; }
};
rain.input = { starting = true };
rain.OnSim();
assert(ambientFlags == 0x27);
weatherFlag = 1;
rain.OnDarkGameModeChange();
assert(ambientFlags == 0x23);
weatherFlag = 0;
rain.OnDarkGameModeChange();
assert(ambientFlags == 0x27);
Property = originalProperty;
Engine = originalConfig;

local font = HealingWaterFont();
local originalDamage = clone Damage;
local originalLink = clone Link;
local fontHeals = 0;
local fontFlow = [];
Damage.Damage <- function(victim, culprit, amount, stim) {
    assert(victim == 55 && culprit == font.self && amount == -4);
    ++fontHeals;
};
Link.BroadcastOnAllLinks = function(obj, event, relation) {
    assert(obj == font.self && relation == "~ParticleAttachement");
    fontFlow.append(event);
};
font.input = { Frobber = 55, Abort = true };
font.OnFrobWorldEnd();
assert(fontHeals == 0);
font.input.Abort = false;
font.OnFrobWorldEnd();
font.OnFrobWorldEnd();
assert(fontHeals == 1 && font.timers[font.GetData("RechargeTimer")][1] == 180.0);
assert(sent.pop()[1] == "TurnOff" && fontFlow[0] == "TurnOff");
font.input = { name = "Recharged" };
font.OnTimer();
assert(sent.pop()[1] == "TurnOn" && fontFlow[1] == "TurnOn");
font.input = { Frobber = 55, Abort = false };
font.OnFrobWorldEnd();
assert(fontHeals == 2 && sent.pop()[1] == "TurnOff");
Damage = originalDamage;
Link = originalLink;

local noiseArrow = T2PlayNoisemaker();
noiseArrow.self = 850;
local guard = ReactsNoisemakers();
local originalObject = clone Object;
local originalSound = clone Sound;
local originalAI = clone AI;
local originalReaction = ActReact.React;
local attracted = [];
local soundCalls = 0;
local haltCalls = 0;
local emitterStopped = false;
local soundSignal = "noisemaker";
Object.Named = function(name) { return name == "noisemaker" ? -1054 : 0; };
Object.Exists <- function(obj) { return obj == 850 || obj == 851; };
Property = { Set = function(obj, name, field, value) {
    assert(obj == -1054 && name == "AI_SndType" && field == "Signal");
    soundSignal = value;
} };
Sound.PlaySchemaAtObject <- function(source, schema, position) {
    assert(source == 850 && schema == -1054 && position == 850 && soundSignal == "noisemaker850");
    ++soundCalls;
};
Sound.HaltSchema <- function(obj) { assert(obj == 850); ++haltCalls; };
eAIScriptSpeed <- { kNormalSpeed = 1 };
eAIActionPriority <- { kNormalPriorityAction = 1 };
AI.MakeGotoObjLoc <- function(obj, target, speed, priority, data) {
    assert(obj == guard.self && speed == 1 && priority == 1 && data == null);
    attracted.append(target);
};
eTweqType.kTweqTypeEmitter <- 5;
eTweqDo.kTweqDoHalt <- 2;
ActReact.React = function(reaction, strength, obj, source, type, action) {
    assert(reaction == "tweq_control" && obj == 850 && type == 5 && action == 2);
    emitterStopped = true;
};
noiseArrow.OnBeginScript();
noiseArrow.OnPhysCollision();
noiseArrow.OnPhysCollision();
noiseArrow.OnPhysMadeNonPhysical();
assert(soundCalls == 1 && emitterStopped);
foreach (signal in ["noisemaker", "noisemakerABC", "noisemaker850garbage", "noisemaker999", soundSignal, soundSignal,
    "noisemaker851", "noisemaker850"])
{
    guard.input = { signal = signal };
    guard.OnSignalAI();
}
assert(attracted.len() == 3 && attracted[0] == 850 && attracted[1] == 851 && attracted[2] == 850);
noiseArrow.input = { containee = 851 };
noiseArrow.OnContainer();
assert(haltCalls == 0);
noiseArrow.input.containee = 850;
noiseArrow.OnContainer();
noiseArrow.OnPhysCollision();
assert(soundCalls == 2 && haltCalls == 1);
noiseArrow.OnEndScript();
assert(haltCalls == 2 && !noiseArrow.IsDataSet("Playing"));
Object = originalObject;
Sound = originalSound;
AI = originalAI;
Property = originalProperty;
ActReact.React = originalReaction;

local bankLinks = clone Link;
local bankSounds = clone Sound;
local patrol = HackOnConvDone();
patrol.self = 326;
local watchpoints = {};
Link.GetAll = function(relation, obj) {
    assert(relation == "ScriptParams" && obj == 326);
    return [320, 321, 322, 323];
};
Link.AnyExist <- function(relation, obj, target) { return target in watchpoints; };
Link.Create = function(relation, obj, target) {
    assert(relation == "AIWatchObj" && obj == 326 && !(target in watchpoints));
    watchpoints[target] <- true;
};
patrol.OnConversationDone();
patrol.OnConversationDone();
assert(patrolStates[326] && watchpoints.len() == 4);
Link = bankLinks;

local bankCue = HackTrigSchemaDone();
bankCue.self = 1599;
capacitorIntervals[1599] <- 6;
bankCue.OnTurnOn();
assert(bankCue.timers[1][0] == "TrigNow" && bankCue.timers[1][1] == 6.0);
bankCue.input = { name = "Unrelated" };
local previousOutputs = outputs.len();
bankCue.OnTimer();
assert(outputs.len() == previousOutputs);
bankCue.input.name = "TrigNow";
bankCue.OnTimer();
assert(outputs.pop() == "TurnOn" && outputs.len() == previousOutputs);

local bankLoot = LootVO();
bankLoot.self = 195;
local lootVoiceCount = 0;
lootProperties[449] <- { Gold = 1 };
Sound.PlayVoiceOver <- function(obj, schema) {
    assert(obj == 195 && schema == "gar0703");
    ++lootVoiceCount;
};
bankLoot.input = { time = 0, containee = 449 };
bankLoot.OnContainer();
bankLoot.input = { time = 200, containee = 450 };
bankLoot.OnContainer();
assert(lootVoiceCount == 0);
bankLoot.input.containee = 449;
bankLoot.OnContainer();
assert(lootVoiceCount == 1);
Sound = bankSounds;

local knob = NaggingLever();
knob.self = 77;
local knobProperty = Property;
local knobObject = Object;
local knobPosition = 0.0;
local knobFlags = 0;
Property = {
    Possessed = function(obj, field) { return obj == 77; },
    Get = function(obj, prop, field) {
        if (prop == "StTweqJoints") return knobFlags;
        if (prop == "JointPos") return knobPosition;
        if (field == "Primary Joint") return 1;
        return { x = 0.09, y = 0.0, z = 0.45 };
    }
};
Object = { Named = function(name) { return 0; } };
knob.input = { name = "LeverState" };
knob.OnTimer();
assert(outputs.pop() == "TurnOff");
knobPosition = 0.45;
knob.OnTimer();
assert(outputs.pop() == "TurnOn" && knob.timers[knob.GetData("Poll")][1] == 10.0);
knobFlags = 1;
knob.OnTimer();
assert(outputs.pop() == "TurnOff");
Property = knobProperty;
Object = knobObject;

local bot = RoboSteam();
local steamProperty = Property;
local steamObject = Object;
local steamLinks = Link;
local steamPeriod = 2000;
local steamPhase = 0;
local steamActive = false;
local steamOverride = null;
Property = {
    Possessed = function(obj, name) {
        return name == "CfgTweqBlink" || (obj == 415 && name == "ScriptTiming" && steamOverride != null);
    },
    Get = function(obj, name, field = null) { return name == "ScriptTiming" ? steamOverride : steamPeriod; },
    Set = function(obj, name, field, value) {
        if (field == "Rate") steamPeriod = value;
        else if (field == "Cur Time") steamPhase = value;
    }
};
Object = { InheritsFrom = function(obj, name) { return obj == 415 && name == "RoboSteam"; } };
Link = { GetAll = function(relation, obj) { assert(relation == "~ParticleAttachement"); return [414, 415]; } };
PGroup <- { SetActive = function(obj, enabled) { assert(obj == 415); steamActive = enabled; } };
eTweqType.kTweqTypeFlicker <- 6;
bot.input = { level = eAIScriptAlertLevel.kHighAlert };
bot.OnAlertness();
assert(steamPeriod == 500 && steamPhase == 499);
bot.input = { Type = 6, Op = eTweqOperation.kTweqOpHaltTweq };
bot.OnTweqComplete();
assert(!steamActive && bot.timers.len() == 0);
bot.input.Op = eTweqOperation.kTweqOpFrameEvent;
bot.OnTweqComplete();
steamOverride = 350;
bot.OnTweqComplete();
assert(steamActive && bot.timers.len() == 1 && bot.timers[bot.GetData("SteamTimer")][1] == 0.25);
bot.input = { name = "SteamOff" };
bot.OnTimer();
assert(!steamActive);
bot.input = { level = eAIScriptAlertLevel.kNoAlert };
bot.OnAlertness();
assert(steamPeriod == 2000 && steamPhase == 1999);
Property = steamProperty;
Object = steamObject;
Link = steamLinks;

foreach (crouched in [false, true])
{
    orbCrouched = crouched;
    local orb = CamGrenade();
    orb.StartViewing(55, 9400);
    assert(orbPlayerModel == (crouched ? "garcrh" : "garstd"));
    orbCameraParent = 55;
    orb.input = { name = "CheckOrbView" };
    orb.OnTimer();
    assert(orbPlayerModel == "playbox");
}
assert(orbFlashCount == 2);

local patrolNote = T2QuestBookVariant();
patrolNote.self = 508;
questExpressions[508] <- "cav_patrol";
patrolNote.OnBeginScript();
assert(routeNote == "m15b00");
foreach (route in [1, 2, 3])
{
    Quest.Set("cav_patrol", route);
    patrolNote.OnQuestChange();
    assert(routeNote == "m15b0" + route);
}
patrolNote.OnEndScript();
patrolNote.OnBeginScript();
assert(routeNote == "m15b03", "Resuming must reuse the authored book prefix.");

foreach (obj, delay in { [587] = 120, [273] = 15, [463] = 30 })
{
    local capacitor = T2TrapCapacitor();
    capacitor.self = obj;
    capacitor.OnTurnOff();
    capacitor.OnTurnOn();
    capacitor.OnTurnOn();
    capacitor.OnTurnOff();
    assert(outputs.len() == 2 && outputs[0] == "TurnOff" && outputs[1] == "TurnOn");
    assert(capacitor.timers[1][1] == delay);
    capacitor.input = { name = "Decharge" };
    capacitor.OnTimer();
    assert(outputs.len() == 3 && outputs[2] == "TurnOff");
    capacitor.OnTimer();
    assert(outputs.len() == 3);
    outputs.clear();
}

local patrolGate = T2TrapRequireAll();
patrolGate.self = 731;
trapFlags[731] <- 8;
patrolGate.input = { from = 738 };
patrolGate.OnTurnOn();
patrolGate.OnTurnOff();
assert(outputs.len() == 0 && 738 in requirementActive);
patrolGate.input.from = 999;
patrolGate.OnTurnOn();
assert(outputs.len() == 0, "An unrelated source cannot satisfy either required input.");
patrolGate.input.from = 508;
patrolGate.OnTurnOn();
patrolGate.OnTurnOn();
patrolGate.OnTurnOff();
assert(outputs.len() == 2 && outputs[0] == "TurnOn" && outputs[1] == "TurnOn" && 508 in requirementActive);
trapFlags[731] = 0;
patrolGate.OnTurnOff();
assert(outputs.len() == 3 && outputs[2] == "TurnOff" && !(508 in requirementActive));
outputs.clear();

{
    local originalLink = Link;
    local originalObject = Object;
    local originalProperty = Property;
    local contained = true;
    local owned = false;
    local visible = false;
    local moves = 0;
    local release = T2TrapRelease();
    release.self = 935;
    vector <- function() { return {x = 0, y = 0, z = 0}; };
    Link = {
        GetAll = function(relation, obj) { return relation == "Contains" && contained ? [374] : []; },
        AnyExist = function(relation, from, to) { return relation == "Contains" ? contained : owned; },
        Create = function(relation, from, to) { assert(relation == "Owns" && from == 935 && to == 374); owned = true; }
    };
    Object = {
        Teleport = function(obj, point, facing, reference) { assert(obj == 374 && reference == 935); ++moves; }
    };
    Property = {
        Possessed = function(obj, property) { return property == "TrapFlags"; },
        Get = function(obj, property) { return 8; },
        SetSimple = function(obj, property, value) { assert(obj == 374 && property == "HasRefs"); visible = value; }
    };
    Container <- {
        Remove = function(obj, from) { assert(obj == 374 && from == 935); contained = false; }
    };
    locked = true;
    release.OnTurnOn();
    assert(contained && !owned && moves == 0);
    locked = false;
    release.OnTurnOn();
    release.OnTurnOff();
    release.OnTurnOn();
    assert(!contained && owned && visible && moves == 1, "NoOff must keep the real letter released.");
    getroottable().rawdelete("Container");
    getroottable().rawdelete("vector");
    Property = originalProperty;
    Object = originalObject;
    Link = originalLink;
}

local bookLatch = T2SetQuestDigits();
bookLatch.self = 834;
trapFlags[834] <- 8;
questExpressions[834] <- "!8:LibBooks";
Quest.Set("LibBooks", 4);
bookLatch.OnTurnOn();
bookLatch.OnTurnOff();
assert(Quest.Get("LibBooks") == 12, "Leaving an authored NoOff reader preserves its bit.");
trapFlags[834] = 0;
bookLatch.OnTurnOff();
assert(Quest.Get("LibBooks") == 4, "Off clears only this receiver's bits.");
local pickpocketFix = T2SetQuestDigits();
pickpocketFix.self = 1438;
questExpressions[1438] <- "-1:DrSPocketCnt";
Quest.Set("DrSPocketCnt", 3);
pickpocketFix.OnTurnOn();
assert(Quest.Get("DrSPocketCnt") == 2);
pickpocketFix.OnTurnOff();
assert(Quest.Get("DrSPocketCnt") == 3);

local bookSwitch = T2BookLever();
bookSwitch.self = 1144;
trapFlags[1144] <- 2;
jointState.AnimS = 0;
bookSwitch.OnTarget_();
assert(!bookSwitch.reply);
bookSwitch.OnTurnOff();
assert(outputs.len() == 0 && jointState.AnimS == 3);
bookSwitch.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpHaltTweq };
bookSwitch.OnTweqComplete();
assert(outputs.len() == 0);
jointState.AnimS = 2;
bookSwitch.OnTweqComplete();
bookSwitch.OnTweqComplete();
assert(outputs.len() == 1 && outputs[0] == "TurnOn");
bookSwitch.OnTarget_();
assert(bookSwitch.reply);
bookSwitch.OnTurnOn();
assert(jointState.AnimS == 1);
bookSwitch.OnBeginScript();
jointState.AnimS = 0;
bookSwitch.input = { name = "T2FixtureCompletion" };
bookSwitch.OnTimer();
assert(outputs.len() == 2 && outputs[1] == "TurnOff");
outputs.clear();
jointState.AnimS = 0;

class TestOdometer extends Odometer
{
    advances = null;

    function Advance(playClick)
    {
        advances.append(playClick);
        if (!playClick)
        {
            SetData("Moving", true);
            jointState.AnimS = 1;
        }
    }
}

local vaultDisplay = TestOdometer();
vaultDisplay.self = 1062;
vaultDisplay.advances = [];
vaultDisplay.input = { starting = true };
vaultDisplay.SetData("Moving", true);
jointState.AnimS = 1;
vaultDisplay.OnSim();
assert(vaultDisplay.advances.len() == 0 && vaultDisplay.IsDataSet("Moving"));
jointState.AnimS = 0;
vaultDisplay.OnSim();
assert(vaultDisplay.advances.len() == 1 && !vaultDisplay.advances[0]);
vaultDisplay.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpFrameEvent };
vaultDisplay.OnTweqComplete();
vaultDisplay.input.Op = eTweqOperation.kTweqOpHaltTweq;
vaultDisplay.OnTweqComplete();
assert(vaultDisplay.advances.len() == 1 && vaultDisplay.IsDataSet("Moving"));
jointState.AnimS = 0;
vaultDisplay.input.Op = eTweqOperation.kTweqOpFrameEvent;
vaultDisplay.OnTweqComplete();
assert(vaultDisplay.advances.len() == 1 && vaultDisplay.IsDataSet("Moving"));
vaultDisplay.input.Op = eTweqOperation.kTweqOpHaltTweq;
vaultDisplay.OnTweqComplete();
vaultDisplay.OnTweqComplete();
assert(vaultDisplay.advances.len() == 2 && vaultDisplay.advances[1] && !vaultDisplay.IsDataSet("Moving"));

patrolTargets <- { [454] = [223], [861] = [860], [1894] = [1070] };
trapFlags[454] <- 9;
local introPatrol = T2LinkedPatrolTrap();
introPatrol.self = 454;
introPatrol.OnTurnOff();
assert(!(223 in patrolStates));
introPatrol.OnTurnOn();
assert(patrolStates[223] && locked);
locked = false;
trapFlags[1894] <- 8;
local streetPatrol = T2LinkedPatrolTrap();
streetPatrol.self = 861;
streetPatrol.OnTurnOn();
assert(patrolStates[860] && !(861 in patrolStates));
streetPatrol.OnTurnOff();
assert(!patrolStates[860]);
local excavationPatrol = T2LinkedPatrolTrap();
excavationPatrol.self = 1894;
excavationPatrol.OnTurnOn();
excavationPatrol.OnTurnOff();
assert(patrolStates[1070] && !patrolStates[860]);

local carryPurse = LastMissionLoot();
carryPurse.self = 1568;
Quest.Set("total_loot", 450);
carryPurse.OnDifficulty();
assert(lootProperties[1568].Gold == 450 && lootProperties[1568].Gems == 0 && lootProperties[1568].Art == 0);
lootProperties[1568].Gems = 12;
lootProperties[1568].Art = 17;
lootProperties[1568].Special = 1;
carryPurse.OnDifficulty();
assert(lootProperties[1568].Gold == 450 && lootProperties[1568].Gems == 0 &&
    lootProperties[1568].Art == 0 && lootProperties[1568].Special == 1);
assert(Quest.Get("total_loot") == 450, "Trail of Blood's goal adjustment still needs the carried total.");
Quest.Set("total_loot", 0);
carryPurse.self = 858;
carryPurse.OnDifficulty();
assert(destroyedObjects.len() == 1 && destroyedObjects[0] == 858 && !(858 in lootProperties));

// The live Expert save has the native count but never reached the goal receiver.
questExpressions[163] <- ">7:DrSKnockout";
questExpressions[164] <- "=1:goal_state_6";
local knockouts = T2MatchQuestDigits();
knockouts.self = 163;
local knockoutGoal = T2CompleteQuestGoal();
knockoutGoal.self = 164;
knockouts.input = { starting = true };
Quest.Set("drsknockout", 7);
Quest.Set("goal_visible_6", 1);
knockouts.OnSim();
assert(outputs.len() == 0 && Quest.Get("goal_state_6") == 0);
Quest.Set("drsknockout", 8);
knockouts.OnQuestChange();
knockouts.OnQuestChange();
assert(outputs.len() == 1 && outputs[0] == "TurnOn");
knockoutGoal.OnTurnOn();
knockoutGoal.OnTurnOff();
assert(Quest.Get("goal_state_6") == 1, "The eighth knockout must complete the Expert goal permanently.");

Quest.Set("goal_visible_6", 0);
Quest.Set("goal_state_6", 2);
knockoutGoal.OnTurnOn();
assert(Quest.Get("goal_state_6") == 2, "The inactive lower-difficulty goal must stay inactive.");
Quest.Set("goal_visible_6", 1);
Quest.Set("goal_state_6", 0);
Quest.Set("drsknockout", 14);
knockouts.ClearData("Matched");
knockouts.OnSim();
assert(outputs.len() == 2 && outputs[1] == "TurnOn", "Simulation start must evaluate the saved statistic.");
knockoutGoal.OnTurnOn();
assert(Quest.Get("goal_state_6") == 1);
outputs.clear();

foreach (difficulty, limit in [5, 2, 0])
{
    local casualties = T2FramedCasualties();
    casualties.self = 720;
    Quest.Set("difficulty", difficulty);
    Quest.Set("casualty_limit_" + difficulty, limit);
    for (local goal = 1; goal <= 3; ++goal)
    {
        Quest.Set("goal_visible_" + goal, goal == difficulty + 1 ? 1 : 0);
        Quest.Set("goal_state_" + goal, goal == difficulty + 1 ? 0 : 2);
    }
    local activeGoal = "goal_state_" + (difficulty + 1);
    Quest.Set("DrSKnockout", limit);
    casualties.OnQuestChange();
    assert(Quest.Get(activeGoal) == 0);
    casualties.input = { message = "J'Accuse", from = 81 };
    metaproperties["M-WasKnockedOut"] <- true;
    casualties.OnMessage();
    assert(Quest.Get(activeGoal) == 0, "Finishing an already-counted target must not add another casualty.");
    metaproperties.rawdelete("M-WasKnockedOut");
    casualties.OnMessage();
    assert(Quest.Get(activeGoal) == 3);
    for (local goal = 1; goal <= 3; ++goal)
        assert(Quest.Get("goal_state_" + goal) == (goal == difficulty + 1 ? 3 : 2));
}

Quest.Set("goal_state_3", 0);
Quest.Set("DrSKnockout", 1);
local resumedFramed = T2FramedCasualties();
resumedFramed.input = { starting = true };
resumedFramed.OnSim();
assert(Quest.Get("goal_state_3") == 3, "Simulation start must check existing knockouts.");
questValues.clear();

questExpressions[737] <- ">0:DrSInnocent";
questExpressions[738] <- "=3:goal_state_4";
questExpressions[1337] <- "=3:Goal_State_9";
questExpressions[985] <- "=3:goal_state_0";
local innocentTrigger = T2MatchQuestDigits();
innocentTrigger.self = 737;
innocentTrigger.OnQuestChange();
assert(outputs.len() == 0);
Quest.Set("DrSInnocent", 1);
innocentTrigger.OnQuestChange();
assert(outputs.len() == 1 && outputs[0] == "TurnOn");
outputs.clear();

foreach (target in [[738, 4, 1], [1337, 9, 1], [985, 0, 2]])
{
    local failure = T2FailQuestGoal();
    failure.self = target[0];
    local goal = target[1];
    local state = "goal_state_" + goal;
    Quest.Set("goal_visible_" + goal, 1);
    Quest.Set("goal_min_diff_" + goal, 1);
    if (target[2] == 1)
        Quest.Set("goal_max_diff_" + goal, 1);
    for (local difficulty = 0; difficulty <= 2; ++difficulty)
    {
        Quest.Set("difficulty", difficulty);
        Quest.Set(state, 0);
        failure.OnTurnOn();
        failure.OnTurnOff();
        assert(Quest.Get(state) == (difficulty >= 1 && difficulty <= target[2] ? 3 : 0));
    }
    Quest.Set("difficulty", 1);
    Quest.Set("goal_visible_" + goal, 0);
    Quest.Set(state, 0);
    failure.OnTurnOn();
    assert(Quest.Get(state) == 0);
}
questValues.clear();

dofile("campaign/sq_scripts/t2_shipping.nut");
questExpressions[290] <- ">417:spice_count";
questExpressions[278] <- "=1:goal_state_3";
Quest.Set("spice_count", 413);
Quest.Set("goal_visible_3", 1);
local spiceCounter = T2ShippingSpiceCounter();
spiceCounter.self = 282;
local spiceTrigger = T2MatchQuestDigits();
spiceTrigger.self = 290;
local spicePickup = T2ShippingSpicePickup();
spicePickup.self = 283;
spicePickup.input = { Abort = false, Frobber = 99 };
spicePickup.OnFrobWorldEnd();
assert(posted.len() == 0);
spicePickup.input = { Abort = true, Frobber = 55 };
spicePickup.OnFrobWorldEnd();
assert(posted.len() == 0);
spicePickup.input.Abort = false;
spicePickup.OnFrobWorldEnd();
assert(posted[0][0] == 282 && posted[0][1] == "SpiceCollected" && posted[0][2] == 283);
posted.clear();
spiceCounter.input = { data = 1950 };
spiceCounter.OnSpiceCollected();
assert(Quest.Get("spice_count") == 413);
foreach (index, bag in [283, 287, 284, 285, 280])
{
    spiceCounter.input = { data = bag };
    spiceCounter.OnSpiceCollected();
    spiceCounter.OnSpiceCollected();
    spiceTrigger.OnQuestChange();
    assert(Quest.Get("spice_count") == 414 + index);
    assert(outputs.len() == (index == 4 ? 1 : 0));
}
local spiceGoal = T2CompleteQuestGoal();
spiceGoal.self = 278;
spiceGoal.OnTurnOn();
assert(Quest.Get("goal_state_3") == 1 && Quest.Get("spice_count") == 418);
outputs.clear();

dofile("campaign/sq_scripts/t2_miss16.nut");
local antenna = AntennaManager();
antenna.input = { starting = true };
trapFlags[897] <- 1;
Quest.Set("num_antenna_norm", 5);
Quest.Set("num_antenna_hard", 6);
Quest.Set("num_antenna_exp", 7);
for (local goal = 1; goal <= 5; ++goal)
{
    local reader = goal < 3 ? T2SetQuestDigits() : T2RevealQuestGoal();
    reader.self = 891 + goal;
    questExpressions[reader.self] <- "=1:goal_visible_" + goal;
    blueprintTargets.append(reader);
    if (goal >= 3)
    {
        Quest.Set("goal_min_diff_" + goal, goal - 3);
        Quest.Set("goal_max_diff_" + goal, goal - 3);
    }
}
local blueprintGoal = T2CompleteQuestGoal();
blueprintGoal.self = 898;
questExpressions[898] <- "=1:goal_state_0";
blueprintTargets.append(blueprintGoal);
for (local difficulty = 0; difficulty <= 2; ++difficulty)
{
    local current = 3 + difficulty;
    Quest.Set("difficulty", difficulty);
    Quest.Set("goal_visible_0", 1);
    Quest.Set("goal_state_0", 0);
    for (local goal = 1; goal <= 5; ++goal)
    {
        Quest.Set("goal_visible_" + goal, 0);
        Quest.Set("goal_state_" + goal, goal >= 3 && goal != current ? 1 : 0);
    }
    antenna.OnSim();
    locked = false;
    outputs.clear();
    local plans = T2TrapRelay();
    plans.self = 897;
    plans.OnTurnOn();
    assert(Quest.Get("goal_state_0") == 1 && locked);
    for (local goal = 1; goal <= 5; ++goal)
        assert(Quest.Get("goal_visible_" + goal) == (goal <= 2 || goal == current ? 1 : 0));
    plans.OnTurnOn();
    assert(outputs.len() == 1, "Re-reading the plans must not replay the original one-shot outputs.");

    // Both settled endpoints can report AnimS zero in the remaster.
    jointState.AnimS = 0;
    antennaLinks.clear();
    antennaPositions.clear();
    for (local index = 0; index < 8; ++index)
    {
        local id = 765 + index;
        antennaLinks.append(id);
        antennaPositions[id] <- index < 4 + difficulty ? -35.0 : 35.0;
    }
    antenna.OnTurnOn();
    assert(Quest.Get("goal_state_" + current) == 0);
    local finalLever = 769 + difficulty;
    antennaPositions[finalLever] = -34.0;
    antenna.OnTurnOn();
    assert(Quest.Get("goal_state_" + current) == 0);
    antennaPositions[finalLever] = -35.0;
    antenna.OnTurnOn();
    assert(Quest.Get("goal_state_" + current) == 1);
    antennaPositions[finalLever] = 35.0;
    antenna.OnTurnOff();
    assert(Quest.Get("goal_state_" + current) == 0);
    for (local goal = 3; goal <= 5; ++goal)
        if (goal != current)
            assert(Quest.Get("goal_state_" + goal) == 2, "Other antenna variants must stay disabled.");
}
locked = false;
outputs.clear();

local door = SecurityDoor();
door.input = { starting = true };
door.OnSim();
door.OnDoorOpen();
assert(doorSuspicion, "Opening an initially closed door must look suspicious.");
doorState = eDoorStatus.kDoorOpen;
door.OnSim();
door.OnDoorClose();
assert(!doorSuspicion, "A resumed simulation must retain the door's initial state.");
door = SecurityDoor();
door.input = { starting = true };
doorState = eDoorStatus.kDoorOpening;
door.OnSim();
door.OnDoorClose();
assert(doorSuspicion, "Closing a door that began opening must look suspicious.");
door.OnDoorOpen();
assert(!doorSuspicion, "Reopening the door must clear its suspicious flag.");

local button = DoubleButton();
jointState.AnimS = 0;
jointState.Joint2AnimS = 0;
button.input = { Abort = false };
button.OnFrobWorldEnd();
assert(jointState.Joint1AnimS == 3 && jointState.Joint2AnimS == 3);
assert(outputs.len() == 0, "Button output must wait for the joints.");
button.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpFrameEvent,
    Dir = eTweqDirection.kTweqDirReverse };
button.OnTweqComplete();
assert(outputs.len() == 0, "Frame events must leave the light in its previous state.");
button.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpHaltTweq,
    Dir = eTweqDirection.kTweqDirForward };
button.OnTweqComplete();
assert(outputs.len() == 0, "A halted follower must leave the target alone while the primary moves.");
jointState.AnimS = 2;
button.OnTweqComplete();
assert(outputs.len() == 1 && outputs[0] == "TurnOff");
button.input = { Submod = 4, collObj = 50 };
button.OnPhysCollision();
assert(jointState.AnimS == 2, "A creature must not activate the button.");
button.input = { Submod = 4, collObj = 51 };
locked = true;
button.OnPhysCollision();
assert(jointState.AnimS == 2, "A locked button must stay in place.");
locked = false;
button.OnPhysCollision();
assert(jointState.Joint1AnimS == 1 && jointState.Joint2AnimS == 1);
button.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpHaltTweq,
    Dir = eTweqDirection.kTweqDirForward };
jointState.AnimS = 0;
button.OnTweqComplete();
assert(outputs.len() == 2 && outputs[1] == "TurnOn");

outputs.clear();
jointState.AnimS = 0;
local framedLight = DoubleButton();
framedLight.self = 684;
framedLight.OnBeginScript();
assert(followerPosition == fixturePosition && outputs.len() == 0, "An old pose can be aligned without toggling the lamp.");
framedLight.input = { Abort = false };
framedLight.OnFrobWorldEnd();
fixturePosition = -0.045;
jointState.AnimS = 0;
framedLight.input = { Type = eTweqType.kTweqTypeJoints, Op = eTweqOperation.kTweqOpHaltTweq };
framedLight.OnTweqComplete();
framedLight.OnTweqComplete();
assert(outputs.len() == 0, "An interrupted joint stroke must not send an output.");
fixturePosition = -0.065;
foreach (forward in [true, false, true, false])
{
    framedLight.input = { Abort = false };
    framedLight.OnFrobWorldEnd();
    assert(jointState.AnimS == (forward ? 1 : 3));
    assert(jointState.Joint1AnimS == jointState.Joint2AnimS);
    fixturePosition = forward ? 0.0 : -0.065;
    // The captured remaster state after a halt has the opposite direction bit.
    jointState.AnimS = forward ? 2 : 0;
    framedLight.input = { name = "T2FixtureCompletion" };
    framedLight.OnTimer();
    assert(outputs.top() == (forward ? "TurnOn" : "TurnOff"));
}
assert(outputs.len() == 4);
framedLight.OnEndScript();
outputs.clear();

{
    local priorProperty = Property;
    local priorReact = ActReact;
    local priorLink = Link;
    local angleFlags = 0;
    local starts = false;
    local proxyMessages = [];
    local rotate = T2RotateLever();
    rotate.self = 1579;
    eTweqType.kTweqTypeRotate <- 3;
    Property = {
        Possessed = function(obj, property) { return obj == 1595 ? property == "StTweqJoints" : property == "StTweqRot"; },
        Get = function(obj, property, field) { return angleFlags; }
    };
    ActReact = {
        React = function(name, intensity, obj, stim, kind, action) {
            assert(obj == 1579 && kind == eTweqType.kTweqTypeRotate);
            if (starts) angleFlags = action == eTweqDo.kTweqDoForward ? 1 : 3;
        }
    };
    Link = {
        GetAll = function(relation, obj) { assert(relation == "~FrobProxy"); return [1595]; },
        BroadcastOnAllLinks = function(obj, event, relation) { proxyMessages.append(event); }
    };
    sent.clear();
    rotate.OnTurnOn();
    assert(sent.len() == 0 && !rotate.IsDataSet("PendingRotateOutput"));
    starts = true;
    rotate.OnTurnOn();
    assert(sent.len() == 1 && sent[0][1] == "GoForward");
    rotate.input = { Type = eTweqType.kTweqTypeRotate, Op = eTweqOperation.kTweqOpFrameEvent };
    rotate.OnTweqComplete();
    assert(proxyMessages.len() == 0);
    rotate.input.Op = eTweqOperation.kTweqOpHaltTweq;
    rotate.OnTweqComplete();
    rotate.OnTweqComplete();
    assert(proxyMessages.len() == 1 && proxyMessages[0] == "TurnOn");
    rotate.OnTurnOff();
    assert(sent.len() == 2 && sent[1][1] == "GoBackward");
    rotate.OnTweqComplete();
    assert(proxyMessages.len() == 2 && proxyMessages[1] == "TurnOff");
    Property = priorProperty;
    ActReact = priorReact;
    Link = priorLink;
    sent.clear();
}

local onceButton = T2OnceButton();
onceButton.self = 329;
onceButton.OnBeginScript();
onceButton.input = { Abort = true };
onceButton.OnFrobWorldEnd();
onceButton.input = { Submod = 4, collObj = 50 };
onceButton.OnPhysCollision();
assert(outputs.len() == 0 && !locked);
onceButton.input.collObj = 51;
onceButton.OnPhysCollision();
onceButton.input = { Abort = false };
onceButton.OnFrobWorldEnd();
assert(outputs.len() == 1 && outputs[0] == "TurnOn" && locked);
onceButton.OnEndScript();
outputs.clear();
locked = false;

local wallSwitch = T2RILightSwitchJoint();
wallSwitch.self = 440;
wallSwitch.OnBeginScript();
assert(physicsSubscriptions.len() == 1);
wallSwitch.input = { Abort = true };
wallSwitch.OnFrobWorldEnd();
assert(posted.len() == 0);
wallSwitch.input.Abort = false;
locked = true;
wallSwitch.OnFrobWorldEnd();
locked = false;
assert(posted.len() == 0);
wallSwitch.OnFrobWorldEnd();
assert(posted.len() == 1 && posted[0][1] == "T2RIMirrorJoint");
jointState.AnimS = 0;
jointState.Joint1AnimS = 0;
jointState.Joint2AnimS = 0;
wallSwitch.OnT2RIMirrorJoint();
assert(jointState.Joint1AnimS == 0, "A native lever that did not move must leave both joints alone.");
jointState.AnimS = 1;
jointState.Joint2AnimS = 1;
wallSwitch.OnT2RIMirrorJoint();
assert(jointState.Joint1AnimS == 1 && jointState.Joint2AnimS == 1);
jointState.AnimS = 3;
jointState.Joint2AnimS = 3;
wallSwitch.OnT2RIMirrorJoint();
assert(jointState.Joint1AnimS == 3 && jointState.Joint2AnimS == 3);
assert(outputs.len() == 0, "Only the native lever sends the light's ControlDevice message.");
wallSwitch.input = { Submod = 4, collObj = 50 };
wallSwitch.OnPhysCollision();
wallSwitch.input = { Submod = 3, collObj = 51 };
wallSwitch.OnPhysCollision();
assert(sent.len() == 0);
wallSwitch.input = { Submod = 4, collObj = 51 };
wallSwitch.OnPhysCollision();
assert(sent.len() == 1 && sent[0][1] == "Toggle");
wallSwitch.OnEndScript();
assert(physicsSubscriptions.len() == 0);

local hiddenPickup = FrobFind();
hiddenPickup.self = 364;
hiddenPickup.input = { Abort = true };
hiddenPickup.OnFrobWorldEnd();
assert(discoveries.len() == 0);
hiddenPickup.input.Abort = false;
hiddenPickup.OnFrobWorldEnd();
hiddenPickup.OnFrobWorldEnd();
assert(discoveries.len() == 1 && discoveries[0] == 364);

local texture = TrapTexture();
texture.OnTurnOn();
texture.OnTurnOff();
assert(terrainChanges.len() == 2 && terrainChanges[0][0] == terrainChanges[1][1] &&
    terrainChanges[0][1] == terrainChanges[1][0], "Terrain switch directions must be reversible.");

local cauldron = PhysARContact();
cauldron.input = { contactObj = 0 };
cauldron.OnPhysContactCreate();
cauldron.input = { contactObj = 68 };
cauldron.OnPhysContactCreate();
cauldron.OnPhysContactDestroy();
assert(contacts.len() == 2 && contacts[0][0] == "begin" && contacts[1][0] == "end");
assert(contacts[0][1] == cauldron.self && contacts[0][2] == 68 && contacts[1][2] == 68);

VisitDecal().OnTurnOn();
assert(visited.len() == 2 && visited[0][0] == 1 && visited[0][1] == 0 && visited[1][1] == 11);

outputs.clear();
local cavador = TrigRoomObject();
cavador.input = { FromObjId = 0, ToObjId = 133 };
cavador.OnObjRoomTransit();
cavador.input = { FromObjId = 133, ToObjId = 134 };
cavador.OnObjRoomTransit();
assert(outputs.len() == 1 && outputs[0] == "TurnOn", "Linked subrooms must share one entry.");
cavador.input = { FromObjId = 134, ToObjId = 135 };
cavador.OnObjRoomTransit();
assert(outputs.len() == 2 && outputs[1] == "TurnOff", "Leaving the linked zone must clear the output.");

local cavadorScript = MrCavador();
cavadorScript.self = 792;
local guardWatches = [564, 943];
local originalLinkGetAll = Link.GetAll;
local originalLinkDestroy = Link.Destroy;
Link.GetAll = function(relation, obj) {
    assert(relation == "~AIWatchObj" && obj == 792);
    return guardWatches;
};
Link.Destroy = function(link) {
    local index = guardWatches.find(link);
    assert(index != null);
    guardWatches.remove(index);
};
Quest.Set("goal_state_1", 0);
cavadorScript.input = { mode = 2, previous_mode = 1 };
cavadorScript.OnAIModeChange();
cavadorScript.input = { mode = eAIMode.kAIM_Dead, previous_mode = eAIMode.kAIM_Dead };
cavadorScript.OnAIModeChange();
assert(guardWatches.len() == 2);
cavadorScript.input.previous_mode = 2;
cavadorScript.OnAIModeChange();
assert(guardWatches.len() == 0 && Quest.Get("goal_state_1") == 0);
cavadorScript.OnSlain();
assert(Quest.Get("goal_state_1") == 3);
Quest.Set("goal_state_1", 0);
Link.GetAll = originalLinkGetAll;
Link.Destroy = originalLinkDestroy;

local worker = WorkerRobot();
worker.OnDoISearch_();
assert(worker.reply == 1);
worker.OnDoSearch();
worker.OnDoneATurnAround();
assert(signals.len() == 2 && worker.timers[1][1] == 17.0);
worker.input = { level = eAIScriptAlertLevel.kHighAlert };
worker.OnAlertness();
worker.OnDoneATurnAround();
assert(signals.len() == 2 && !("M-WorkBot-Searching" in metaproperties));
assert("M-WorkBot-CameraOut" in metaproperties);
worker.input = { level = eAIScriptAlertLevel.kNoAlert };
worker.OnAlertness();
worker.OnDoISearch_();
assert(worker.reply == 1);

local robot = RobotSlayScript();
robot.input = { mode = eAIMode.kAIM_Dead };
robot.OnAIModeChange();
hitPoints = 0;
robot.OnAIModeChange();
assert(slays.len() == 1);

local guard = NoticesPlayerBumps();
guard.input = { collObj = 55 };
alertFloor = 1;
guard.OnPhysCollision();
guard.OnPhysCollision();
assert(alertFloor == 2 && guard.timers.len() == 1);
guard.input = { name = "RestoreBumpAlert" };
guard.OnTimer();
assert(alertFloor == 1);
guard.input = { collObj = 55 };
guard.OnPhysCollision();
alertFloor = 3;
guard.input = { name = "RestoreBumpAlert" };
guard.OnTimer();
assert(alertFloor == 3, "Restoring the bump floor must preserve a later high-alert floor.");

dofile("campaign/sq_scripts/t2_miss12.nut");
local casingGuard = AICatchPlayer();
local casingProperty = clone Property;
Property.Possessed = function(obj, prop) { return obj == casingGuard.self && prop == "HitPoints"; };
Quest.Set("goal_state_11", 0);
casingGuard.input = { level = eAIScriptAlertLevel.kModerateAlert };
casingGuard.OnAlertness();
assert(Quest.Get("goal_state_11") == 0);
casingGuard.input.level = eAIScriptAlertLevel.kHighAlert;
casingGuard.OnAlertness();
assert(Quest.Get("goal_state_11") == 3);
Quest.Set("goal_state_11", 0);
casingGuard.input = { mode = eAIMode.kAIM_Dead };
hitPoints = 0;
casingGuard.OnAIModeChange();
assert(Quest.Get("goal_state_11") == 0);
hitPoints = 1;
casingGuard.OnAIModeChange();
assert(Quest.Get("goal_state_11") == 3);
hitPoints = 4;
Property = casingProperty;
questValues.rawdelete("goal_state_11");

local libraryScopes = {};
local libraryQuest = clone Quest;
eQuestDataType <- { kQuestDataCampaign = 1 };
Quest.Set = function(name, value, scope = 0) {
    local key = name.tolower();
    if (!(key in libraryScopes)) libraryScopes[key] <- scope;
    questValues[key] <- value;
};
Quest.Delete <- function(name) {
    libraryScopes.rawdelete(name.tolower());
    questValues.rawdelete(name.tolower());
};
Quest.Delete("LibBooks");
local librarySetup = SetupCampaignQVars();
librarySetup.OnDifficulty();
Quest.Set("LibBooks", 17);
assert(Quest.Get("LibBooks") == 17 && libraryScopes.libbooks == 1);
Quest.Delete("LibBooks");
Quest.Set("LibBooks", 11);
local oldLibrarySetup = SetupCampaignQVars();
oldLibrarySetup.input = { starting = true };
oldLibrarySetup.OnSim();
assert(libraryScopes.libbooks == 0);
oldLibrarySetup.input.starting = false;
oldLibrarySetup.OnSim();
assert(Quest.Get("LibBooks") == 11 && libraryScopes.libbooks == 1);
Quest = libraryQuest;
local masks = M13Goals();
questValues.rawdelete("goal_state_3");
questValues.rawdelete("goal_visible_4");
Quest.Set("T2CasingReadLetter", 0);
masks.OnDifficulty();
assert(Quest.Exists("goal_state_3") && Quest.Get("goal_state_3") == 0,
    "A standalone Masks start needs an open discovery goal before the goal scan.");
assert(Quest.Exists("goal_visible_4") && Quest.Get("goal_visible_4") == 0);
Quest.Set("T2CasingReadLetter", 1);
masks.OnDifficulty();
assert(Quest.Get("goal_state_3") == 1 && Quest.Get("goal_visible_4") == 1,
    "Casing's read letter must complete discovery and reveal collection.");
Quest.Set("goal_state_3", 1);
Quest.Set("goal_state_1", 2);
Quest.Set("goal_state_2", 2);
masks.CompleteOpenGoal("goal_state_1");
masks.CompleteOpenGoal("goal_state_2");
assert(Quest.Get("goal_state_1") == 2 && Quest.Get("goal_state_2") == 2,
    "Picking up masks must preserve disabled difficulty variants.");
Quest.Set("T2CasingReadLetter", 0);
Quest.Set("goal_state_4", 1);
masks.input = { starting = true };
masks.OnSim();
assert(Quest.Get("goal_state_3") == 1 && Quest.Get("goal_visible_4") == 1 && Quest.Get("goal_state_4") == 1,
    "Starting after load must preserve objective progress and visibility.");

questExpressions[930] <- "=1:goal_state_4";
questExpressions[161] <- "=1:goal_visible_4";
trapFlags[161] <- 9;
local cultivatorCollected = T2MatchQuestDigits();
cultivatorCollected.self = 930;
local showCultivator = T2SetQuestDigits();
showCultivator.self = 161;
Quest.Set("goal_visible_4", 0);
Quest.Set("goal_state_4", 0);
outputs.clear();
cultivatorCollected.OnQuestChange();
assert(outputs.len() == 0);
Quest.Set("goal_state_4", 1);
cultivatorCollected.OnQuestChange();
assert(outputs.len() == 1 && outputs[0] == "TurnOn");
showCultivator.OnTurnOn();
showCultivator.OnTurnOff();
assert(Quest.Get("goal_visible_4") == 1, "Picking up the Cultivator before reading the letter must reveal its completed goal.");

dofile("campaign/sq_scripts/t2_miss10.nut");
dofile("campaign/sq_scripts/t2_ambience.nut");
dofile("campaign/sq_scripts/t2_lighting.nut");

local lampMode = 4;
Light <- { GetMode = function(obj) { return lampMode; } };
local gasLamp = T2GasLight();
gasLamp.OnBeginScript();
assert(posted.pop()[1] == "T2UpdateGasFrob");
gasLamp.OnT2UpdateGasFrob();
assert(Object.HasMetaProperty(gasLamp.self, "FrobInert"));
gasLamp.OnWaterStimStimulus();
assert(posted.pop()[1] == "T2UpdateGasFrob");
assert(posted.pop()[1] == "T2CheckDoused");
gasLamp.OnT2CheckDoused();
assert(sent.pop()[1] == "TurnOff");
lampMode = 5;
local sentBeforeDouse = sent.len();
gasLamp.OnT2CheckDoused();
assert(sent.len() == sentBeforeDouse);
gasLamp.OnT2UpdateGasFrob();
assert(!Object.HasMetaProperty(gasLamp.self, "FrobInert"));
gasLamp.input = { Abort = false };
gasLamp.OnFrobWorldEnd();
assert(posted.pop()[1] == "TurnOn");

local ambientNames = { m10sad = -6417, m04tones = -6420, m02orchestra = -6421 };
local ambientFlags = { [-6417] = 0x37f20, [-6420] = 0x37f28, [-6421] = 8 };
local normalNamed = Object.Named;
local normalGet = Property.Get;
local normalSet = Property.Set;
Object.Named = function(name) { return ambientNames.rawin(name) ? ambientNames[name] : 0; };
Property.Get = function(obj, prop, field) {
    assert(prop == "SchPlayParams" && field == "Flags");
    return ambientFlags[obj];
};
local ambientWrites = 0;
Property.Set = function(obj, prop, field, flags) {
    assert(prop == "SchPlayParams" && field == "Flags");
    ambientFlags[obj] = flags;
    ambientWrites++;
};
local bufferedAmbience = T2BufferedAmbience();
bufferedAmbience.OnBeginScript();
bufferedAmbience.OnBeginScript();
assert(ambientFlags[-6417] == 0x37f00 && ambientFlags[-6420] == 0x37f08);
assert(ambientFlags[-6421] == 8 && ambientWrites == 2);
Object.Named = normalNamed;
Property.Get = normalGet;
Property.Set = normalSet;
local socketLocks = { [364] = true, [365] = true };
local carriedRubies = { [487] = true, [696] = true };
local checks = [];
Locked.IsLocked = function(id) { return socketLocks[id]; };
Link.AnyExist <- function(relation, owner, id) {
    return relation == "Contains" && owner == 55 && carriedRubies.rawin(id);
};
eContainsEvent <- { kContainAdd = 0, kContainRemove = 1 };
local villageMap = T2TrailVillageMap();
villageMap.self = 430;
Quest.Set("goal_type_1", 1);
Quest.Set("goal_target_1", 430);
Quest.Set("goal_visible_1", 1);
Quest.Set("goal_state_1", 0);
villageMap.input = { event = eContainsEvent.kContainAdd, container = 70 };
villageMap.OnContained();
assert(Quest.Get("goal_state_1") == 0);
villageMap.input.container = 55;
villageMap.OnContained();
assert(Quest.Get("goal_state_1") == 1);
villageMap.input.event = eContainsEvent.kContainRemove;
villageMap.OnContained();
assert(Quest.Get("goal_state_1") == 1);
Quest.Set("goal_state_1", 0);
villageMap.input = { starting = true };
villageMap.OnSim();
assert(Quest.Get("goal_state_1") == 0);
carriedRubies[430] <- true;
villageMap.OnSim();
assert(Quest.Get("goal_state_1") == 1);
carriedRubies.rawdelete(430);

Object.InheritsFrom = function(id, archetype) {
    return (id == 364 && archetype == "LEyeNoRuby") || (id == 365 && archetype == "REyeNoRuby");
};
Object.Exists <- function(id) { return socketLocks.rawin(id) || carriedRubies.rawin(id); };
Damage.Slay = function(id, culprit) { assert(culprit == 55); carriedRubies.rawdelete(id); };
PostMessage = function(id, name, socket, frobber) {
    assert(name == "T2CheckRubyInsertion");
    checks.append({ data = socket, data2 = frobber });
};

local ruby = T2RubyEyeConsumption();
ruby.self = 696;
ruby.input = { SrcObjId = 696, DstObjId = 365, Frobber = 55, Abort = false };
ruby.OnFrobToolBegin();
ruby.input.Abort = true;
ruby.OnFrobToolEnd();
assert(checks.len() == 0 && carriedRubies.len() == 2, "Canceling a frob must keep both rubies.");
ruby.input.Abort = false;
ruby.input.DstObjId = 719;
ruby.OnFrobToolBegin();
ruby.OnFrobToolEnd();
assert(checks.len() == 0 && carriedRubies.len() == 2, "Only the eye sockets can consume a ruby.");
ruby.input.DstObjId = 365;
ruby.OnFrobToolBegin();
ruby.OnFrobToolEnd();
ruby.input = checks.pop();
ruby.OnT2CheckRubyInsertion();
assert(socketLocks[365] && carriedRubies.len() == 2, "Rejected keys must stay in inventory.");

ruby.input = { SrcObjId = 696, DstObjId = 365, Frobber = 55, Abort = false };
ruby.OnFrobToolBegin();
socketLocks[365] = false;
ruby.OnFrobToolEnd();
ruby.input = checks.pop();
ruby.OnT2CheckRubyInsertion();
ruby.OnT2CheckRubyInsertion();
assert(!socketLocks[365] && socketLocks[364] && !carriedRubies.rawin(696) && carriedRubies.rawin(487));

ruby.self = 487;
ruby.input = { SrcObjId = 487, DstObjId = 365, Frobber = 55, Abort = false };
ruby.OnFrobToolBegin();
ruby.OnFrobToolEnd();
assert(carriedRubies.rawin(487) && checks.len() == 0, "The filled eye must keep the unused ruby.");
ruby.input.DstObjId = 364;
ruby.OnFrobToolBegin();
ruby.OnFrobToolEnd();
socketLocks[364] = false;
ruby.input = checks.pop();
ruby.OnT2CheckRubyInsertion();
assert(!socketLocks[364] && carriedRubies.len() == 0);

// Soulforge's linking hopper consumes ingredients on contact and stores counts.
// Its beacon input is a physical object in the fusing slot until the switch is used.
local forgeObjects = {
    [1973] = "InvGauge", [1974] = "InvGauge", [1978] = "BantamNode",
    [1979] = "BantamNode", [2501] = "HIPStage3", [2502] = "HIPStage3"
};
local forgeOutputs = [];
local nextProduct = 2600;
local failProduct = false;
Object.Exists = function(id) { return id in forgeObjects; };
Object.InheritsFrom = function(id, archetype) { return forgeObjects[id] == archetype; };
Object.Destroy = function(id) { forgeObjects.rawdelete(id); };
Object.Named = function(name) { return name; };
Object.Create <- function(archetype) {
    if (failProduct)
        return 0;
    forgeObjects[++nextProduct] <- archetype;
    return nextProduct;
};
Object.Teleport <- function(item, position, facing, output) {
    forgeOutputs.append([forgeObjects[item], output]);
};
Link.GetAll = function(relation, obj) {
    assert(relation == "ScriptParams");
    return obj == 1921 ? [1922] : [908, 912];
};
LinkTools.LinkGetData = function(link, field) { return link == 912 ? "2" : "1"; };
LinkDest = function(link) { return link; };
Physics.HasPhysics <- function(item) { return false; };
vector <- function(...) { return vargv; };

local linker = LinkingMachine();
linker.self = 1921;
foreach (ingredient in [1973, 1973, 1974, 1978, 1979])
{
    linker.input = { data = ingredient, data2 = 1 };
    linker.OnEnter();
    linker.OnExit();
}
assert(forgeObjects.len() == 2 && linker.Stock("InvGauge") == 2 && linker.Stock("BantamNode") == 2);
failProduct = true;
linker.OnTurnOn();
assert(linker.Stock("InvGauge") == 2 && forgeOutputs.len() == 0);
failProduct = false;
linker.OnTurnOn();
linker.OnTurnOn();
linker.OnTurnOn();
assert(forgeOutputs.len() == 2 && forgeOutputs[1][0] == "RegRound" && forgeOutputs[1][1] == 1922);

local fuser = FusingMachine();
fuser.self = 67;
Quest.Set("goal_state_1", 0);
fuser.input = { data = 2501, data2 = 1 };
fuser.OnEnter();
fuser.OnExit();
fuser.OnTurnOn();
assert(Object.Exists(2501) && Quest.Get("goal_state_1") == 0);
fuser.input = { data = 2502, data2 = 1 };
fuser.OnEnter();
fuser.OnTurnOn();
fuser.OnTurnOn();
assert(!Object.Exists(2502) && Quest.Get("goal_state_1") == 1 &&
    forgeOutputs.len() == 3 && forgeOutputs[2][0] == "HomingIntact" && forgeOutputs[2][1] == 908);

dofile("campaign/sq_scripts/t2_miss6.nut");
local playedCues = [];
Sound.rawset("PlaySchemaAmbient", function(object, schema) { playedCues.append(schema); });
local listener = ListenClosely();
foreach (goal in [0, 1, 2, 3, 6])
    Quest.Set("goal_state_" + goal, 1);
Quest.Set("goal_state_4", 0);
Quest.Set("goal_state_5", 0);
listener.OnQuestChange();
assert(playedCues.len() == 0, "The original exit cue skips the Expert loot goal.");
Quest.Set("goal_state_5", 1);
Quest.Set("goal_state_3", 0);
listener.OnQuestChange();
assert(playedCues.len() == 0, "The key must be returned before the exit cue.");
Quest.Set("goal_state_3", 1);
listener.OnQuestChange();
listener.OnQuestChange();
assert(playedCues.len() == 1 && playedCues[0] == "gar0618");

dofile("campaign/sq_scripts/t2_miss8.nut");
local noteCues = [];
Sound.PlayVoiceOver <- function(source, schema) { noteCues.append([source, schema]); };
Object.Named = function(name) { return name == "Player" ? 55 : 0; };
local courierNote = T2CourierNoteRead();
courierNote.self = 735;
Quest.Set("goal_state_1", 0);
courierNote.OnWorldSelect();
assert(noteCues.len() == 1 && noteCues[0][0] == 735 && noteCues[0][1] == "gar0802");
assert(Quest.Get("goal_state_1") == 0);
courierNote.input = { Abort = true, Frobber = 55 };
courierNote.OnFrobInvEnd();
assert(courierNote.timers.len() == 0 && Quest.Get("goal_state_1") == 0);
courierNote.input.Abort = false;
courierNote.OnFrobInvEnd();
courierNote.OnFrobInvEnd();
assert(courierNote.timers.len() == 1 && noteCues.len() == 1 && Quest.Get("goal_state_1") == 1);
courierNote.input = { name = "ReadCue" };
courierNote.OnTimer();
courierNote.OnTimer();
assert(noteCues.len() == 2 && noteCues[1][0] == 735 && noteCues[1][1] == "gar0804");

local stakeoutLinks = { [827] = null, [823] = "", [825] = "30000", [896] = "",
    [897] = "30000", [898] = "", [997] = "", [299] = "30000" };
Link.GetAll = function(relation, obj) {
    assert(relation == "ScriptParams" && obj == 321);
    return [827, 823, 825, 896, 897, 898, 997, 299];
};
LinkTools.LinkGetData = function(link, field) { return stakeoutLinks[link]; };
PostMessage = function(obj, event, data = null) { posted.append([obj, event, data]); };
local mosley = Moseley();
mosley.self = 321;
posted.clear();
mosley.OnStakeout();
assert(posted.len() == 5 && posted[0][0] == 827 && posted[1][0] == 823 &&
    posted[2][0] == 896 && posted[3][0] == 898 && posted[4][0] == 997);
assert(mosley.timers.len() == 3);
foreach (index, target in [825, 897, 299])
{
    local timer = mosley.timers[index + 1];
    assert(timer[0] == "Stakeout" && timer[1] == 30.0 && timer[2] == target);
}

print("Passed headless objectives, switches, secret pickup, doors, terrain, contact, automap, extraction, AI, ruby, manufacturing and Eavesdropping checks.\n");
