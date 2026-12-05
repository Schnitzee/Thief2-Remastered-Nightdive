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
