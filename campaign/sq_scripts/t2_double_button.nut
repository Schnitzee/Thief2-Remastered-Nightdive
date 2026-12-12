// Thief II controllers keep physical travel separate from the outgoing signal.
class T2FixtureLever extends SqRootScript
{
    function OnBeginScript()
    {
        // A save from the preceding port can contain a switch mid-stroke.
        if (IsDataSet("PendingOutput") || IsDataSet("RequestedBookPosition"))
        {
            ClearData("PendingOutput");
            ClearData("RequestedBookPosition");
            if ((Property.Get(self, MotionState(), "AnimS") & 1) != 0)
                SetData("Travel", TargetIsForward());
        }
        if (IsDataSet("Travel"))
        {
            if (IsDataSet("CompletionTimer"))
            {
                KillTimer(GetData("CompletionTimer"));
                ClearData("CompletionTimer");
            }
            ScheduleCompletion();
        }
    }

    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            Toggle();
    }

    function OnTurnOn() { Move(true); }
    function OnTurnOff() { Move(false); }
    function OnGoForward() { Move(true); }
    function OnGoBackward() { Move(false); }
    function OnGoReverse() { Move(false); }
    function OnToggle() { Toggle(); }
    function OnToggleNoSE() { Toggle(false); }
    function OnTarget_() { Reply(Property.Possessed(self, MotionState()) && !TargetIsForward()); }

    function OnSynchUp()
    {
        local source = message().from;
        local state = Property.Possessed(source, "StTweqJoints") ? "StTweqJoints" : "StTweqRot";
        if (Property.Possessed(source, state))
            Move((Property.Get(source, state, "AnimS") & 2) == 0, false);
    }

    function MotionType() { return eTweqType.kTweqTypeJoints; }
    function MotionState() { return "StTweqJoints"; }

    function TargetIsForward()
    {
        if (IsDataSet("Travel"))
            return GetData("Travel");
        return (Property.Get(self, MotionState(), "AnimS") & 2) == 0;
    }

    function Toggle(sideEffects = true)
    {
        Move(!TargetIsForward(), sideEffects);
    }

    function Move(forward, sideEffects = true)
    {
        if (Locked.IsLocked(self))
        {
            NotifyParameter("ErrorOutput", "TurnOn");
            return;
        }

        local state = MotionState();
        if (!Property.Possessed(self, state) || forward == TargetIsForward())
            return;

        local motionData = BeforeMotionStarts();
        ActReact.React("tweq_control", 1.0, self, 0, MotionType(),
            forward ? eTweqDo.kTweqDoForward : eTweqDo.kTweqDoReverse);
        // A highlighted lever whose tweq could not start must not actuate a target.
        if ((Property.Get(self, state, "AnimS") & 1) == 0)
            return;

        SetData("Travel", forward);
        AfterMotionStarts(motionData);
        ScheduleCompletion();
        Sound.PlayEnvSchema(self, forward ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self, 0);
        Link.BroadcastOnAllLinks(self, "SynchUp", "~FrobProxy");
        if (sideEffects)
            NotifyParameter("SideEffect", "ToggleNoSE");
    }

    function BeforeMotionStarts() { return null; }
    function AfterMotionStarts(motionData) {}

    function NotifyParameter(label, event)
    {
        foreach (link in Link.GetAll("ScriptParams", self))
            if (LinkTools.LinkGetData(link, "") == label)
                PostMessage(LinkDest(link), event);
    }

    function ScheduleCompletion()
    {
        if (!IsDataSet("CompletionTimer"))
            SetData("CompletionTimer", SetOneShotTimer("T2FixtureCompletion", 0.1));
    }

    function OnTimer()
    {
        if (message().name != "T2FixtureCompletion")
            return;
        ClearData("CompletionTimer");
        CheckCompletion();
    }

    function OnTweqComplete()
    {
        if (message().Type == MotionType() && message().Op == eTweqOperation.kTweqOpHaltTweq)
            CheckCompletion();
    }

    function CheckCompletion()
    {
        if (!IsDataSet("Travel"))
            return;
        if ((Property.Get(self, MotionState(), "AnimS") & 1) != 0)
        {
            ScheduleCompletion();
            return;
        }

        local forward = GetData("Travel");
        ClearData("Travel");
        SendOutput(forward);
    }

    function SendOutput(on)
    {
        local flags = Property.Possessed(self, "TrapFlags") ? Property.Get(self, "TrapFlags") : 0;
        if ((flags & (on ? 4 : 8)) != 0)
            return;
        if (on && Property.Possessed(self, "DarkStat") && (Property.Get(self, "DarkStat") & 4) != 0)
            DarkGame.FoundObject(self);

        Link.BroadcastOnAllLinks(self, on != ((flags & 2) != 0) ? "TurnOn" : "TurnOff", "ControlDevice");
        if ((flags & 1) != 0)
            Property.SetSimple(self, "Locked", true);
    }
}

class DoubleButton extends T2FixtureLever
{
    function OnBeginScript()
    {
        base.OnBeginScript();
        Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg);
    }

    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnPhysCollision()
    {
        local other = message().collObj;
        if (message().Submod == 4 && other && !Object.InheritsFrom(other, "Creature") &&
            !Object.InheritsFrom(other, "Avatar"))
            Toggle();
    }

    function BeforeMotionStarts()
    {
        // Match the original controller's follower calculation, including
        // reversing a pair that is already in motion.
        local primary = Property.Get(self, "StTweqJoints", "Joint2AnimS");
        if ((Property.Get(self, "StTweqJoints", "AnimS") & 1) != 0)
            primary = primary ^ 2;
        return primary | 1;
    }

    function AfterMotionStarts(follower)
    {
        Property.Set(self, "StTweqJoints", "Joint1AnimS", follower);
    }
}

// These book levers retain the original donor's Invert flag and links.
class T2BookLever extends T2FixtureLever {}
