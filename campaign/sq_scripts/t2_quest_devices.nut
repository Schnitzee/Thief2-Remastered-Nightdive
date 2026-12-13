class TrapNonFinalComplete extends SqRootScript
{
    function OnBeginScript()
    {
        for (local goal = 0; goal <= 20; ++goal)
        {
            Quest.SubscribeMsg(self, "goal_state_" + goal);
            Quest.SubscribeMsg(self, "goal_visible_" + goal);
        }
    }

    function OnEndScript()
    {
        for (local goal = 0; goal <= 20; ++goal)
        {
            Quest.UnsubscribeMsg(self, "goal_state_" + goal);
            Quest.UnsubscribeMsg(self, "goal_visible_" + goal);
        }
    }

    function OnQuestChange()
    {
        local ready = OnlyFinalGoalsRemain();
        if (ready == IsDataSet("Ready"))
            return;

        if (ready)
            SetData("Ready", true);
        else
            ClearData("Ready");
        Link.BroadcastOnAllLinks(self, ready ? "TurnOn" : "TurnOff", "ControlDevice");
    }

    function OnlyFinalGoalsRemain()
    {
        for (local goal = 0; goal <= 20; ++goal)
        {
            if (!Quest.Get("goal_visible_" + goal) || Quest.Get("goal_final_" + goal))
                continue;

            local state = Quest.Get("goal_state_" + goal);
            local satisfied = Quest.Get("goal_reverse_" + goal) ? 0 : 1;
            if (state != 2 && state != satisfied)
                return false;
        }
        return true;
    }
}

function T2ReadQuestDigits(objectId)
{
    local directive = Property.Get(objectId, "TrapQVar");
    if (typeof directive != "string" || directive.len() < 4)
        return null;

    local colon = directive.find(":");
    if (colon == null || colon < 2 || colon > 10 || colon == directive.len() - 1)
        return null;

    local value = 0;
    local modulus = 1;
    for (local index = 1; index < colon; ++index)
    {
        local digit = directive[index] - '0';
        if (digit < 0 || digit > 9)
            return null;
        value = value * 10 + digit;
        modulus *= 10;
    }
    return { operator = directive[0], value = value, modulus = modulus, name = directive.slice(colon + 1) };
}

class T2QuestDeviceTrap extends SqRootScript
{
    function OnTurnOn() { HandleInput(true); }
    function OnTurnOff() { HandleInput(false); }

    function OnTimer()
    {
        if (message().name == "TurnOn" || message().name == "TurnOff")
            HandleInput(message().name == "TurnOn");
    }

    function HandleInput(turnOn)
    {
        if (Locked.IsLocked(self))
            return;
        local flags = Property.Possessed(self, "TrapFlags") ? Property.Get(self, "TrapFlags") : 0;
        if ((flags & (turnOn ? 0x04 : 0x08)) != 0)
            return;

        Activate((flags & 0x02) == 0 ? turnOn : !turnOn);
        if ((flags & 0x01) != 0)
            Property.SetSimple(self, "Locked", true);
    }
}

class T2LinkedPatrolTrap extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        foreach (link in Link.GetAll("ControlDevice", self))
            Property.SetSimple(LinkDest(link), "AI_Patrol", turnOn);
    }
}

class T2TrapCapacitor extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        if (IsDataSet("Charged"))
        {
            SetData("LastSignal", turnOn ? "TurnOn" : "TurnOff");
            return;
        }

        if (turnOn)
        {
            local timingLink = Link.GetOne("ScriptParams", self, self);
            local interval = timingLink ? LinkTools.LinkGetData(timingLink, "").tofloat() :
                (Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 30);
            SetData("Charged", 1);
            SetOneShotTimer("Decharge", interval);
        }
        Link.BroadcastOnAllLinks(self, turnOn ? "TurnOn" : "TurnOff", "ControlDevice");
    }

    function OnTimer()
    {
        if (message().name != "Decharge")
        {
            base.OnTimer();
            return;
        }
        ClearData("Charged");
        if (IsDataSet("LastSignal"))
        {
            local signal = GetData("LastSignal");
            ClearData("LastSignal");
            Link.BroadcastOnAllLinks(self, signal, "ControlDevice");
        }
    }
}

