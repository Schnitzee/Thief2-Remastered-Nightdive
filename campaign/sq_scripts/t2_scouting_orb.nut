// The engine throws and retrieves Grenadz inventory items. The original
// CamGrenade script takes over once a player-thrown orb has settled.
class CamGrenade extends SqRootScript
{
    function OnBeginScript()
    {
        Physics.SubscribeMsg(self, 8); // PhysFellAsleep
        ScheduleSettleCheck();
    }

    function OnEndScript()
    {
        Physics.UnsubscribeMsg(self, 8);
        if (Camera.GetCameraParent() == self)
            Camera.CameraReturn(self);
    }

    function OnFrobInvEnd()
    {
        if (!message().Abort && message().Frobber == Object.Named("Player"))
            ScheduleSettleCheck();
    }

    function OnPhysFellAsleep()
    {
        local player = Object.Named("Player");
        local throwLink = FindThrow(player);
        if (throwLink)
            StartViewing(player, throwLink);
    }

    function OnTimer()
    {
        if (message().name != "CheckOrbVelocity")
            return;
        ClearData("SettleCheck");

        local player = Object.Named("Player");
        local throwLink = FindThrow(player);
        if (!throwLink || !Physics.HasPhysics(self))
            return;

        local velocity = vector();
        Physics.GetVelocity(self, velocity);
        if (velocity.Dot(velocity) < 4.0)
            StartViewing(player, throwLink);
        else
            ScheduleSettleCheck();
    }

    function FindThrow(player)
    {
        if (!player || Link.AnyExist("~Contains", self))
            return 0;
        return Link.GetOne("CulpableFor", player, self);
    }

    function ScheduleSettleCheck()
    {
        if (!IsDataSet("SettleCheck"))
            SetData("SettleCheck", SetOneShotTimer("CheckOrbVelocity", 1.0));
    }

    function StartViewing(player, throwLink)
    {
        Camera.DynamicAttach(self);
        if (Camera.GetCameraParent() != self)
            return;

        // Consume the launch link so subsequent contacts cannot reopen the
        // view. Throwing a retrieved orb creates a fresh link.
        Link.Destroy(throwLink);
        DrkPowerups.TriggerWorldFlash(player);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat gen] Scouting orb " + self + " took the camera from " + player);
    }
}

class CamReturn extends SqRootScript
{
    function OnDamage()
    {
        if (message().damage <= 0 || self != Object.Named("Player") || !Camera.IsRemote())
            return;

        local orb = Camera.GetCameraParent();
        if (!Object.InheritsFrom(orb, "CameraGrenade"))
            return;

        Camera.CameraReturn(orb);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat gen] Scouting orb " + orb + " returned the camera after damage");
    }
}
