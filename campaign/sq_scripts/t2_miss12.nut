class LibraryBook extends SqRootScript
{
    function OnBeginScript()
    {
        Quest.SubscribeMsg(self, "LibBooks");
        UpdateWhispers();
    }

    function OnEndScript() { Quest.UnsubscribeMsg(self, "LibBooks"); }
    function OnQuestChange() { UpdateWhispers(); }

    function UpdateWhispers()
    {
        local setter = Link.GetOne("ControlDevice", self);
        local setting = T2ReadQuestDigits(Property.Possessed(self, "TrapQVar") ? self : LinkDest(setter));
        if (setting == null || setting.name != "LibBooks")
            return;

        local flags = Property.Get(self, "AmbientHacked", "Flags");
        local read = (Quest.Get(setting.name) & setting.value) != 0;
        Property.Set(self, "AmbientHacked", "Flags", read ? flags | 4 : flags & ~4);
    }
}

class ConvJukebox extends SqRootScript
{
    function OnBeginScript() { Quest.SubscribeMsg(self, "LibBooks"); }
    function OnEndScript() { Quest.UnsubscribeMsg(self, "LibBooks"); }
    function OnQuestChange() { Property.SetSimple(self, "Locked", false); }

    function OnTurnOn()
    {
        if (Locked.IsLocked(self))
            return;

        local choices = [];
        foreach (link in Link.GetAll("ControlDevice", self))
            choices.append(LinkDest(link));
        if (!choices.len())
            return;

        local conversation = choices[Data.RandInt(0, choices.len() - 1)];
        local actorLink = Link.GetOne("AIConversationActor", conversation);
        if (actorLink)
        {
            local actor = LinkDest(actorLink);
            local sender = message().from;
            Object.Teleport(actor, Object.Position(sender), Object.Facing(sender));
            Object.Destroy(sender);
            Property.Remove(actor, "AI_IdleOrgn");
        }
        AI.StartConversation(conversation);
        local selectionLinks = [];
        foreach (link in Link.GetAll("ControlDevice", self, conversation))
            selectionLinks.append(link);
        foreach (link in selectionLinks)
            Link.Destroy(link);
        Property.SetSimple(self, "Locked", true);
    }
}

// World selection and inventory acquisition are separate original events.
class Cultivator extends SqRootScript
{
    function OnWorldSelect()
    {
        if (Quest.Get("goal_state_3") != 0)
            return;

        Sound.PlayVoiceOver(self, "gar1308");
        Quest.Set("goal_state_3", 1);
    }
}
