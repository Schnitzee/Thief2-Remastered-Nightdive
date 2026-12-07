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
