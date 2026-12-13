// The two axes in vswitch1 point in opposite directions. Equal joint
// coordinates give one pressed button and one released button.
function T2PairedSwitchFollower(obj, forward)
{
    local old = Property.Get(obj, "StTweqJoints", "Joint1AnimS");
    local flags = (old & ~2) | (forward ? 1 : 3);
    if (flags != old)
        Property.Set(obj, "StTweqJoints", "Joint1AnimS", flags);
    return flags;
}

function T2AlignPairedSwitchPose(obj)
{
    if (!Property.Possessed(obj, "JointPos") || (Property.Get(obj, "StTweqJoints", "AnimS") & 1) != 0)
        return;
    local primary = Property.Get(obj, "JointPos", "Joint 2");
    if (Property.Get(obj, "JointPos", "Joint 1") != primary)
        Property.Set(obj, "JointPos", "Joint 1", primary);
}

function T2ReadFixtureJointPose(obj)
{
    if (!Property.Possessed(obj, "JointPos") || !Property.Possessed(obj, "CfgTweqJoints"))
        return null;
    local joint = Property.Get(obj, "CfgTweqJoints", "Primary Joint");
    if (typeof joint != "integer" || joint < 1 || joint > 6)
        return null;
    local position = Property.Get(obj, "JointPos", "Joint " + joint);
    local limits = Property.Get(obj, "CfgTweqJoints", "    rate-low-high" + (joint == 1 ? "" : joint.tostring()));
    if (!limits || limits.y == limits.z)
        return null;
    return { position = position, low = limits.y, high = limits.z };
}

function T2ReadFixtureJointEndpoint(obj)
{
    local pose = T2ReadFixtureJointPose(obj);
    if (!pose)
        return null;
    // On halt the remaster can clear the direction flag. Authored joint
    // positions survive the halt and a save/restore.
    local midpoint = (pose.low + pose.high) * 0.5;
    return pose.high > pose.low ? pose.position > midpoint : pose.position < midpoint;
}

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
                SetData("Travel", TargetIsForward() ? 1 : 0);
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
        {
            local flags = Property.Get(source, state, "AnimS");
            local endpoint = (flags & 1) == 0 ? T2ReadFixtureJointEndpoint(source) : null;
            Move(endpoint == null ? (flags & 2) == 0 : endpoint, false);
        }
    }

    function MotionType() { return eTweqType.kTweqTypeJoints; }
    function MotionState() { return "StTweqJoints"; }

    function TargetIsForward()
    {
        if (IsDataSet("Travel"))
            return GetData("Travel") != 0;

        local flags = Property.Get(self, MotionState(), "AnimS");
        if ((flags & 1) == 0)
        {
            local endpoint = T2ReadFixtureJointEndpoint(self);
            if (endpoint != null)
                return endpoint;
            if (IsDataSet("SettledForward"))
                return GetData("SettledForward") != 0;
        }
        return (flags & 2) == 0;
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

        ActReact.React("tweq_control", 1.0, self, 0, MotionType(),
            forward ? eTweqDo.kTweqDoForward : eTweqDo.kTweqDoReverse);
        // A highlighted lever whose tweq could not start must not actuate a target.
        if ((Property.Get(self, state, "AnimS") & 1) == 0)
            return;

        SetData("Travel", forward ? 1 : 0);
        AfterMotionStarts(forward);
        ScheduleCompletion();
        Sound.PlayEnvSchema(self, forward ? "Event StateChange DirectionState Forward" :
            "Event StateChange DirectionState Reverse", self, 0);
        Link.BroadcastOnAllLinks(self, "SynchUp", "~FrobProxy");
        if (sideEffects)
            NotifyParameter("SideEffect", "ToggleNoSE");
    }

    function AfterMotionStarts(forward) {}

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

        local forward = GetData("Travel") != 0;
        ClearData("Travel");
        local pose = T2ReadFixtureJointPose(self);
        if (pose)
        {
            local delta = pose.position - (forward ? pose.high : pose.low);
            if (delta < -0.001 || delta > 0.001)
                return;
        }
        SetData("SettledForward", forward ? 1 : 0);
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
        T2AlignPairedSwitchPose(self);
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

    function AfterMotionStarts(forward)
    {
        T2PairedSwitchFollower(self, forward);
    }
}

// These book levers retain the original donor's Invert flag and links.
class T2BookLever extends T2FixtureLever {}

// The Blackmail button uses the standard momentary action once.
class T2OnceButton extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            Press();
    }

    function OnPhysCollision()
    {
        local other = message().collObj;
        if (message().Submod == 4 && other && !Object.InheritsFrom(other, "Creature") &&
            !Object.InheritsFrom(other, "Avatar"))
            Press();
    }

    function Press()
    {
        if (Locked.IsLocked(self))
            return;

        Sound.PlayEnvSchema(self, "Event Activate", self, 0);
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeJoints, eTweqDo.kTweqDoActivate);
        Property.SetSimple(self, "Locked", true);
    }
}
