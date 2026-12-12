// The matching Thief II metaproperty suppresses AI alert broadcasts on death.
class NoPingBack extends SqRootScript
{
    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead)
            Object.AddMetaProperty(self, "NoPingBack");
    }
}

class CleanUpAttack extends SqRootScript
{
    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead)
            SendMessage(self, "AbortAttack");
    }
}

class SlayHaltSpeech extends SqRootScript
{
    function OnSlain()
    {
        Sound.HaltSpeech(self);
    }
}

class WorkerRobot extends SqRootScript
{
    function OnAlertness()
    {
        local level = message().level;
        if (level == eAIScriptAlertLevel.kHighAlert)
        {
            StopSearch();
            Object.AddMetaProperty(self, "M-WorkBot-CameraOut");
        }
        else if (level == eAIScriptAlertLevel.kNoAlert)
            Object.RemoveMetaProperty(self, "M-WorkBot-CameraOut");
    }

    function OnDoSearch()
    {
        if (IsDataSet("SearchTimer"))
            KillTimer(GetData("SearchTimer"));
        Object.AddMetaProperty(self, "M-WorkBot-Searching");
        SetData("SearchTimer", SetOneShotTimer("DoneSearching", 17.0));
        AI.Signal(self, "TurnAround");
    }

    function OnDoneATurnAround()
    {
        if (Object.HasMetaProperty(self, "M-WorkBot-Searching"))
            AI.Signal(self, "TurnAround");
    }

    // The question mark in the original message maps to an underscore.
    function OnDoISearch_()
    {
        Reply(Object.HasMetaProperty(self, "M-WorkBot-Searching") ||
            Object.HasMetaProperty(self, "M-WorkBot-CameraOut") ? 0 : 1);
    }

    function OnTimer()
    {
        if (message().name == "DoneSearching")
        {
            ClearData("SearchTimer");
            StopSearch();
        }
    }

    function StopSearch()
    {
        if (IsDataSet("SearchTimer"))
        {
            KillTimer(GetData("SearchTimer"));
            ClearData("SearchTimer");
        }
        Object.RemoveMetaProperty(self, "M-WorkBot-Searching");
    }
}

class RobotSlayScript extends SqRootScript
{
    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead && Property.Get(self, "HitPoints") > 0)
            Damage.Slay(self, 0);
    }
}

class NoticesPlayerBumps extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnPhysCollision()
    {
        local player = Object.Named("Player");
        local moderate = eAIScriptAlertLevel.kModerateAlert;
        if (!player || message().collObj != player || AI.GetAlertLevel(self) > moderate)
            return;

        if (IsDataSet("BumpTimer"))
            KillTimer(GetData("BumpTimer"));
        else
        {
            local minimum = Property.Get(self, "AI_AlertCap", "Min level");
            SetData("BeforeBump", minimum == null ? eAIScriptAlertLevel.kNoAlert : minimum);
        }
        AI.SetMinimumAlert(self, moderate);
        SetData("BumpTimer", SetOneShotTimer("RestoreBumpAlert", 1.0));
    }

    function OnTimer()
    {
        if (message().name != "RestoreBumpAlert" || !IsDataSet("BumpTimer"))
            return;

        // Preserve an alert floor set by another script while the timer ran.
        if (Property.Get(self, "AI_AlertCap", "Min level") == eAIScriptAlertLevel.kModerateAlert)
            AI.SetMinimumAlert(self, GetData("BeforeBump"));
        ClearData("BeforeBump");
        ClearData("BumpTimer");
    }
}

class ReactsNoisemakers extends SqRootScript
{
    function OnSignalAI()
    {
        local signal = message().signal;
        local prefix = "noisemaker";
        if (typeof signal != "string" || signal.len() <= prefix.len() || signal.slice(0, prefix.len()) != prefix)
            return;

        local suffix = signal.slice(prefix.len());
        foreach (digit in suffix)
            if (digit < '0' || digit > '9')
                return;
        local target = suffix.tointeger();
        if (!target || !Object.Exists(target) || (IsDataSet("NoiseTrack") && GetData("NoiseTrack") == target))
            return;

        SetData("NoiseTrack", target);
        AI.MakeGotoObjLoc(self, target, eAIScriptSpeed.kNormalSpeed, eAIActionPriority.kNormalPriorityAction, null);
    }
}

class RoboSteam extends SqRootScript
{
    function OnAlertness()
    {
        if (message().level < 0 || !Property.Possessed(self, "CfgTweqBlink"))
            return;

        local period = 2000 / (message().level + 1);
        Property.Set(self, "CfgTweqBlink", "Rate", period);
        Property.Set(self, "StTweqBlink", "Cur Time", period - 1);
    }

    function OnTweqComplete()
    {
        local tweq = message();
        if (tweq.Type != eTweqType.kTweqTypeFlicker || tweq.Op != eTweqOperation.kTweqOpFrameEvent)
            return;

        local steam = FindSteam();
        if (!steam)
            return;

        local period = Property.Get(self, "CfgTweqBlink", "Rate");
        local duration = Property.Possessed(steam, "ScriptTiming") ? Property.Get(steam, "ScriptTiming") : 250;
        if (duration * 2 > period)
            duration = period / 2;

        PGroup.SetActive(steam, true);
        if (IsDataSet("SteamTimer"))
            KillTimer(GetData("SteamTimer"));
        SetData("SteamTimer", SetOneShotTimer("SteamOff", duration / 1000.0));
    }

    function OnTimer()
    {
        if (message().name != "SteamOff")
            return;

        ClearData("SteamTimer");
        local steam = FindSteam();
        if (steam)
            PGroup.SetActive(steam, false);
    }

    function FindSteam()
    {
        foreach (link in Link.GetAll("~ParticleAttachement", self))
        {
            local particle = LinkDest(link);
            if (Object.InheritsFrom(particle, "RoboSteam"))
                return particle;
        }
        return 0;
    }
}
