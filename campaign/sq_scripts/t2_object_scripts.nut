function T2DiscoverHiddenObject(objectId)
{
    if (Property.Possessed(objectId, "DarkStat") && (Property.Get(objectId, "DarkStat") & 4) != 0)
        DarkGame.FoundObject(objectId);
}

class SlayFind extends SqRootScript
{
    function OnSlain() { T2DiscoverHiddenObject(self); }
}

class FrobFind extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            T2DiscoverHiddenObject(self);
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

// The Bank lock retracts the rod. The door itself waits for a frob.
class NonAutoDoor extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        local frob = message();
        if (frob.Abort)
            return;

        if (Locked.IsLocked(self) && Door.GetDoorState(self) == eDoorStatus.kDoorClosed &&
            !Engine.ConfigIsDefined("LockCheat"))
        {
            Sound.PlayEnvSchema(self, "Event Reject, Operation OpenDoor", self, 0);
            return;
        }

        SetData("PlayerFrob", frob.Frobber == Object.Named("Player"));
        Door.ToggleDoor(self);
    }

    function OnTurnOn() { Door.OpenDoor(self); }
    function OnOpen() { Door.OpenDoor(self); }
    function OnTurnOff() { Door.CloseDoor(self); }
    function OnClose() { Door.CloseDoor(self); }

    function OnDoorOpening() { PlayDoorState("Opening", false); }
    function OnDoorClosing() { PlayDoorState("Closing", false); }
    function OnDoorOpen() { PlayDoorState("Open", true); }
    function OnDoorClose() { PlayDoorState("Closed", true); }
    function OnDoorHalt() { PlayDoorState("Halted", true); }

    function PlayDoorState(state, settled)
    {
        local previous = message().PrevActionType;
        local states = ["Open", "Closed", "Opening", "Closing", "Halted"];
        if (previous < 0 || previous >= states.len())
            return;

        if (settled)
            Sound.HaltSchema(self);
        local tags = "Event StateChange, OpenState " + state + ", OldOpenState " + states[previous];
        if (IsDataSet("PlayerFrob") && GetData("PlayerFrob"))
            tags += ", CreatureType Player";
        if (settled)
            ClearData("PlayerFrob");
        Sound.PlayEnvSchema(self, tags, self, 0);
    }
}

// Compare the settled state with the door's authored starting state.
class SecurityDoor extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting || IsDataSet("InitialDoorOpen"))
            return;

        local state = Door.GetDoorState(self);
        switch (state)
        {
            case eDoorStatus.kDoorOpen:
            case eDoorStatus.kDoorOpening:
                SetData("InitialDoorOpen", 1);
                break;
            case eDoorStatus.kDoorClosed:
            case eDoorStatus.kDoorClosing:
                SetData("InitialDoorOpen", 0);
                break;
        }
    }

    function OnDoorOpen() { UpdateSuspicion(true); }
    function OnDoorClose() { UpdateSuspicion(false); }

    function UpdateSuspicion(open)
    {
        if (!Property.Possessed(self, "SuspObj"))
            return;

        if (!IsDataSet("InitialDoorOpen"))
            SetData("InitialDoorOpen", open ? 1 : 0);
        Property.Set(self, "SuspObj", "Is Suspicious", (open ? 1 : 0) != GetData("InitialDoorOpen"));
    }
}

class InstantiateSuspicious extends SqRootScript
{
    function OnBeginScript()
    {
        if (Property.Possessed(self, "SuspObj") && !Property.PossessedSimple(self, "SuspObj"))
            Property.CopyFrom(self, "SuspObj", Object.Archetype(self));
    }
}

class Instrument extends SqRootScript
{
    function OnFrobWorldEnd() { PlayInstrument(); }
    function OnFrobInvEnd() { PlayInstrument(); }

    function PlayInstrument()
    {
        Sound.PlayEnvSchema(self, "Event Activate", self);
    }
}

class RainSound extends SqRootScript
{
    function OnSim() { if (message().starting) UpdateRain(); }
    function OnDarkGameModeChange() { UpdateRain(); }

    function UpdateRain()
    {
        if (!Property.Possessed(self, "AmbientHacked"))
            return;

        local weather = int_ref();
        local enabled = Engine.ConfigGetInt("render_weather", weather) && weather.tointeger() > 0;
        local flags = Property.Get(self, "AmbientHacked", "Flags");
        Property.Set(self, "AmbientHacked", "Flags", enabled ? flags & ~4 : flags | 4);
    }
}

// The native Thief I arrow plays this schema but leaves its generic AI signal.
class T2PlayNoisemaker extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnEndScript()
    {
        StopNoise();
        Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg);
    }

    function OnPhysCollision()
    {
        if (IsDataSet("Playing"))
            return;

        local schema = Object.Named("noisemaker");
        if (!schema)
            return;

        Property.Set(schema, "AI_SndType", "Signal", "noisemaker" + self);
        Sound.PlaySchemaAtObject(self, schema, self);
        SetData("Playing", true);
    }

    function OnPhysMadeNonPhysical()
    {
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeEmitter, eTweqDo.kTweqDoHalt);
    }

    function OnContainer()
    {
        if (message().containee == self)
            StopNoise();
    }

    function StopNoise()
    {
        Sound.HaltSchema(self);
        ClearData("Playing");
    }
}

class HealingWaterFont extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        local frob = message();
        if (frob.Abort || !frob.Frobber || IsDataSet("RechargeTimer"))
            return;

        SetData("RechargeTimer", SetOneShotTimer("Recharged", 180.0));
        Damage.Damage(frob.Frobber, self, -4, Object.Named("RestoreStim"));
        SetFlow(false);
    }

    function OnTimer()
    {
        if (message().name == "Recharged" && IsDataSet("RechargeTimer"))
        {
            ClearData("RechargeTimer");
            SetFlow(true);
        }
    }

    function SetFlow(enabled)
    {
        local event = enabled ? "TurnOn" : "TurnOff";
        SendMessage(self, event);
        Link.BroadcastOnAllLinks(self, event, "~ParticleAttachement");
    }
}

function T2MatchesLinkedRoom(host, room)
{
    if (!room)
        return false;
    foreach (link in Link.GetAll("Route", host))
    {
        local target = LinkDest(link);
        if (room == target || Object.InheritsFrom(room, target))
            return true;
    }
    return false;
}

// Cavador's objective trap follows his own room transit, even while carried.
class TrigRoomObject extends SqRootScript
{
    function OnObjRoomTransit()
    {
        local entered = T2MatchesLinkedRoom(self, message().ToObjId);
        if (entered != T2MatchesLinkedRoom(self, message().FromObjId))
            Link.BroadcastOnAllLinks(self, entered ? "TurnOn" : "TurnOff", "ControlDevice");
    }
}

// Evidence items stay in the mission's linked room after being dropped.
class TrigRoomDeposit extends SqRootScript
{
    function OnObjRoomTransit()
    {
        local targetRoom = T2MatchesLinkedRoom(self, message().ToObjId);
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
