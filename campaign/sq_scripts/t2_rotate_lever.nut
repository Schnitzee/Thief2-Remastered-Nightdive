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
        if (turnOn == TargetIsOn())
            return;
        SetData("TargetOn", turnOn);
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeRotate,
            turnOn ? eTweqDo.kTweqDoForward : eTweqDo.kTweqDoReverse);
        Sound.PlayEnvSchema(self, turnOn ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self, 0);
        Link.BroadcastOnAllLinks(self, "SynchUp", "~FrobProxy");
    }

    function OnTweqComplete()
    {
        if (message().Type != eTweqType.kTweqTypeRotate || !IsDataSet("TargetOn"))
            return;
        local turnOn = TargetIsOn();
        Link.BroadcastOnAllLinks(self, turnOn ? "TurnOn" : "TurnOff", "ControlDevice");
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] rotate lever " + self + " on=" + turnOn);
    }
}

// The camouflaged book lever inherits the Thief II Invert flag.
class T2BookLever extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            Move(!TargetIsOn());
    }

    function OnTurnOn() { Move(true); }
    function OnTurnOff() { Move(false); }
    function OnGoForward() { Move(true); }
    function OnGoBackward() { Move(false); }
    function OnToggle() { Move(!TargetIsOn()); }
    function OnToggleNoSE() { OnToggle(); }
    function OnTarget_() { Reply(TargetIsOn()); }

    function OnSynchUp()
    {
        local source = message().from;
        local state = Property.Possessed(source, "StTweqJoints") ? "StTweqJoints" : "StTweqRot";
        if (Property.Possessed(source, state))
            Move((Property.Get(source, state, "AnimS") & 2) != 0);
    }

    function TargetIsOn()
    {
        if (IsDataSet("RequestedBookPosition"))
            return GetData("RequestedBookPosition");
        return (Property.Get(self, "StTweqJoints", "AnimS") & 2) != 0;
    }

    function Move(turnOn)
    {
        if (Locked.IsLocked(self))
        {
            foreach (link in Link.GetAll("ScriptParams", self))
                if (LinkTools.LinkGetData(link, "") == "ErrorOutput")
                    PostMessage(LinkDest(link), "TurnOn");
            return;
        }
        if (turnOn == TargetIsOn())
            return;

        SetData("RequestedBookPosition", turnOn);
        // The book's authored On endpoint is the reverse joint endpoint.
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeJoints,
            turnOn ? eTweqDo.kTweqDoReverse : eTweqDo.kTweqDoForward);
        Sound.PlayEnvSchema(self, turnOn ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self, 0);
        Link.BroadcastOnAllLinks(self, "SynchUp", "~FrobProxy");
    }

    function OnTweqComplete()
    {
        if (message().Type != eTweqType.kTweqTypeJoints ||
            message().Op != eTweqOperation.kTweqOpHaltTweq || !IsDataSet("RequestedBookPosition"))
            return;

        local on = GetData("RequestedBookPosition");
        ClearData("RequestedBookPosition");
        local flags = Property.Get(self, "TrapFlags");
        Link.BroadcastOnAllLinks(self, on != ((flags & 2) != 0) ? "TurnOn" : "TurnOff", "ControlDevice");
    }
}
