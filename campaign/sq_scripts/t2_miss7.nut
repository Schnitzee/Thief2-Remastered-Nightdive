// First City Bank and Trust routes camera alarms through the original
// summoner markers, guard route links and door controls.
class GuardSummoner extends SqRootScript
{
    function OnTurnOn()
    {
        Link.BroadcastOnAllLinks(self, "ComeARunnin", "ControlDevice");
    }
}

// The lobby conversation explicitly sends ConversationDone to the guards.
class HackOnConvDone extends SqRootScript
{
    function OnConversationDone()
    {
        Property.SetSimple(self, "AI_Patrol", true);
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local target = LinkDest(link);
            if (!Link.AnyExist("AIWatchObj", self, target))
                Link.Create("AIWatchObj", self, target);
        }
    }
}

// The original second lobby voice cue follows the authored six-second timer.
class HackTrigSchemaDone extends SqRootScript
{
    function OnTurnOn()
    {
        if (Property.Possessed(self, "ScriptTiming"))
            SetOneShotTimer("TrigNow", Property.Get(self, "ScriptTiming").tofloat());
    }

    function OnTimer()
    {
        if (message().name == "TrigNow")
            Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
    }
}

class LootVO extends SqRootScript
{
    function OnContainer()
    {
        if (GetTime() > 0 && Property.Possessed(message().containee, "Loot"))
            Sound.PlayVoiceOver(self, "gar0703");
    }
}

class SummonableGuard extends SqRootScript
{
    function OnComeARunnin()
    {
        local source = message().from;
        if (source == 0 || !Object.Exists(source) || Property.Get(self, "AI_Mode") == eAIMode.kAIM_Dead)
            return;

        if (!Link.AnyExist("Route", self, source))
            Link.Create("Route", self, source);
        if (IsDataSet("ResetAlertTimer"))
        {
            KillTimer(GetData("ResetAlertTimer"));
            ClearData("ResetAlertTimer");
        }
        if (!IsDataSet("RespondTimer") && !IsDataSet("Responding"))
            SetData("RespondTimer", SetOneShotTimer("Respond", 1.0));
    }

    function OnTimer()
    {
        if (message().name == "Respond")
        {
            ClearData("RespondTimer");
            local route = Link.GetOne("Route", self);
            if (!route || Property.Get(self, "AI_Mode") == eAIMode.kAIM_Dead)
                return;

            local marker = LinkDest(route);
            AI.SetMinimumAlert(self, eAIScriptAlertLevel.kHighAlert);
            if (AI.MakeGotoObjLoc(self, marker, eAIScriptSpeed.kFast,
                eAIActionPriority.kNormalPriorityAction, "GuardSummoner"))
            {
                SetData("Responding", true);
                if (Engine.ConfigIsDefined("t2compat_trace"))
                    print("[T2Compat miss7] guard " + self + " responding to " + marker);
            }
            else
                FinishResponse();
        }
        else if (message().name == "ResetAlert")
        {
            ClearData("ResetAlertTimer");
            AI.SetMinimumAlert(self, eAIScriptAlertLevel.kNoAlert);
        }
    }

    function OnObjActResult()
    {
        if (message().action == eAIAction.kAIGoto && message().actdata == "GuardSummoner")
            FinishResponse();
    }

    function FinishResponse()
    {
        ClearData("Responding");
        local routes = [];
        foreach (link in Link.GetAll("Route", self))
            routes.append(link);
        foreach (link in routes)
            Link.Destroy(link);
        SetData("ResetAlertTimer", SetOneShotTimer("ResetAlert", 8.0));
    }
}

class LobbyCamera extends SqRootScript
{
    function OnSlain()
    {
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        SetOneShotTimer("LobbyAlarmOff", 60.0);
    }

    function OnTimer()
    {
        if (message().name == "LobbyAlarmOff")
            Link.BroadcastOnAllLinks(self, "TurnOff", "ControlDevice");
    }
}

class DoorTranslator extends SqRootScript
{
    function OnTurnOn() { Link.BroadcastOnAllLinks(self, "TrapLock", "ControlDevice"); }
    function OnTurnOff() { Link.BroadcastOnAllLinks(self, "TrapUnlock", "ControlDevice"); }
}

class TrapDoorLock extends SqRootScript
{
    function OnTrapLock() { Property.SetSimple(self, "Locked", true); }
    function OnTrapUnlock() { Property.SetSimple(self, "Locked", false); }
}

class CameraKiller extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting || IsDataSet("Selected"))
            return;
        SetData("Selected", true);

        // The mission supplies the number of optional cameras to omit on each difficulty.
        local difficulty = Quest.Get("difficulty");
        local omit = Quest.Get(difficulty > 1 ? "cam_kill_x" : difficulty == 1 ? "cam_kill_h" : "cam_kill_n");
        local cameras = [];
        foreach (link in Link.GetAll("ControlDevice", self))
            cameras.append(LinkDest(link));
        local removed = 0;
        while (removed < omit && cameras.len() > 0)
        {
            local index = Data.RandInt(0, cameras.len() - 1);
            local camera = cameras.remove(index);
            if (Object.Exists(camera))
            {
                RemoveCamera(camera);
                removed++;
            }
        }
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss7] camera setup difficulty=" + difficulty + " omitted=" + removed);
    }

    function RemoveCamera(camera)
    {
        local dependents = [];
        foreach (link in Link.GetAll("ControlDevice", camera))
        {
            local target = LinkDest(link);
            if (Object.InheritsFrom(target, "Turret"))
                dependents.append(target);
        }
        foreach (link in Link.GetAll("~ControlDevice", camera))
        {
            local target = LinkDest(link);
            if (Object.InheritsFrom(target, "Switches"))
                dependents.append(target);
        }
        foreach (link in Link.GetAll("ScriptParams", camera))
            dependents.append(LinkDest(link));
        foreach (object in dependents)
        {
            if (Object.Exists(object))
                Object.Destroy(object);
        }
        Object.Destroy(camera);
    }
}

