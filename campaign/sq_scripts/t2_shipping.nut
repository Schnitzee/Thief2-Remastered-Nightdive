// Mission 2's seven spice pickups feed the original counter and comparison.
class T2ShippingSpicePickup extends SqRootScript
{
    function OnFrobWorldEnd()
    {
        if (message().Abort || message().Frobber != Object.Named("Player"))
            return;

        // The original once-only relay on bag 283 feeds the same counter.
        PostMessage(282, "SpiceCollected", self);
    }
}

class T2ShippingSpiceCounter extends SqRootScript
{
    function OnSpiceCollected()
    {
        local pickup = message().data;
        local index = [280, 283, 284, 285, 286, 287, 288].find(pickup);
        if (index == null)
            return;

        local bit = 1 << index;
        local counted = IsDataSet("SpicePicked") ? GetData("SpicePicked") : 0;
        if ((counted & bit) != 0)
            return;

        SetData("SpicePicked", counted | bit);
        Quest.Set("spice_count", Quest.Get("spice_count") + 1);
    }
}
