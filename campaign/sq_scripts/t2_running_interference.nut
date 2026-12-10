// Running Interference uses the original mission's Route links, AI watch points,
// signal responses and conversations. These scripts translate their messages
// and services to the remaster's Squirrel API.
function T2RITrace(text)
{
    if (Engine.ConfigIsDefined("t2compat_trace"))
        print("[T2Compat miss1] " + text);
}

class T2RIWhistle extends SqRootScript
{
    function OnFrobInvEnd()
    {
        local player = message().Frobber;
        if (message().Abort || player != ObjID("Player"))
            return;

        // Enter can deliver two inventory-use messages in one simulation tick.
        local time = GetTime();
        if (IsDataSet("LastUse") && GetData("LastUse") == time)
            return;
        SetData("LastUse", time);

        local sounded = Sound.PlaySchemaAtObject(self, "use_birdcall", player);
        T2RITrace("birdcall schema started=" + sounded);
        if (Quest.Get("goal_state_0") != 0)
            return;

        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local basso = LinkDest(link);
            local radius = LinkTools.LinkGetData(link, "").tofloat();
            local distance = (Object.Position(player) - Object.Position(basso)).Length();
            T2RITrace("birdcall distance=" + distance + " radius=" + radius);
            if (distance <= radius)
            {
                Quest.Set("goal_state_0", 1);
                AI.Signal(basso, "GoTo");
                T2RITrace("birdcall signaled " + Object.GetName(basso));
                return;
            }
        }
    }
}

class T2RIBasso extends SqRootScript
{
    function OnSim()
    {
        if (message().starting)
        {
            T2RITrace("Basso starting his think timer");
            ScheduleThink(11.0);
        }
    }

    function OnGoTo()
    {
        FollowRoute();
    }

    function OnTimer()
    {
        if (message().name != "Think")
            return;

        ClearData("ThinkTimer");
        if (Quest.Get("goal_state_1") == 2)
            return;

        local delay = message().data;
        if (Quest.Get("goal_state_0") == 0)
            CheckGatehouse();
        else
        {
            local previous = Property.Get(self, "AI_IdleOrgn", "Original Location");
            local distance = (Object.Position(self) - previous).Length();
            if (distance / delay < 0.5 && FollowRoute())
                return;
        }
        ScheduleThink(delay);
    }

    function ScheduleThink(delay)
    {
        if (IsDataSet("ThinkTimer"))
            KillTimer(GetData("ThinkTimer"));

        Property.Set(self, "AI_IdleOrgn", "Original Location", Object.Position(self));
        SetData("ThinkTimer", SetOneShotTimer("Think", delay, delay));
    }

    function FollowRoute()
    {
        local route = Link.GetOne("Route", self);
        if (!route)
            return false;

        local marker = LinkDest(route);
        if (!Link.AnyExist("AIWatchObj", self, marker))
            Link.Create("AIWatchObj", self, marker);

        Property.CopyFrom(self, "AI_SigRsp", marker);
        AI.Signal(self, "GoTo");
        ScheduleThink(5.0);
        T2RITrace("Basso route " + Object.GetName(marker));
        return true;
    }

    function CheckGatehouse()
    {
        local gatehouseDoor = ObjID("GatehouseDoor");
        local player = ObjID("Player");
        local position = Object.Position(self);
        if ((Object.Position(gatehouseDoor) - position).Length() < 40.0 &&
            (Object.Position(player) - position).Length() > 90.0)
        {
            Property.SetSimple(gatehouseDoor, "Locked", true);
            Property.CopyFrom(gatehouseDoor, "KeyDst", "FrontGateRight");
        }
    }

    function OnStartPicking()
    {
        foreach (relation in ["Route", "AICurrentPatrol"])
        {
            local links = [];
            foreach (link in Link.GetAll(relation, self))
                links.append(link);
            foreach (link in links)
                Link.Destroy(link);
        }
        Object.RemoveMetaProperty(self, "M-DoesPatrol");
        ScheduleThink(11.0);
        T2RITrace("Basso reached Jenivere's door");
    }

    function OnDoorPickSpoof()
    {
        local door = ObjID("JenivereDoor");
        Sound.PlaySchemaAtObject(door, "lockpik", door);
        ActReact.React("tweq_control", 1.0, door, 0, eTweqType.kTweqTypeJoints, eTweqDo.kTweqDoActivate);
    }

    function OnFinishPicking()
    {
        local door = ObjID("JenivereDoor");
        Sound.HaltSchema(door, "lockpik", door);
        ActReact.React("tweq_control", 1.0, door, 0, eTweqType.kTweqTypeJoints, eTweqDo.kTweqDoHalt);
        Object.AddMetaProperty(self, "M-DoesPatrol");
        T2RITrace("Basso finished picking");
    }

