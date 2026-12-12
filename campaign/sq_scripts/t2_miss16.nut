// Sabotage at Soulforge uses the original intercom and bot station wiring.

class TrapDelayer extends SqRootScript
{
    function OnTurnOn() { Delay("TurnOn"); }
    function OnTurnOff() { Delay("TurnOff"); }

    function Delay(event)
    {
        local seconds = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 5;
        SetOneShotTimer("Delay", seconds.tofloat(), event);
    }

    function OnTimer()
    {
        if (message().name == "Delay")
            Link.BroadcastOnAllLinks(self, message().data, "ControlDevice");
    }
}

class TrapAddMetaProp extends SqRootScript
{
    function OnTurnOn()
    {
        local metaproperty = Link.GetOne("ScriptParams", self);
        if (!metaproperty)
            return;

        local donor = LinkDest(metaproperty);
        foreach (link in Link.GetAll("ControlDevice", self))
            Object.AddMetaProperty(LinkDest(link), donor);
    }
}

class OnOffFlame extends SqRootScript
{
    function OnTurnOn()
    {
        Object.AddMetaProperty(self, "LowPeriodHeatSource");
        Property.SetSimple(self, "HasRefs", true);
    }

    function OnTurnOff()
    {
        Object.RemoveMetaProperty(self, "LowPeriodHeatSource");
        Property.SetSimple(self, "HasRefs", false);
    }
}

class AntennaManager extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting)
            return;

        // Old saves may retain the previously revealed objectives for other difficulties.
        for (local goal = 3; goal <= 5; ++goal)
            if (!T2GoalAppliesToDifficulty(goal))
            {
                Quest.Set("goal_visible_" + goal, 0);
                Quest.Set("goal_state_" + goal, 2);
            }
    }

    function OnTurnOn() { CheckAntennas(); }
    function OnTurnOff() { CheckAntennas(); }

    function CheckAntennas()
    {
        local active = 0;
        foreach (link in Link.GetAll("~ControlDevice", self))
        {
            local lever = LinkDest(link);
            if (AntennaEnabled(lever))
                ++active;
        }

        local difficulty = Quest.Get("difficulty");
        local variable = difficulty == 2 ? "num_antenna_exp"
            : difficulty == 1 ? "num_antenna_hard" : "num_antenna_norm";
        local required = Quest.Get(variable);
        if (required <= 0)
            return;

        local state = active >= required ? 1 : 0;
        for (local goal = 3; goal <= 5; ++goal)
        {
            local name = "goal_state_" + goal;
            if (T2GoalAppliesToDifficulty(goal) && Quest.Get(name) <= 1)
                Quest.Set(name, state);
        }

        local voice = Object.Named("AntVORelay");
        if (voice)
            PostMessage(voice, "TurnOn");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] antenna active=" + active + " required=" + required + " state=" + state);
    }

    function AntennaEnabled(lever)
    {
        if (!Property.Possessed(lever, "JointPos") || !Property.Possessed(lever, "CfgTweqJoints"))
            return false;

        // Soulforge's switches all use joint 1 and start at the high (off)
        // endpoint. The remaster can clear AnimS at either physical stop.
        local limits = Property.Get(lever, "CfgTweqJoints", "    rate-low-high");
        local position = Property.Get(lever, "JointPos", "Joint 1");
        local distance = position - limits.y;
        return distance >= -0.01 && distance <= 0.01;
    }
}

// The original beacon key unlocks the socket. TransformLock handles its model.
class Socket extends SqRootScript
{
    function OnNowUnlocked()
    {
        if (Quest.Get("goal_state_2") != 0)
            return;

        Quest.Set("goal_state_2", 1);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] Guiding Beacon installed in socket " + self);
    }
}

class GuidingBeacon extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (message().Abort)
            return;

        local voice = Object.Named("GuidBeacVO");
        if (voice)
            PostMessage(voice, "TurnOn");
    }
}
class Karras extends SqRootScript
{
    function OnTurnOn() { Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice"); }
    function OnTurnOff() { Link.BroadcastOnAllLinks(self, "TurnOff", "ControlDevice"); }
}

class BroadcastSchemaListNoRep extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && Property.Possessed(self, "ScriptTiming") &&
            !IsDataSet("SchemaTimer"))
            ScheduleAnnouncement();
    }

    function OnTimer()
    {
        if (message().name != "FireSchema")
            return;

        ClearData("SchemaTimer");
        ScheduleAnnouncement();
        PostMessage(self, "TurnOn");
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
    }

    function ScheduleAnnouncement()
    {
        local delay = Property.Get(self, "ScriptTiming");
        if (delay > 0)
            SetData("SchemaTimer", SetOneShotTimer("FireSchema", delay * Data.RandInt(80, 120) / 100.0));
    }

    function OnTurnOn()
    {
        local choices = [];
        local unused = [];
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            choices.append(link);
            if (LinkTools.LinkGetData(link, "") != "1")
                unused.append(link);
        }
        if (choices.len() == 0)
            return;

        if (unused.len() == 0)
        {
            foreach (link in choices)
                LinkTools.LinkSetData(link, "", "0");
            unused = choices;
        }

        local selected = unused[Data.RandInt(0, unused.len() - 1)];
        LinkTools.LinkSetData(selected, "", "1");
        SendMessage("LoudspeakerRelay", "PlaySchema", LinkDest(selected));
    }
}

