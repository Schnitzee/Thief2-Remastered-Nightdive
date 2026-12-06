// Ports of Thief II gen.osm scripts. The original objects and links still
// determine which targets respond, and the engine handles AI perception.
class CameraAlert extends SqRootScript
{
    deactivateOnSlain = true;

    function OnAlertness()
    {
        if (Object.HasMetaProperty(self, "M-AI-Stasis"))
            return;

        local level = message().level;
        if (level == eAIScriptAlertLevel.kHighAlert)
        {
            if (!IsDataSet("AlarmActive"))
            {
                SetData("AlarmActive", true);
                BroadcastAlert(true);
            }
            UpdateAwareness();
        }
        else if (message().oldLevel == eAIScriptAlertLevel.kHighAlert || IsDataSet("AlarmActive"))
            ReleaseAlarm();

        SetModel(level + 1);
    }

    function OnTurnOn()
    {
        if (!Object.HasMetaProperty(self, "M-AI-Stasis"))
            return;

        if (Property.Get(self, "AI_Mode") == eAIMode.kAIM_Asleep)
            Property.SetSimple(self, "AI_Mode", eAIMode.kAIM_Normal);
        SetModel(1);
        Object.RemoveMetaProperty(self, "M-AI-Stasis");
    }

    function OnTurnOff()
    {
        if (Object.HasMetaProperty(self, "M-AI-Stasis"))
            return;

        Object.AddMetaProperty(self, "M-AI-Stasis");
        StopAwarenessTimer();
        ClearData("AlarmActive");
        SetModel(5);
        Property.Set(self, "AI_Alertness", "Level", eAIScriptAlertLevel.kNoAlert);
        local awareness = [];
        foreach (link in Link.GetAll("AIAwareness", self))
            awareness.append(link);
        foreach (link in awareness)
            Link.Destroy(link);
        Property.SetSimple(self, "AI_Mode", eAIMode.kAIM_Asleep);
        BroadcastAlert(false);
    }

    function OnSlain()
    {
        if (deactivateOnSlain)
        {
            SetModel(0);
            ReleaseAlarm();
        }
        else
        {
            StopAwarenessTimer();
            ClearData("AlarmActive");
        }
    }

    function OnTimer()
    {
        if (message().name == "UpdateAwareness")
        {
            ClearData("AwarenessTimer");
            UpdateAwareness();
        }
    }

    function UpdateAwareness()
    {
        if (Object.HasMetaProperty(self, "M-AI-Stasis"))
            return;

        local level = AI.GetAlertLevel(self);
        if (level != eAIScriptAlertLevel.kHighAlert)
        {
            // The remaster can clear alertness without an Alertness message.
            if (IsDataSet("AlarmActive"))
            {
                ReleaseAlarm();
                SetModel(level + 1);
            }
            return;
        }

        local seconds = Property.Possessed(self, "ScriptTiming")
            ? (Property.Get(self, "ScriptTiming") + 500) / 1000
            : 20;
        local now = message().time / 1000;
        local stale = [];
        foreach (link in Link.GetAll("AIAwareness", self))
        {
            if (!Object.InheritsFrom(LinkDest(link), "Avatar"))
                continue;
            local contact = LinkTools.LinkGetData(link, "Time Last Contact");
            if (contact != null && now - contact / 1000 > seconds)
                stale.append(link);
        }
        foreach (link in stale)
            Link.Destroy(link);

        // The stock script swaps the interval and the camera ID. Use the
        // intended two-second check with the original contact timeout.
        if (!IsDataSet("AwarenessTimer"))
            SetData("AwarenessTimer", SetOneShotTimer("UpdateAwareness", 2.0));
    }

    function ReleaseAlarm()
    {
        StopAwarenessTimer();
        ClearData("AlarmActive");
        BroadcastAlert(false);
    }

    function StopAwarenessTimer()
    {
        if (IsDataSet("AwarenessTimer"))
        {
            KillTimer(GetData("AwarenessTimer"));
            ClearData("AwarenessTimer");
        }
    }