class AIKillerWork extends SqRootScript
{
    questPrefix = "work_kill_";
    normalEnabled = true;

    function OnSim()
    {
        if (!message().starting || IsDataSet("Selected"))
            return;
        SetData("Selected", true);

        local difficulty = Quest.Get("difficulty");
        if (difficulty == 0 && !normalEnabled)
            return;
        local omit = Quest.Get(questPrefix + (difficulty > 1 ? "x" : difficulty == 1 ? "h" : "n"));
        local choices = [];
        foreach (link in Link.GetAll("ControlDevice", self))
            choices.append(LinkDest(link));
        local removed = 0;
        while (removed < omit && choices.len() > 0)
        {
            local index = Data.RandInt(0, choices.len() - 1);
            local actor = choices.remove(index);
            if (!Object.Exists(actor))
                continue;
            local contents = [];
            foreach (link in Link.GetAll("Contains", actor))
                contents.append(LinkDest(link));
            foreach (item in contents)
                Object.Destroy(item);
            Object.Destroy(actor);
            removed++;
        }
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss7] " + questPrefix + " difficulty=" + difficulty + " omitted=" + removed);
    }
}

class AIKillerLong extends AIKillerWork
{
    questPrefix = "long_kill_";
}

class AIKillerHX extends AIKillerWork
{
    questPrefix = "hx_kill_";
    normalEnabled = false;
}

class DiffBasedKeyDst extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && Quest.Get("difficulty") > 1)
            Property.Set(self, "KeyDst", "LockID", 9);
    }
}

class NaggingLever extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("Poll"))
            SetData("Poll", SetOneShotTimer("LeverState", 0.01));
    }

    function OnTimer()
    {
        if (message().name != "LeverState")
            return;
        ClearData("Poll");
        if (!Property.Possessed(self, "StTweqJoints"))
            return;

        local state = Property.Get(self, "StTweqJoints", "AnimS");
        local endpoint = (state & 1) == 0 ? T2ReadFixtureJointEndpoint(self) : null;
        local on = endpoint != null ? endpoint : (state & 2) != 0;
        Link.BroadcastOnAllLinks(self, on ? "TurnOn" : "TurnOff", "ControlDevice");
        local player = Object.Named("Player");
        local near = player && (Object.Position(player) - Object.Position(self)).Length() <= 50.0;
        SetData("Poll", SetOneShotTimer("LeverState", near ? 0.01 : 10.0));
    }
}

class SmoothRelay extends SqRootScript
{
    function OnTurnOn()
    {
        if (!IsDataSet("On") && !IsDataSet("Pending"))
            SetData("Pending", SetOneShotTimer("Stable", 0.25));
    }

    function OnTurnOff()
    {
        if (IsDataSet("Pending"))
        {
            KillTimer(GetData("Pending"));
            ClearData("Pending");
        }
        ClearData("On");
    }

    function OnTimer()
    {
        if (message().name != "Stable" || !IsDataSet("Pending"))
            return;
        ClearData("Pending");
        SetData("On", true);
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
    }
}

class IveBeenFrobbed extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            Link.BroadcastOnAllLinks(self, "IveBeenFrobbed", "ControlDevice");
    }
}

class FrobTracker extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("Timeout") && !IsDataSet("Triggered"))
            SetData("Timeout", SetOneShotTimer("FrobLimit", 8.0 * 60 * 60));
    }

    function OnIveBeenFrobbed()
    {
        if (IsDataSet("Triggered"))
            return;
        local count = IsDataSet("Count") ? GetData("Count") + 1 : 1;
        SetData("Count", count);
        if (count >= 60)
        {
            if (IsDataSet("Timeout"))
                KillTimer(GetData("Timeout"));
            Trigger();
        }
    }

    function OnTimer()
    {
        if (message().name == "FrobLimit" && !IsDataSet("Triggered"))
            Trigger();
    }

    function Trigger()
    {
        ClearData("Timeout");
        SetData("Triggered", true);
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
    }
}

// The Bank cylinder and the copy in Blackmail share this inventory script.
class TheRecording extends SqRootScript
{
    function OnFrobInvEnd()
    {
        if (!message().Abort)
            PlayRecording();
    }

    function PlayRecording()
    {
        if (IsDataSet("Playing"))
            return;
        local link = Link.GetOne("SoundDescription", self);
        if (!link)
            return;

        local schema = LinkDest(link);
        SetData("Playing", Object.GetName(schema));
        if (!Sound.PlaySchemaAmbient(self, schema))
            ClearData("Playing");
        else if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat recording] started " + GetData("Playing"));
    }

    function OnSchemaDone()
    {
        if (IsDataSet("Playing") && GetData("Playing").tolower() == message().name.tolower())
        {
            ClearData("Playing");
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat recording] finished " + message().name);
        }
    }
}
