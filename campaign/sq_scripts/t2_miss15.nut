// Kidnap uses one shared selection to keep its authored patrol graph intact.
class RandPatrolPt extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting)
            return;

        local condition = Property.Get(self, "TrapQVar");
        if (typeof condition != "string" || condition.len() < 4 ||
            condition[0] != '=' || condition[2] != ':' ||
            condition[1] < '1' || condition[1] > '3')
            return;

        local variable = condition.slice(3);
        local route = Quest.Get(variable);
        if (!route)
        {
            local override = int_ref();
            if (Engine.ConfigGetInt("CavadorRoute", override) &&
                override.tointeger() >= 1 && override.tointeger() <= 3)
                route = override.tointeger();
            else
                route = Data.RandInt(1, 3);
            Quest.Set(variable, route);
        }
        if (condition.slice(1, 2).tointeger() != route)
            Object.Destroy(self);
    }
}

// Supply the quest-selected resource to the native reader before any frob.
class T2QuestBookVariant extends SqRootScript
{
    function OnBeginScript()
    {
        if (!Property.Possessed(self, "Book") || !Property.Possessed(self, "TrapQVar"))
            return;

        local quest = Property.Get(self, "TrapQVar");
        if (typeof quest != "string" || quest.len() == 0)
            return;
        if (!IsDataSet("BookBase"))
            SetData("BookBase", Property.Get(self, "Book"));
        Quest.SubscribeMsg(self, quest);
        UpdateBook();
    }

    function OnEndScript()
    {
        if (IsDataSet("BookBase"))
            Quest.UnsubscribeMsg(self, Property.Get(self, "TrapQVar"));
    }

    function OnQuestChange() { UpdateBook(); }

    function UpdateBook()
    {
        local variant = Quest.Get(Property.Get(self, "TrapQVar"));
        local prefix = variant >= 0 && variant < 10 ? "0" : "";
        Property.SetSimple(self, "Book", GetData("BookBase") + prefix + variant);
    }
}

class BlueLightSensor extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("PollTimer"))
            SetData("PollTimer", SetOneShotTimer("PollCavador", 5.0));
    }

    function OnTimer()
    {
        if (message().name == "PollCavador")
        {
            PollCavador();
            SetData("PollTimer", SetOneShotTimer("PollCavador", 5.0));
        }
        else if (message().name == "CavadorDeparted")
        {
            ClearData("CloseTimer");
            if (!Locked.IsLocked(self))
                Link.BroadcastOnAllLinks(self, "TurnOff", "ControlDevice");
        }
    }

    function PollCavador()
    {
        local link = Link.GetOne("ScriptParams", self);
        if (!link)
            return;

        local target = LinkDest(link);
        local radius = LinkTools.LinkGetData(link, "");
        if (!Object.Exists(target) || typeof radius != "string" || radius.len() == 0)
            return;

        local inRange = (Object.Position(target) - Object.Position(self)).Length() <= radius.tofloat();
        if (inRange == IsDataSet("InRange"))
            return;

        if (inRange)
        {
            SetData("InRange", true);
            if (IsDataSet("CloseTimer"))
            {
                KillTimer(GetData("CloseTimer"));
                ClearData("CloseTimer");
            }
            Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        }
        else
        {
            ClearData("InRange");
            local delay = Property.Possessed(self, "ScriptTiming")
                ? Property.Get(self, "ScriptTiming") / 1000.0
                : 240.0;
            SetData("CloseTimer", SetOneShotTimer("CavadorDeparted", delay));
        }
    }
}

class MrCavador extends SqRootScript
{
    function OnSlain()
    {
        Quest.Set("goal_state_1", 3);
    }

    function OnAIModeChange()
    {
        local modeChange = message();
        if (modeChange.mode != eAIMode.kAIM_Dead || modeChange.previous_mode == eAIMode.kAIM_Dead)
            return;

        local watches = [];
        foreach (link in Link.GetAll("~AIWatchObj", self))
            watches.append(link);
        foreach (link in watches)
            Link.Destroy(link);
    }
}
class VisitDecal extends SqRootScript
{
    function OnTurnOn()
    {
        foreach (link in Link.GetAll("ScriptParams", self, self))
        {
            local location = LinkTools.LinkGetData(link, "");
            if (typeof location != "string")
                continue;
            local divider = location.find(":");
            if (divider == null || divider == 0 || divider == location.len() - 1)
                continue;

            local valid = true;
            foreach (index, character in location)
            {
                if (index != divider && (character < '0' || character > '9'))
                    valid = false;
            }
            if (valid)
                DarkGame.SetAutomapLocationVisited(location.slice(0, divider).tointeger(),
                    location.slice(divider + 1).tointeger());
        }
    }
}