class T2TrapRequireAll extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        local source = message().from;
        local active = source ? Link.GetOne("ScriptParams", self, source) : 0;
        if (turnOn)
        {
            if (source && !active)
                Link.Create("ScriptParams", self, source);
            if (IsReady())
                Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        }
        else
        {
            if (IsReady())
                Link.BroadcastOnAllLinks(self, "TurnOff", "ControlDevice");
            if (active)
                Link.Destroy(active);
        }
    }

    function IsReady()
    {
        foreach (link in Link.GetAll("~ControlDevice", self))
            if (!Link.GetOne("ScriptParams", self, LinkDest(link)))
                return false;
        return true;
    }
}

// Thief II's release trap honors the original StdTrap flags, including NoOff.
class T2TrapRelease extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        if (turnOn)
        {
            foreach (link in Link.GetAll("Contains", self))
            {
                local item = LinkDest(link);
                Container.Remove(item, self);
                if (Link.AnyExist("Contains", self, item))
                    continue;
                if (!Link.AnyExist("Owns", self, item))
                    Link.Create("Owns", self, item);
                Object.Teleport(item, vector(), vector(), self);
                Property.SetSimple(item, "HasRefs", true);
            }
        }
        else
        {
            foreach (link in Link.GetAll("Owns", self))
            {
                local item = LinkDest(link);
                if (Property.Possessed(item, "HasRefs") && !Property.Get(item, "HasRefs"))
                    continue;
                Object.Teleport(self, vector(), vector(), item);
                if (Container.Add(item, self, 0, 0) >= 0)
                    Link.Destroy(link);
            }
        }
    }
}

class TrapFindSecret extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        if (turnOn && Property.Possessed(self, "DarkStat") && (Property.Get(self, "DarkStat") & 4) != 0)
            DarkGame.FoundObject(self);
    }
}

class TrapTexture extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        local onTexture = Property.Get(self, "TerrRepOn");
        local offTexture = Property.Get(self, "TerrRepOff");
        if (typeof onTexture != "string" || typeof offTexture != "string" ||
            onTexture == "" || offTexture == "")
            return;

        AnimTexture.ChangeTexture(self, null, turnOn ? offTexture : onTexture,
            null, turnOn ? onTexture : offTexture);
    }
}

// All operators authored on the original QuestVarTrap instances.
class T2SetQuestDigits extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        local setting = T2ReadQuestDigits(self);
        if (setting == null)
            return;
        if (setting.operator == '"')
        {
            local current = Quest.Get(setting.name);
            Quest.Set(setting.name, turnOn ? current * 10 + setting.value % 10 : current / 10);
        }
        else if (setting.operator == '=')
            Quest.Set(setting.name, turnOn ? setting.value : 0);
        else if (setting.operator == '+')
            Quest.Set(setting.name, Quest.Get(setting.name) + (turnOn ? setting.value : -setting.value));
        else if (setting.operator == '-')
            Quest.Set(setting.name, Quest.Get(setting.name) + (turnOn ? -setting.value : setting.value));
        else if (setting.operator == '!')
        {
            local current = Quest.Get(setting.name);
            Quest.Set(setting.name, turnOn ? current | setting.value : current & ~setting.value);
        }
    }
}

function T2GoalAppliesToDifficulty(goal)
{
    local difficulty = Quest.Get("difficulty");
    local maxDifficulty = "goal_max_diff_" + goal;
    return difficulty >= Quest.Get("goal_min_diff_" + goal) &&
        (!Quest.Exists(maxDifficulty) || difficulty <= Quest.Get(maxDifficulty));
}