    function SetModel(index)
    {
        if (!Property.Possessed(self, "CfgTweqModels"))
            return;

        local model = Property.Get(self, "CfgTweqModels", "Model " + index);
        if (model != null && model != "")
            Property.SetSimple(self, "ModelName", model);
    }

    function BroadcastAlert(alerted)
    {
        local event = alerted ? "TurnOn" : "TurnOff";
        Link.BroadcastOnAllLinks(self, event, "ControlDevice");
        Link.BroadcastOnAllLinks(self, "CUSIC", "ControlDevice");
        if (Engine.ConfigIsDefined("t2compat_trace") && Link.AnyExist("ControlDevice", self))
            print("[T2Compat gen] CameraAlert " + self + " " + event);
    }
}

class T2TrapRelay extends SqRootScript
{
    function OnTurnOn() { Relay(true); }
    function OnTurnOff() { Relay(false); }

    function OnTimer()
    {
        if (message().name == "TurnOn" || message().name == "TurnOff")
            Relay(message().name == "TurnOn");
    }

    function Relay(turnOn)
    {
        if (Locked.IsLocked(self))
            return;
        local flags = Property.Possessed(self, "TrapFlags") ? Property.Get(self, "TrapFlags") : 0;
        // NoOn and NoOff apply to the input before the Invert flag.
        if ((flags & (turnOn ? 0x04 : 0x08)) != 0)
            return;
        if ((flags & 0x02) != 0)
            turnOn = !turnOn;

        local chance = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 100;
        if (chance >= 100 || Data.RandInt(0, 99) < chance)
            Link.BroadcastOnAllLinks(self, turnOn ? "TurnOn" : "TurnOff", "ControlDevice");
        if ((flags & 0x01) != 0)
            Property.SetSimple(self, "Locked", true);
    }
}

class CameraAlert2 extends CameraAlert
{
    // The bank's lobby cameras have a separate destruction response.
    deactivateOnSlain = false;
}

class TurretAlert extends SqRootScript
{
    function OnBeginScript()
    {
        if (!IsDataSet("Initialized"))
        {
            SetData("Initialized", true);
            Sleep();
        }
    }

    function OnTurnOn()
    {
        local source = message().from;
        if (source != 0 && !Link.AnyExist("ScriptParams", self, source))
            Link.Create("ScriptParams", self, source);

        SetAlertCap(eAIScriptAlertLevel.kHighAlert);
        if (Property.Get(self, "AI_Mode") == eAIMode.kAIM_Asleep)
            Property.SetSimple(self, "AI_Mode", eAIMode.kAIM_Normal);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat gen] TurretAlert " + self + " enabled by " + source +
                " cap=" + Property.Get(self, "AI_AlertCap", "Max level") +
                " mode=" + Property.Get(self, "AI_Mode"));
    }

    function OnTurnOff()
    {
        local source = message().from;
        if (source != 0)
        {
            local requirements = [];
            foreach (link in Link.GetAll("ScriptParams", self, source))
                requirements.append(link);
            foreach (link in requirements)
                Link.Destroy(link);
        }
        if (Link.AnyExist("ScriptParams", self))
            return;

        SetAlertCap(eAIScriptAlertLevel.kNoAlert);
        if (IsDataSet("SleepTimer"))
            KillTimer(GetData("SleepTimer"));
        SetData("SleepTimer", SetOneShotTimer("Sleep", 2.0));
    }

    function OnTimer()
    {
        if (message().name != "Sleep")
            return;

        ClearData("SleepTimer");
        if (Property.Get(self, "AI_AlertCap", "Max level") == eAIScriptAlertLevel.kNoAlert)
        {
            Sleep();
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat gen] TurretAlert " + self + " sleeping mode=" + Property.Get(self, "AI_Mode"));
        }
    }

    function SetAlertCap(level)
    {
        Property.Set(self, "AI_AlertCap", "Min level", level);
        Property.Set(self, "AI_AlertCap", "Max level", level);
    }

    function Sleep()
    {
        if (Property.Get(self, "AI_Mode") != eAIMode.kAIM_Dead)
            Property.SetSimple(self, "AI_Mode", eAIMode.kAIM_Asleep);
    }
}

