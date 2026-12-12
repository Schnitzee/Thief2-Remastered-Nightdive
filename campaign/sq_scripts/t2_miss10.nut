// The village map is the original target of the optional inventory objective.
class T2TrailVillageMap extends SqRootScript
{
    function OnContained()
    {
        local event = message();
        if (event.event == eContainsEvent.kContainAdd && event.container == Object.Named("Player"))
            CreditMap();
    }

    function OnSim()
    {
        if (!message().starting)
            return;
        local player = Object.Named("Player");
        if (player && Link.AnyExist("Contains", player, self))
            CreditMap();
    }

    function CreditMap()
    {
        if (Quest.Get("goal_type_1") == 1 && Quest.Get("goal_target_1") == self &&
            Quest.Get("goal_visible_1") == 1 && Quest.Get("goal_state_1") == 0)
        {
            Quest.Set("goal_state_1", 1);
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss10] village map picked up");
        }
    }
}

// Leave key matching and the lock transition to the inherited native StdKey.
class T2RubyEyeConsumption extends SqRootScript
{
    function OnFrobToolBegin()
    {
        ClearData("PendingEye");
        local frob = message();
        local socket = frob.DstObjId;
        if (!frob.Abort && frob.SrcObjId == self && socket &&
            (Object.InheritsFrom(socket, "LEyeNoRuby") || Object.InheritsFrom(socket, "REyeNoRuby")) &&
            Locked.IsLocked(socket) && Link.AnyExist("Contains", frob.Frobber, self))
            SetData("PendingEye", socket);
    }

    function OnFrobToolEnd()
    {
        if (!IsDataSet("PendingEye"))
            return;
        local socket = GetData("PendingEye");
        ClearData("PendingEye");
        local frob = message();
        if (!frob.Abort && frob.SrcObjId == self && frob.DstObjId == socket)
            PostMessage(self, "T2CheckRubyInsertion", socket, frob.Frobber);
    }

    function OnT2CheckRubyInsertion()
    {
        local socket = message().data;
        local frobber = message().data2;
        if (Object.Exists(socket) && !Locked.IsLocked(socket) && Link.AnyExist("Contains", frobber, self))
        {
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss10] Consuming ruby " + self + " after socket " + socket + " unlocked");
            Damage.Slay(self, frobber);
        }
    }
}

class FixLootGoal extends SqRootScript
{
    function OnDifficulty()
    {
        if (IsDataSet("Adjusted") || !Property.Possessed(self, "TrapQVar"))
            return;

        local index = Property.Get(self, "TrapQVar");
        if (index != "3" && index != "4" && index != "5")
            return;

        local goal = "goal_loot_" + index;
        local carried = Quest.Get("total_loot");
        if (carried > 0)
        {
            Quest.Set(goal, Quest.Get(goal) + carried);
            SetData("Adjusted", true);
        }
    }
}

// Trail of Blood's doll summons the original ghost when its carrier is cornered.
class DewDropDoll extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("Used") && !IsDataSet("WatchTimer"))
            ScheduleCheck();
    }

    function ScheduleCheck()
    {
        SetData("WatchTimer", SetOneShotTimer("DewdropThreat", 3.0));
    }

    function OnTimer()
    {
        if (message().name != "DewdropThreat")
            return;
        ClearData("WatchTimer");
        if (!IsDataSet("Used") && !SummonIfCornered())
            ScheduleCheck();
    }

    function SummonIfCornered()
    {
        local containment = Link.GetOne("~Contains", self);
        if (!containment)
            return false;
        local carrier = LinkDest(containment);
        local position = Object.Position(carrier);
        local nearby = false;
        local mechanists = 0;
        foreach (link in Link.GetAll("~AIAttack", carrier))
        {
            local attacker = LinkDest(link);
            if (!Object.InheritsFrom(attacker, "Mechanist"))
                continue;
            ++mechanists;
            if ((Object.Position(attacker) - position).Length() <= 10.0)
                nearby = true;
        }
        if (mechanists < 3 || !nearby)
            return false;

        foreach (link in Link.GetAll("ScriptParams", self))
        {
            if (LinkTools.LinkGetData(link, "") != "myghost")
                continue;
            local ghost = LinkDest(link);
            if (Object.Teleport(ghost, position + vector(0, 0, 4), vector()) < 0)
                return false;
            SetData("Used", true);
            DrkPowerups.TriggerWorldFlash(ghost);
            SendMessage(ghost, "PowerOn");
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss10] Dewdrop flash at " + ghost + " with " + mechanists + " Mechanists attacking");
            return true;
        }
        return false;
    }
}

class DewDropGhost extends SqRootScript
{
    function OnPowerOn()
    {
        if (IsDataSet("Powered"))
            return;
        SetData("Powered", true);
        // The ghost is repositioned immediately before PowerOn. Use its
        // new coordinates without waiting for its sound emitter to update.
        local schema = Object.Named("pg31001C");
        local started = schema && Sound.PlaySchemaAtLocation(self, schema, Object.Position(self));
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss10] Dewdrop schema started=" + started);
        SetOneShotTimer("DewdropFade", 1.0, 1);
    }

    function OnTimer()
    {
        if (message().name != "DewdropFade")
            return;
        local seconds = message().data;
        if (seconds >= 24)
        {
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss10] Dewdrop ghost expired");
            Object.Destroy(self);
            return;
        }
        Property.SetSimple(self, "RenderAlpha", Property.Get(self, "RenderAlpha") * 0.9);
        Property.SetSimple(self, "SelfLit", (Property.Get(self, "SelfLit") * 0.9).tointeger());
        SetOneShotTimer("DewdropFade", 1.0, seconds + 1);
    }
}
