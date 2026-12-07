// Destruction reveals secrets only on objects marked hidden by the mission.
class SlayFind extends SqRootScript
{
    function OnSlain()
    {
        if (Property.Possessed(self, "DarkStat") && (Property.Get(self, "DarkStat") & 4) != 0)
            DarkGame.FoundObject(self);
    }
}

// Thief II uses this script on locks whose models change after unlocking.
// The mission keeps its original key, lock and model animation properties.
class TransformLock extends SqRootScript
{
    function OnNowUnlocked()
    {
        ActReact.React("tweq_control", 1.0, self, 0,
            eTweqType.kTweqTypeModels, eTweqDo.kTweqDoActivate);
        Property.Set(self, "KeyDst", "RegionMask", 0);

        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] TransformLock handled NowUnlocked for " + self);
    }
}

// Keep the authored hatch joints in step with the native door.
class SubDoorJoints extends SqRootScript
{
    function OnDoorOpening() { MoveJoints(eTweqDo.kTweqDoReverse); }
    function OnDoorClose() { MoveJoints(eTweqDo.kTweqDoForward); }

    function MoveJoints(direction)
    {
        if (Property.Possessed(self, "CfgTweqJoints"))
            ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeJoints, direction);
    }
}

// Evidence items stay in the mission's linked room after being dropped.
class TrigRoomDeposit extends SqRootScript
{
    function OnObjRoomTransit()
    {
        local room = message().ToObjId;
        local targetRoom = false;
        foreach (link in Link.GetAll("Route", self))
        {
            local target = LinkDest(link);
            if (room == target || (room && Object.InheritsFrom(room, target)))
            {
                targetRoom = true;
                break;
            }
        }
        SetData("InTargetRoom", targetRoom);
        SetDeposited(targetRoom && !Link.AnyExist("~Contains", self));
    }

    function OnContained()
    {
        if (message().event == eContainsEvent.kContainAdd)
            SetDeposited(false);
        else if (message().event == eContainsEvent.kContainRemove && IsDataSet("InTargetRoom"))
            SetDeposited(GetData("InTargetRoom"));
    }

    function SetDeposited(deposited)
    {
        if (deposited == IsDataSet("Deposited"))
            return;
        if (deposited)
            SetData("Deposited", true);
        else
            ClearData("Deposited");

        local event = deposited ? "TurnOn" : "TurnOff";
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat] TrigRoomDeposit " + self + " " + event);
        Link.BroadcastOnAllLinks(self, event, "ControlDevice");
    }
}
