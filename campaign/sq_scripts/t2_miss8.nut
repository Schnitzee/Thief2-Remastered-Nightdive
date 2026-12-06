// The original MawBounds object supplies the cemetery portal's trigger volume.
class MawPortal extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, 4); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, 4); }

    function OnPhysEnter()
    {
        local actor = message().transObj;
        if (!actor)
            return;

        if (Object.InheritsFrom(actor, "Avatar"))
        {
            if (Quest.Get("goal_state_0") != 0)
                return;

            Quest.Set("EndingTime", 0);
            for (local goal = 1; goal <= 20; ++goal)
            {
                if (Quest.Get("goal_optional_" + goal) && !Quest.Get("goal_reverse_" + goal) &&
                    Quest.Get("goal_state_" + goal) == 0)
                    Quest.Set("goal_state_" + goal, 3);
            }
            Quest.Set("goal_state_0", 1);
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss8] Garrett entered MawBounds");
        }
        else if (Object.InheritsFrom(actor, "Creature"))
            PostMessage(actor, "PortalFade");
    }
}

// StdScroll still opens the original parchment. This handler restores the
// objective and voice cue that the missing GoalScroll attached to inventory use.
class T2CourierNoteRead extends SqRootScript
{
    function OnFrobInvEnd()
    {
        if (message().Abort || message().Frobber != Object.Named("Player"))
            return;

        if (!IsDataSet("ReadCuePending"))
        {
            SetData("ReadCuePending", true);
            SetOneShotTimer("ReadCue", 0.1);
        }

        if (Quest.Get("goal_state_1") == 0)
        {
            Quest.Set("goal_state_1", 1);
            if (Engine.ConfigIsDefined("t2compat_trace"))
                print("[T2Compat miss8] Garrett read TheNote");
        }
    }

    function OnTimer()
    {
        if (message().name != "ReadCue" || !IsDataSet("ReadCuePending"))
            return;
        ClearData("ReadCuePending");
        Sound.PlaySchemaAmbient(self, "gar0804");
    }
}

// The cemetery ambush relay controls the Pagan's original pause marker.
class StickingPoint extends SqRootScript
{
    function OnTurnOn()
    {
        local pagan = Object.Named("ThePagan");
        if (!pagan)
            return;
        local watch = Link.GetOne("AIWatchObj", pagan, self);
        if (watch)
            Link.Destroy(watch);
    }

    function OnTurnOff()
    {
        local pagan = Object.Named("ThePagan");
        if (pagan && !Link.AnyExist("AIWatchObj", pagan, self))
            Link.Create("AIWatchObj", pagan, self);
    }
}