class LoudspeakerRelay extends SqRootScript
{
    function OnPlaySchema()
    {
        local schema = message().data;
        if (schema == 0 || !Object.Exists(schema))
            return;

        local attack = IsAttackSchema(schema);
        if (IsDataSet("CurrentSchema"))
        {
            local previous = GetData("CurrentSchema");
            if (attack || IsAttackSchema(previous))
            {
                if (attack && Engine.ConfigIsDefined("t2compat_trace"))
                    print("[T2Compat miss16] intercom busy with " + Object.GetName(previous));
                return;
            }
            ClearData("CurrentSchema");
            ClearData("SchemaCount");
            local oldName = Object.GetName(previous);
            foreach (link in Link.GetAll("ControlDevice", self))
                Sound.HaltSchema(LinkDest(link), oldName, self);
        }

        local name = Object.GetName(schema);
        local intro = IsIntroName(name);
        if (intro)
            PrepareIntroSample(schema);
        local count = intro ? PlayIntro(schema) : PlayBroadcast(schema);
        if (count > 0)
        {
            SetData("CurrentSchema", schema);
            SetData("SchemaCount", count);
        }
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] intercom " + name + " speakers=" + count);
    }

    function PrepareIntroSample(schema)
    {
        local flags = T2BufferSpeechSchema(schema, "KARRAS_SCRIPTED");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] intro flags " + Object.GetName(schema) + "=" + flags);
    }

    function PlayIntro(schema)
    {
        // One spatial source keeps the opener audible in the remaster's mix.
        local player = Object.Named("Player");
        if (!player)
            return 0;
        local listener = Object.Position(player);
        local speakers = [];
        foreach (link in Link.GetAll("ControlDevice", self))
        {
            local speaker = LinkDest(link);
            if (Object.Exists(speaker))
                speakers.append({ id = speaker, distance = (Object.Position(speaker) - listener).Length() });
        }
        local name = Object.GetName(schema);
        speakers.sort(@(a, b) a.distance <=> b.distance);
        foreach (speaker in speakers)
        {
            if (!Sound.PlaySchemaAtObject(self, name, speaker.id))
                continue;
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss16] intro speaker=" + speaker.id);
            return 1;
        }
        return 0;
    }

    function PlayBroadcast(schema)
    {
        local count = 0;
        foreach (link in Link.GetAll("ControlDevice", self))
            if (Sound.PlaySchemaAtObject(self, schema, LinkDest(link)))
                count++;
        return count;
    }

    function OnSchemaDone()
    {
        if (!IsDataSet("CurrentSchema"))
            return;
        local schema = GetData("CurrentSchema");
        if (message().name.tolower() != Object.GetName(schema).tolower())
            return;

        local remaining = GetData("SchemaCount") - 1;
        if (remaining > 0)
        {
            SetData("SchemaCount", remaining);
            return;
        }
        ClearData("CurrentSchema");
        ClearData("SchemaCount");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] intercom finished " + Object.GetName(schema));
        local next = Link.GetOne("ScriptParams", schema);
        if (next)
            PostMessage(self, "PlaySchema", LinkDest(next));
    }

    function IsIntroName(name)
    {
        return name.len() == 8 && name.slice(0, 7).tolower() == "kar1601";
    }

    function IsAttackSchema(schema)
    {
        return Link.AnyExist("ScriptParams", "KarrasAttack", schema);
    }
}

class BotStationManager extends SqRootScript
{
    function OnTurnOn()
    {
        local door = 0;
        local robots = [];
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local target = LinkDest(link);
            if (Object.InheritsFrom(target, "Robot"))
                robots.append(target);
            else if (door == 0 && Object.InheritsFrom(target, "Door"))
                door = target;
        }
        if (door != 0)
            SendMessage(door, "TurnOn");
        foreach (robot in robots)
            SendMessage(robot, "TurnOn");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] station " + self + " door=" + door + " bots=" + robots.len());
    }
}

class BotStationBot extends SqRootScript
{
    function OnTurnOn()
    {
        local mode = Property.Get(self, "AI_Mode");
        if (mode == eAIMode.kAIM_Dead)
            return;
        if (mode == eAIMode.kAIM_Asleep)
            Property.SetSimple(self, "AI_Mode", eAIMode.kAIM_Normal);
        Property.Set(self, "AI_AlertCap", "Min level", eAIScriptAlertLevel.kHighAlert);

        local timing = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 60.0;
        if (IsDataSet("DeclampTimer"))
            KillTimer(GetData("DeclampTimer"));
        SetData("DeclampTimer", SetOneShotTimer("DeclampAlert", timing.tofloat()));

        local route = Link.GetOne("ControlDevice", self);
        local target = route ? LinkDest(route) : ObjID("Player");
        local started = AI.MakeGotoObjLoc(self, target, eAIScriptSpeed.kFast,
            eAIActionPriority.kNormalPriorityAction, "BotStation");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] bot " + self + " route=" + target + " started=" + started);
    }

    function OnObjActResult()
    {
        if (message().action != eAIAction.kAIGoto || message().result != eAIActionResult.kActionDone ||
            message().actdata != "BotStation")
            return;

        local station = Link.GetOne("~ScriptParams", self);
        if (station && LinkTools.LinkGetData(station, "") == "patrol")
            Property.SetSimple(self, "AI_Patrol", true);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] bot " + self + " reached " + message().target);
    }

    function OnTimer()
    {
        if (message().name == "DeclampAlert")
        {
            ClearData("DeclampTimer");
            Property.Set(self, "AI_AlertCap", "Min level", eAIScriptAlertLevel.kNoAlert);
        }
    }
}
