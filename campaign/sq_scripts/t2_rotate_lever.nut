// Rotate-tweq levers send their control signal when the authored motion ends.
class T2RotateLever extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (!message().Abort && !Locked.IsLocked(self))
            Move(!TargetIsOn());
    }

    function OnTurnOn() { Move(true); }
    function OnTurnOff() { Move(false); }

    function OnSynchUp()
    {
        local source = message().from;
        local stateProperty = Property.Possessed(source, "StTweqJoints") ? "StTweqJoints" : "StTweqRot";
        if (Property.Possessed(source, stateProperty))
            Move((Property.Get(source, stateProperty, "AnimS") & 2) == 0);
    }

    function TargetIsOn()
    {
        if (IsDataSet("TargetOn"))
            return GetData("TargetOn");
        return (Property.Get(self, "StTweqRot", "AnimS") & 2) != 0;
    }

    function Move(turnOn)
    {
        if (Locked.IsLocked(self) || !Property.Possessed(self, "StTweqRot") || turnOn == TargetIsOn())
            return;

        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeRotate,
            turnOn ? eTweqDo.kTweqDoForward : eTweqDo.kTweqDoReverse);
        if ((Property.Get(self, "StTweqRot", "AnimS") & 1) == 0)
            return;
        SetData("TargetOn", turnOn);
        SetData("PendingRotateOutput", true);
        Sound.PlayEnvSchema(self, turnOn ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self, 0);
        foreach (link in Link.GetAll("~FrobProxy", self))
        {
            local proxy = LinkDest(link);
            // The native joint lever cannot read a rotate-only sender's direction.
            // Keep its motion and ControlDevice recipients on the original lever.
            if (Property.Possessed(proxy, "StTweqJoints"))
                SendMessage(proxy, turnOn ? "GoForward" : "GoBackward");
            else
                SendMessage(proxy, "SynchUp");
        }
    }

    function OnTweqComplete()
    {
        if (message().Type != eTweqType.kTweqTypeRotate ||
            message().Op != eTweqOperation.kTweqOpHaltTweq || !IsDataSet("PendingRotateOutput"))
            return;
        ClearData("PendingRotateOutput");
        local turnOn = TargetIsOn();
        Link.BroadcastOnAllLinks(self, turnOn ? "TurnOn" : "TurnOff", "ControlDevice");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] rotate lever " + self + " on=" + turnOn);
    }
}