class T2RevealQuestGoal extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        if (!turnOn)
            return;
        local setting = T2ReadQuestDigits(self);
        local prefix = "goal_visible_";
        if (setting == null || setting.operator != '=' || setting.value != 1 ||
            setting.name.tolower().find(prefix) != 0)
            return;

        local goal = setting.name.slice(prefix.len());
        if (T2GoalAppliesToDifficulty(goal) && Quest.Get("goal_state_" + goal) != 2)
            Quest.Set(setting.name, 1);
    }
}

// Use for authored one-way goal outcomes on active objectives.
class T2FinalizeQuestGoal extends T2QuestDeviceTrap
{
    outcome = 1;

    function Activate(turnOn)
    {
        if (!turnOn)
            return;

        local setting = T2ReadQuestDigits(self);
        local prefix = "goal_state_";
        if (setting == null || setting.operator != '=' || setting.value != outcome ||
            setting.name.tolower().find(prefix) != 0 || Quest.Get(setting.name) != 0)
            return;

        local goal = setting.name.slice(prefix.len());
        if (IsActive(goal))
            Quest.Set(setting.name, outcome);
    }

    function IsActive(goal) { return Quest.Get("goal_visible_" + goal) != 0; }
}

class T2CompleteQuestGoal extends T2FinalizeQuestGoal {}

class T2FailQuestGoal extends T2FinalizeQuestGoal
{
    outcome = 3;

    function IsActive(goal)
    {
        return base.IsActive(goal) && T2GoalAppliesToDifficulty(goal);
    }
}

class NumberButton extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            EnterDigit();
    }

    function OnPhysCollision()
    {
        local other = message().collObj;
        if (message().Submod == 4 && other && !Object.InheritsFrom(other, "Creature") &&
            !Object.InheritsFrom(other, "Avatar"))
            EnterDigit();
    }

    function EnterDigit()
    {
        // Framed uses separate digit traps linked from its buttons.
        if (!Property.Possessed(self, "TrapQVar") || Locked.IsLocked(self))
            return;
        local name = Property.Get(self, "TrapQVar");
        local texture = Property.Get(self, "OTxtRepr0");
        if (typeof name != "string" || !name.len() || typeof texture != "string")
            return;

        local digit = null;
        foreach (character in texture)
        {
            if (character == '/' || character == '\\')
                digit = null;
            else if (digit == null && character >= '0' && character <= '9')
                digit = character - '0';
        }
        if (digit != null)
            Quest.Set(name, (Quest.Get(name) % 10000000) * 10 + digit);
    }
}

class T2MatchQuestDigits extends SqRootScript
{
    function OnBeginScript()
    {
        local setting = T2ReadQuestDigits(self);
        if (setting != null)
            Quest.SubscribeMsg(self, setting.name);
    }

    function OnEndScript()
    {
        local setting = T2ReadQuestDigits(self);
        if (setting != null)
            Quest.UnsubscribeMsg(self, setting.name);
    }

    function OnSim()
    {
        if (message().starting)
            Update();
    }

    function OnQuestChange() { Update(); }

    function Update()
    {
        local setting = T2ReadQuestDigits(self);
        if (setting == null)
            return;

        local value = Quest.Get(setting.name);
        local matched = false;
        switch (setting.operator)
        {
            case '"': matched = value % setting.modulus == setting.value; break;
            case '=': matched = value == setting.value; break;
            case '<': matched = value < setting.value; break;
            case '>': matched = value > setting.value; break;
            case '&': matched = (value & setting.value) != 0; break;
            default: return;
        }
        if (matched == IsDataSet("Matched"))
            return;
        if (matched)
            SetData("Matched", true);
        else
            ClearData("Matched");
        Link.BroadcastOnAllLinks(self, matched ? "TurnOn" : "TurnOff", "ControlDevice");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] quest trigger " + self + " matched=" + matched);
    }
}

class TrapRevert extends T2QuestDeviceTrap
{
    function Activate(turnOn)
    {
        if (IsDataSet("RevertTimer"))
        {
            KillTimer(GetData("RevertTimer"));
            ClearData("RevertTimer");
        }
        local timing = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 0;
        if (timing > 0)
            SetData("RevertTimer", SetOneShotTimer("Revert", timing / 1000.0, turnOn ? 0 : 1));
        Link.BroadcastOnAllLinks(self, turnOn ? "TurnOn" : "TurnOff", "ControlDevice");
    }

