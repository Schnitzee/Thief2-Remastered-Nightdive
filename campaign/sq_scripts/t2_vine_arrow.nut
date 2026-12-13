class T2RopeSurfaceRules extends SqRootScript
{
    function OnPhysCollision()
    {
        local surface = message().collObj;
        if (!surface || !Property.Possessed(surface, "CanAttach"))
            return;

        local surfaceMask = Property.Get(surface, "CanAttach");
        local arrowMask = Property.Get(self, "CanAttach");
        // The native rope script accepts two nonzero masks. Thief II
        // requires a common material bit, which distinguishes metal grates.
        if (surfaceMask && arrowMask && (surfaceMask & arrowMask) == 0)
            PostMessage(self, "T2RejectRopeImpact");
    }

    function OnT2RejectRopeImpact()
    {
        local owned = Link.GetOne("Owns", self);
        if (!owned)
            return;
        Object.Destroy(LinkDest(owned));
        Damage.Slay(self, 0);
    }
}

class T2VineRope extends SqRootScript
{
    function OnBeginScript()
    {
        // DeployRope adds Owns after creating the rope.
        PostMessage(self, "T2FinishVine");
    }

    function OnT2FinishVine()
    {
        local owner = Link.GetOne("~Owns", self);
        if (!owner)
            return;

        local arrow = LinkDest(owner);
        local isVine = Object.InheritsFrom(arrow, "VineArrow");
        if (!isVine && !Object.InheritsFrom(arrow, "RopeArrow"))
            return;

        Property.Set(self, "SuspObj", "Is Suspicious", true);
        Property.Set(self, "SuspObj", "Minimum Light Level", 0.15);
        if (!isVine)
            return;

        local vine = Object.Named("VineArrowVine");
        if (vine)
            Property.SetSimple(self, "ModelName", Property.Get(vine, "ModelName"));

        if (Link.AnyExist("Owns", self))
            return;

        local clump = Object.BeginCreate("VineClump");
        if (!clump)
            return;
        // Place the clump at the arrow rather than the hanging rope's center.
        Object.Teleport(clump, Object.Position(arrow), Object.Facing(arrow));
        Object.EndCreate(clump);
        Link.Create("Owns", self, clump);
    }

    function OnSlain() { RemoveClump(); }
    function OnEndScript() { RemoveClump(); }

    function RemoveClump()
    {
        local link = Link.GetOne("Owns", self);
        if (link && Object.InheritsFrom(LinkDest(link), "VineClump"))
            Object.Destroy(LinkDest(link));
    }
}