class Phantom extends SqRootScript
{
    function OnPhantomBegin()
    {
        local route = Link.GetOne("Route", self);
        if (route)
            Object.Teleport(self, vector(), vector(), LinkDest(route));
        else if (Property.Possessed(self, "AI_IdleOrgn"))
        {
            local origin = Property.Get(self, "AI_IdleOrgn", "Original Location");
            local facing = Property.Get(self, "AI_IdleOrgn", "Original Facing");
            Object.Teleport(self, origin, vector(0, 0, facing));
        }

        Property.SetSimple(self, "HasRefs", true);
        Property.SetSimple(self, "RenderAlpha", 0.0);
        StartFade("In");
        Trace("appearing");
    }

    function OnPhantomEnd()
    {
        Sound.HaltSchema(self);
        StartFade("Out");
    }

    function OnTimer()
    {
        local direction = message().name;
        if (direction != "In" && direction != "Out")
            return;

        ClearData("FadeTimer");
        local alpha = Property.Get(self, "RenderAlpha");
        if (direction == "In")
        {
            local next = alpha + 0.05;
            if (next >= 0.4999)
            {
                Property.SetSimple(self, "RenderAlpha", 0.5);
                Trace("visible at alpha 0.5");
                return;
            }
            Property.SetSimple(self, "RenderAlpha", next);
        }
        else
        {
            local next = alpha - 0.05;
            if (next <= 0.0001)
            {
                Property.SetSimple(self, "RenderAlpha", 0.0);
                Property.SetSimple(self, "HasRefs", false);
                Trace("hidden");
                return;
            }
            Property.SetSimple(self, "RenderAlpha", next);
        }
        StartFade(direction);
    }

    function StartFade(direction)
    {
        if (IsDataSet("FadeTimer"))
            KillTimer(GetData("FadeTimer"));
        SetData("FadeTimer", SetOneShotTimer(direction, 0.1));
    }

    function Trace(state)
    {
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat gen] Phantom " + self + " " + state);
    }
}

class TrigOBBPlayer extends SqRootScript
{
    // The physics service uses one subscription bit for both enter and exit.
    function OnBeginScript() { Physics.SubscribeMsg(self, 4); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, 4); }

    function OnPhysEnter()
    {
        local actor = message().transObj;
        if (!Object.InheritsFrom(actor, "Avatar") || Link.AnyExist("Population", self, actor))
            return;

        local occupied = Link.AnyExist("Population", self);
        Link.Create("Population", self, actor);
        if (!occupied)
            Activate(true, actor);
    }

    function OnPhysExit()
    {
        local actor = message().transObj;
        local occupant = Link.GetOne("Population", self, actor);
        if (!occupant)
            return;

        Link.Destroy(occupant);
        if (!Link.AnyExist("Population", self))
            Activate(false, actor);
    }

    function Activate(entering, actor)
    {
        local event = entering ? "TurnOn" : "TurnOff";
        Sound.PlayEnvSchema(self, entering ? "Event Activate" : "Event Deactivate", self, actor);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat gen] TrigOBBPlayer " + self + " " + event + " actor=" + actor);

        foreach (link in Link.GetAll("ControlDevice", self))
        {
            local target = LinkDest(link);
            // The Thief I teleporter ignores the linked lock count. Gate its
            // activation here, then let it resolve and move its original target.
            if (entering && Object.InheritsFrom(target, "TeleportTrap") && Locked.IsLocked(target))
            {
                if (Engine.ConfigIsDefined("t2compat_trace"))
                    print("[T2Compat gen] TrigOBBPlayer " + self + " blocked locked teleporter " + target);
                continue;
            }
            PostMessage(target, event);
        }
    }
}