    function OnTimer()
    {
        if (message().name == "Revert")
        {
            ClearData("RevertTimer");
            Link.BroadcastOnAllLinks(self, message().data == 1 ? "TurnOn" : "TurnOff", "ControlDevice");
        }
        else
            base.OnTimer();
    }
}

class Odometer extends SqRootScript
{
    function OnBeginScript()
    {
        local name = Property.Get(self, "TrapQVar");
        if (typeof name == "string" && name.len())
            Quest.SubscribeMsg(self, name);
    }

    function OnEndScript()
    {
        local name = Property.Get(self, "TrapQVar");
        if (typeof name == "string" && name.len())
            Quest.UnsubscribeMsg(self, name);
    }

    function OnSim()
    {
        if (message().starting && !WheelsMoving())
        {
            ClearData("Moving");
            Advance(false);
        }
    }

    function OnQuestChange()
    {
        if (!IsDataSet("Moving"))
            Advance(false);
    }

    function OnTweqComplete()
    {
        if (message().Type == eTweqType.kTweqTypeJoints &&
            message().Op == eTweqOperation.kTweqOpHaltTweq && IsDataSet("Moving") && !WheelsMoving())
        {
            ClearData("Moving");
            Advance(true);
        }
    }

    function WheelsMoving()
    {
        return Property.Possessed(self, "StTweqJoints") &&
            (Property.Get(self, "StTweqJoints", "AnimS") & 1) != 0;
    }

    function Advance(playClick)
    {
        if (!Property.Possessed(self, "JointPos") || !Property.Possessed(self, "CfgTweqJoints"))
            return;
        local name = Property.Get(self, "TrapQVar");
        if (typeof name != "string" || !name.len())
            return;

        // Each wheel has ten stops 36 degrees apart. Animate the first wheel
        // that differs, and hold the remaining wheels at their current angles.
        local display = Quest.Get(name) % 10000;
        local digits = display;
        local primary = 0;
        local reverse = false;
        for (local joint = 1; joint <= 4; ++joint)
        {
            local position = Property.Get(self, "JointPos", "Joint " + joint);
            local target = (digits % 10) * 36;
            digits /= 10;
            local difference = (position.tointeger() + 360 - target) % 360;
            if (difference > 180)
                difference = 360 - difference;

            local field = "    rate-low-high" + (joint > 1 ? joint.tostring() : "");
            local limits = Property.Get(self, "CfgTweqJoints", field);
            if (!primary && difference > 8)
            {
                primary = joint;
                reverse = position > target;
                Property.Set(self, "CfgTweqJoints", "Primary Joint", joint);
                Property.Set(self, "CfgTweqJoints", field,
                    vector(limits.x, reverse ? target : position, reverse ? position : target));
            }
            else
                Property.Set(self, "CfgTweqJoints", field, vector(limits.x, position, position));
        }

        if (playClick)
        {
            local accepted = !primary && IsAcceptedCode(name, display);
            local schema = Object.Named(accepted ? "digisuc" : "digiclk");
            if (schema)
                Sound.PlaySchemaAtObject(self, schema, self);
        }
        if (primary)
        {
            SetData("Moving", true);
            ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeJoints,
                reverse ? eTweqDo.kTweqDoReverse : eTweqDo.kTweqDoForward);
        }
        else if (playClick && Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] Odometer " + self + " finished " + display);
    }

    function IsAcceptedCode(name, display)
    {
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            if (LinkTools.LinkGetData(link, "") != "CodeRelay")
                continue;
            foreach (route in Link.GetAll("ScriptParams", LinkDest(link)))
            {
                if (LinkTools.LinkGetData(route, "") != "CodeRelay")
                    continue;
                local setting = T2ReadQuestDigits(LinkDest(route));
                if (setting != null && setting.name == name && setting.modulus == 10000 &&
                    setting.value == display)
                    return true;
            }
        }
        return false;
    }
}