    function OnStartJenConv()
    {
        ScheduleThink(15.0);
        T2RITrace("Basso and Jenivere conversation");
    }

    function OnGrabJen()
    {
        SendMessage("Jenivere", "FollowBasso");
        FollowRoute();
    }
}

class T2RIJenivere extends SqRootScript
{
    function OnSeeBasso()
    {
        local actor = Link.GetOne("~AIConversationActor", self);
        if (actor)
            AI.StartConversation(LinkDest(actor));
    }

    function OnFollowBasso()
    {
        if (IsDataSet("Following"))
            return;

        local basso = ObjID("Basso");
        // The three numbered donors supply separate follow responses. Dark
        // copies each watch point's data when the corresponding link is added.
        for (local index = 0; index < 3; index++)
        {
            local donor = "M-Follow" + index;
            Object.AddMetaProperty(basso, donor);
            Link.Create("AIWatchObj", self, basso);
            Object.RemoveMetaProperty(basso, donor);
        }
        SetData("Following", true);
        T2RITrace("Jenivere following Basso");
    }
}

class T2RIRescueActor extends SqRootScript
{
    function OnKnockout()
    {
        T2RITrace(Object.GetName(self) + " knocked out");
        Quest.Set("goal_state_1", 2);
    }

    function OnSlain()
    {
        T2RITrace(Object.GetName(self) + " slain");
        Quest.Set("goal_state_1", 2);
    }
}

class T2RIExtraction extends SqRootScript
{
    function OnCreatureRoomEnter() { UpdateOccupant(1); }
    function OnCreatureRoomExit() { UpdateOccupant(0); }
    function OnPlayerRoomEnter() { UpdateOccupant(1); }
    function OnPlayerRoomExit() { UpdateOccupant(0); }

    function UpdateOccupant(present)
    {
        local actor = message().MoveObjId;
        local name = Object.GetName(actor);
        local states = { Basso = "BassoOK", Jenivere = "JenOK", Player = "PlayerOK" };
        if (name == null || !(name in states))
            return;

        Quest.Set(states[name], present);
        T2RITrace("extraction " + name + "=" + present);
        if (Quest.Get("goal_state_1") == 0 && Quest.Get("BassoOK") &&
            Quest.Get("JenOK") && Quest.Get("PlayerOK"))
        {
            Quest.Set("goal_state_1", 1);
            T2RITrace("extraction objective fulfilled");
        }
    }
}

class T2RIGatehouseDoor extends SqRootScript
{
    function OnNowUnlocked()
    {
        Property.Remove(self, "Locked");
        Property.Remove(self, "KeyDst");
    }
}

class T2RIExtinguishRelay extends SqRootScript
{
    function OnTurnOff()
    {
        if (Locked.IsLocked(self))
            return;

        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        Property.SetSimple(self, "Locked", true);
        T2RITrace("torch relay started its linked events");
    }
}

// The native lever drives primary joint 2 and sends the light's messages.
class T2RILightSwitchJoint extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kCollisionMsg); }

    function OnFrobWorldEnd()
    {
        if (!message().Abort)
            QueueMirror();
    }

    function OnPhysCollision()
    {
        local other = message().collObj;
        if (message().Submod == 4 && other && !Object.InheritsFrom(other, "Creature") &&
            !Object.InheritsFrom(other, "Avatar"))
            SendMessage(self, "Toggle");
    }

    function OnTurnOn() { QueueMirror(); }
    function OnTurnOff() { QueueMirror(); }
    function OnGoForward() { QueueMirror(); }
    function OnGoBackward() { QueueMirror(); }
    function OnToggle() { QueueMirror(); }
    function OnToggleNoSE() { QueueMirror(); }
    function OnSynchUp() { QueueMirror(); }

    function QueueMirror()
    {
        // Read the new direction after all scripts have seen the input.
        if (!Locked.IsLocked(self))
            PostMessage(self, "T2RIMirrorJoint");
    }

    function OnT2RIMirrorJoint()
    {
        local state = Property.Get(self, "StTweqJoints", "AnimS");
        if (!(state & 1))
            return;

        local primary = Property.Get(self, "StTweqJoints", "Joint2AnimS");
        local follower = Property.Get(self, "StTweqJoints", "Joint1AnimS");
        local mirrored = (follower & ~2) | ((primary & 2) ^ 2) | 1;
        if (mirrored != follower)
            Property.Set(self, "StTweqJoints", "Joint1AnimS", mirrored);
        T2RITrace("bedroom switch primary=" + primary + " follower=" + mirrored);
    }
}

class T2RIJenDoor extends SqRootScript
{
    function OnDoorOpen()
    {
        SetData("Done", true);
    }

    function OnWorldSelect()
    {
        if (!IsDataSet("Done"))
        {
            Sound.PlayVoiceOver(self, "gar0112");
            SetData("Done", true);
        }
    }
}
