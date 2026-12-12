// Both missions use the same named secret doors and campaign flags.
class TrackHid extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting || !Property.Possessed(self, "DarkStat") ||
            !Quest.Get("Hid" + Object.GetName(self)))
            return;

        local stats = Property.Get(self, "DarkStat");
        if ((stats & 4) != 0)
        {
            Property.SetSimple(self, "DarkStat", stats & ~4);
            Quest.Set("DrSScrtCnt", Quest.Get("DrSScrtCnt") - 1);
        }
    }

    function OnEndScript()
    {
        if (Property.Possessed(self, "DarkStat") && (Property.Get(self, "DarkStat") & 4) == 0)
            Quest.Set("Hid" + Object.GetName(self), 1, eQuestDataType.kQuestDataCampaign);
    }
}

class AICatchPlayer extends SqRootScript
{
    function OnHighAlert()
    {
        if (Quest.Get("goal_state_11") != 3)
            Quest.Set("goal_state_11", 3);
    }

    function OnAlertness()
    {
        if (message().level == eAIScriptAlertLevel.kHighAlert)
            OnHighAlert();
    }

    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead && Property.Possessed(self, "HitPoints") &&
            Property.Get(self, "HitPoints") > 0)
            OnHighAlert();
    }
}

// The original difficulty hook creates LibBooks in the campaign database.
class SetupCampaignQVars extends SqRootScript
{
    function OnDifficulty()
    {
        Quest.Set("LibBooks", Quest.Get("LibBooks"), eQuestDataType.kQuestDataCampaign);
        SetData("CampaignLibrary", true);
    }

    function OnSim()
    {
        if (message().starting || IsDataSet("CampaignLibrary"))
            return;

        // Older Casing checkpoints can already hold the value as a mission quest.
        // Quest.Set only chooses a database when creating the variable.
        local books = Quest.Get("LibBooks");
        if (Quest.Exists("LibBooks"))
            Quest.Delete("LibBooks");
        Quest.Set("LibBooks", books, eQuestDataType.kQuestDataCampaign);
        SetData("CampaignLibrary", true);
    }
}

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

class BarkLetter extends SqRootScript
{
    function OnFrobInvEnd()
    {
        SetOneShotTimer("ReadLetter", 0.2);
    }

    function OnTimer()
    {
        if (message().name != "ReadLetter")
            return;
        local link = Link.GetOne("SoundDescription", self);
        if (link)
        {
            Sound.PlayVoiceOver(self, LinkDest(link));
            ReadLetter();
        }
    }

    function ReadLetter() {}
}

class KarrasLetter extends BarkLetter
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("CheckedCarryover"))
        {
            SetData("CheckedCarryover", true);
            if (Quest.Get("T2CasingHeldLetter"))
                Container.Add(self, Object.Named("Player"), 0, 0);
        }
    }

    function ReadLetter()
    {
        Quest.Set("goal_state_3", 1);
        Quest.Set("goal_visible_4", 1);
    }
}

class KarrasLetter12 extends BarkLetter
{
    function OnContained()
    {
        if (message().container == Object.Named("Player"))
            Quest.Set("T2CasingHeldLetter", message().event == eContainsEvent.kContainAdd ? 1 : 0,
                eQuestDataType.kQuestDataCampaign);
    }

    function ReadLetter()
    {
        Quest.Set("goal_state_4", 1);
        Quest.Set("T2CasingReadLetter", 1, eQuestDataType.kQuestDataCampaign);
    }
}

class M13Goals extends SqRootScript
{
    function OnBeginScript() { InitializeCultivatorGoals(); }
    function OnDifficulty() { InitializeCultivatorGoals(); }

    function OnSim()
    {
        if (message().starting)
            InitializeCultivatorGoals();
    }

    function InitializeCultivatorGoals()
    {
        // The authored Masks database omits state 3. The goal scan stops at a gap.
        if (!Quest.Exists("goal_state_3"))
            Quest.Set("goal_state_3", 0);
        if (!Quest.Exists("goal_visible_4"))
            Quest.Set("goal_visible_4", 0);
        if (Quest.Get("T2CasingReadLetter"))
        {
            CompleteOpenGoal("goal_state_3");
            Quest.Set("goal_visible_4", 1);
        }
    }

    function CompleteOpenGoal(name)
    {
        if (Quest.Get(name) == 0)
            Quest.Set(name, 1);
    }

    function OnContainer()
    {
        if (self != Object.Named("Player") ||
            (message().event != eContainsEvent.kContainAdd && message().event != eContainsEvent.kContainCombine))
            return;

        local item = message().containee;
        if (item == Quest.Get("goal_target_4"))
        {
            CompleteOpenGoal("goal_state_3");
            CompleteOpenGoal("goal_state_4");
        }
        else if (Property.Possessed(item, "CombineType"))
        {
            local kind = Property.Get(item, "CombineType");
            if (kind == "LCMaskSpecial")
            {
                CompleteOpenGoal("goal_state_1");
                PostMessage(self, "T2CombineSpecialMask", item);
            }
            else if (kind == "LCMask")
                PostMessage(self, "T2CountMasks");
        }
    }

    function OnT2CombineSpecialMask()
    {
        local item = message().data;
        local contained = Link.GetOne("Contains", self, item);
        if (contained && Property.Get(item, "CombineType") == "LCMaskSpecial")
        {
            local slot = Container.IsHeld(self, item);
            Property.SetSimple(item, "CombineType", "LCMask");
            Container.Remove(item, self);
            Container.Add(item, self, slot, 1);
            PostMessage(self, "T2CountMasks");
        }
    }

    function OnT2CountMasks()
    {
        local count = 0;
        foreach (link in Link.GetAll("Contains", self))
        {
            local item = LinkDest(link);
            if (Property.Possessed(item, "CombineType") && Property.Get(item, "CombineType") == "LCMask")
                count += Property.Possessed(item, "StackCount") ? Property.Get(item, "StackCount") : 1;
        }
        if (count > 0)
            CompleteOpenGoal("goal_state_0");
        if (count >= 3)
            CompleteOpenGoal("goal_state_2");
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
