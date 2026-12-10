// The Thief II double button reverses its first joint against the second.
class DoubleButton extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            Toggle();
    }

    function OnPhysCollision()
    {
        local other = message().collObj;
        if (message().Submod == 4 && other && !Object.InheritsFrom(other, "Creature") &&
            !Object.InheritsFrom(other, "Avatar"))
            Toggle();
    }

    function OnTurnOn() { Move(true); }
    function OnTurnOff() { Move(false); }
    function OnGoForward() { Move(true); }
    function OnGoBackward() { Move(false); }
    function OnToggle() { Toggle(); }
    function OnToggleNoSE() { Toggle(false); }
    function OnTarget_() { Reply(IsForward()); }

    function OnSynchUp()
    {
        local source = message().from;
        local stateProperty = Property.Possessed(source, "StTweqJoints") ? "StTweqJoints" : "StTweqRot";
        if (Property.Possessed(source, stateProperty))
            Move((Property.Get(source, stateProperty, "AnimS") & 2) == 0, false);
    }

    function IsForward()
    {
        return (Property.Get(self, "StTweqJoints", "AnimS") & 2) == 0;
    }

    function Toggle(sideEffects = true)
    {
        Move(!IsForward(), sideEffects);
    }

    function Move(forward, sideEffects = true)
    {
        if (Locked.IsLocked(self))
        {
            NotifyParameter("ErrorOutput", "TurnOn");
            return;
        }
        if (forward == IsForward())
            return;

        SetData("PendingOutput", forward ? 1 : 0);
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeJoints,
            forward ? eTweqDo.kTweqDoForward : eTweqDo.kTweqDoReverse);
        SetJointDirection("Joint1AnimS", !forward);
        SetJointDirection("Joint2AnimS", forward);
        Sound.PlayEnvSchema(self, forward ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self);
        Link.BroadcastOnAllLinks(self, "SynchUp", "~FrobProxy");
        if (sideEffects)
            NotifyParameter("SideEffect", "ToggleNoSE");
    }

    function SetJointDirection(field, forward)
    {
        local flags = Property.Get(self, "StTweqJoints", field);
        Property.Set(self, "StTweqJoints", field, (flags & ~2) | (forward ? 1 : 3));
    }

    function NotifyParameter(label, event)
    {
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            if (LinkTools.LinkGetData(link, "") == label)
                PostMessage(LinkDest(link), event);
        }
    }

    function OnTweqComplete()
    {
        if (message().Type != eTweqType.kTweqTypeJoints ||
            message().Op != eTweqOperation.kTweqOpHaltTweq || !IsDataSet("PendingOutput"))
            return;

        // The primary joint halts the pair. The joints travel in opposite
        // directions, so the linked device follows the requested switch state.
        local forward = GetData("PendingOutput") != 0;
        ClearData("PendingOutput");
        Link.BroadcastOnAllLinks(self, forward ? "TurnOn" : "TurnOff", "ControlDevice");
    }
}
