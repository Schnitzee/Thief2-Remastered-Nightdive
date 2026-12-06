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
