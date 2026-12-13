// The original clocks store the time as minutes since twelve o'clock.
class Clock extends SqRootScript
{
    hourJoint = "Joint 4";
    minuteJoint = "Joint 5";

    function OnSim()
    {
        if (message().starting)
        {
            UpdateHands(Property.Get(self, "ScriptTiming"));
            StartClock();
        }
    }

    function OnFrobWorldEnd()
    {
        SetTime((Property.Get(self, "ScriptTiming") / 60 + 1) * 60);
    }

    function OnTimer()
    {
        if (message().name != "ClockMinute")
            return;
        ClearData("ClockTimer");
        if (Runs())
        {
            SetTime(Property.Get(self, "ScriptTiming") + 1);
            StartClock();
        }
    }

    function Runs() { return true; }

    function StartClock()
    {
        if (Runs() && !IsDataSet("ClockTimer"))
            SetData("ClockTimer", SetOneShotTimer("ClockMinute", 60.0));
    }

    function SetTime(setting)
    {
        local minutes = setting % 720;
        Property.SetSimple(self, "ScriptTiming", minutes);
        UpdateHands(minutes);
        if (IsDataSet("ClockTimer"))
        {
            KillTimer(GetData("ClockTimer"));
            ClearData("ClockTimer");
        }
        StartClock();
    }

    function UpdateHands(minutes)
    {
        if (!Property.Possessed(self, "JointPos"))
            Property.Add(self, "JointPos");
        Property.Set(self, "JointPos", hourJoint, minutes / 2.0);
        Property.Set(self, "JointPos", minuteJoint, (minutes % 60) * 6.0);
    }
}

class BigClockFace extends Clock
{
    hourJoint = "Joint 1";
    minuteJoint = "Joint 2";
}

class CrazyClock extends Clock
{
    function Runs() { return !Locked.IsLocked(self); }

    function OnNowUnlocked() { StartClock(); }

    function OnFrobWorldEnd()
    {
        if (Runs())
            base.OnFrobWorldEnd();
        else
        {
            local minutes = Property.Get(self, "ScriptTiming");
            local hour = (minutes / 60 + 3) % 12;
            local fiveMinutes = ((minutes + 2) / 5 + 5) % 12;
            SetTime(hour * 60 + fiveMinutes * 5);
        }
    }

    function SetTime(setting)
    {
        local wasTwelve = Property.Get(self, "ScriptTiming") == 0;
        base.SetTime(setting);
        local atTwelve = Property.Get(self, "ScriptTiming") == 0;
        if (atTwelve != wasTwelve)
            Link.BroadcastOnAllLinks(self, atTwelve ? "TurnOn" : "TurnOff", "ControlDevice");
    }
}
