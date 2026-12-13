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

function T2CourierTrace(text)
{
    if (Engine.ConfigIsDefined("t2compat_trace"))
        print("[T2Compat miss8] " + text);
}

// The original starting point monitors the engine's successful pickpocket
// count. Its quest traps still decide how the Expert objective is displayed.
class PickPocketGoalScript extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && Target() > 0 && !IsDataSet("PickPocketTimer"))
            ScheduleCheck();
    }

    function OnContained() { CheckPickpockets(); }

    function OnTimer()
    {
        if (message().name == "PickPocketCheck")
        {
            ScheduleCheck();
            CheckPickpockets();
        }
    }

    function ScheduleCheck()
    {
        SetData("PickPocketTimer", SetOneShotTimer("PickPocketCheck", 5.0));
    }

    function Target() { return Quest.Get("QPickPocketTarget" + Quest.Get("difficulty")); }

    function CheckPickpockets()
    {
        local target = Target();
        local status = Quest.Get("PickPockStat");
        if (target <= 0 || status == 1)
            return;

        local remaining = target - Quest.Get("DrSPocketOK");
        if (remaining <= 0)
        {
            Quest.Set("PickPockStat", 1);
            T2CourierTrace("pickpocket target met");
            return;
        }

        // A movably frobbable item on a belt or alternate slot counts as
        // available unless its container is dead. The scan includes non-AI.
        foreach (link in Link.GetAll("Contains", 0, 0))
        {
            local item = LinkDest(link);
            local reverse = Link.GetOne("~Contains", item);
            if (!reverse)
                continue;
            local owner = LinkDest(reverse);
            local slot = Container.IsHeld(owner, item);
            if ((slot == -1 || slot == -3) &&
                Property.Possessed(item, "FrobInfo") &&
                (Property.Get(item, "FrobInfo", "World Action") & 1) &&
                (!Property.Possessed(owner, "AI_Mode") || Property.Get(owner, "AI_Mode") != eAIMode.kAIM_Dead) &&
                --remaining == 0)
                return;
        }
        if (status != -1)
        {
            Quest.Set("PickPockStat", -1);
            T2CourierTrace("pickpocket target unreachable");
        }
    }
}

function T2CourierFail(reason)
{
    if (Quest.Get("goal_state_0") != 0)
        return;
    Quest.Set("goal_state_0", 3);
    T2CourierTrace("lost the trail: " + reason);
}

// StdScroll opens the parchment. The letter tracks its location even when
// either courier or Garrett carries it.
class T2CourierNoteRead extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("TrailTimer"))
            SetData("TrailTimer", SetOneShotTimer("TrailDistance", 1.0));
    }

    function OnContained()
    {
        local owner = message().container;
        if (message().event == eContainsEvent.kContainRemove)
        {
            Object.RemoveMetaProperty(self, "MostlyFrobInert");
            if (!Property.Possessed(self, "PhysType"))
                Property.CopyFrom(self, "PhysType", "M-LetterDims");
            if (owner && !Object.InheritsFrom(owner, "Avatar") && !Object.RenderedThisFrame(owner))
                Object.Teleport(self, vector(), vector(), owner);
            T2CourierTrace("letter released by " + owner);
        }
        else if (message().event == eContainsEvent.kContainAdd && owner == Object.Named("ThePagan"))
            PostMessage(owner, "T2CourierReceivedNote");
    }

    function OnWorldSelect()
    {
        Sound.PlayVoiceOver(self, "gar0802");
    }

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
        if (message().name == "TrailDistance")
        {
            ClearData("TrailTimer");
            if (Quest.Get("goal_state_0") != 0)
                return;
            local player = Object.Named("Player");
            local containment = Link.GetOne("~Contains", self);
            local target = containment ? LinkDest(containment) : self;
            local limit = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 100;
            if (player && (Object.Position(player) - Object.Position(target)).Length() > limit)
                T2CourierFail("letter outside tracking range");
            else
                SetData("TrailTimer", SetOneShotTimer("TrailDistance", 1.0));
            return;
        }
        if (message().name != "ReadCue" || !IsDataSet("ReadCuePending"))
            return;
        ClearData("ReadCuePending");
        Sound.PlayVoiceOver(self, "gar0804");
    }
}

// The authored watch actions still choose when the actor looks back or drops
// the note. M-Courier also adds this script to the Pagan during the handoff.
class Courier extends SqRootScript
{
    function OnBeginScript() { SetNoteFrobbable(false); }
    function OnKnockout() { SetNoteFrobbable(true); }
    function OnSlain() { SetNoteFrobbable(true); }

    function SetNoteFrobbable(enabled)
    {
        local note = Object.Named("TheNote");
        if (!note || !Link.AnyExist("Contains", self, note))
            return;
        if (enabled)
            Object.RemoveMetaProperty(note, "MostlyFrobInert");
        else
            Object.AddMetaProperty(note, "MostlyFrobInert");
    }

    function OnReached()
    {
        local chance = message().data;
        Reply(chance != null && Data.RandInt(1, 100) < chance.tointeger());
    }

    function OnHighAlert()
    {
        if (self == Object.Named("Firstguy") && Link.AnyExist("Contains", self, "TheNote"))
            T2CourierFail("Mosley noticed Garrett");
    }
}

class Moseley extends SqRootScript
{
    function OnAlertness()
    {
        if (message().level == eAIScriptAlertLevel.kHighAlert)
            OnHighAlert();
    }

    function OnHighAlert()
    {
        if (Link.AnyExist("Contains", self, "TheNote"))
            T2CourierFail("Mosley noticed Garrett");
    }

    function OnAIModeChange()
    {
        local mode = message().mode;
        if ((mode == eAIMode.kAIM_Combat || mode == eAIMode.kAIM_Dead) &&
            Link.AnyExist("Contains", self, "TheNote"))
            T2CourierFail("Mosley entered combat or died with the letter");
    }

    function OnStakeout()
    {
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local target = LinkDest(link);
            local setting = LinkTools.LinkGetData(link, "");
            local delay = typeof setting == "string" && setting.len() ? setting.tointeger() : 0;
            if (delay > 0)
                SetOneShotTimer("Stakeout", delay / 1000.0, target);
            else
                PostMessage(target, "TurnOn");
        }
        T2CourierTrace("Mosley dispatched the stakeout links");
    }

    function OnTimer()
    {
        if (message().name == "Stakeout" && Object.Exists(message().data))
            SendMessage(message().data, "TurnOn");
    }
}

class ThePagan extends SqRootScript
{
    function HasNote() { return Link.AnyExist("Contains", self, "TheNote"); }
    function OnHaveIGotNote() { Reply(HasNote()); }
    function OnNoteGone() { T2CourierFail("the Pagan found the letter missing"); }

    function OnWantNote()
    {
        local needsNote = !HasNote();
        Reply(needsNote);
        if (needsNote && !IsDataSet("NoteTimer"))
            SetData("NoteTimer", SetOneShotTimer("NoteDeadline", 30.0));
    }

    function OnT2CourierReceivedNote()
    {
        if (!HasNote())
            return;
        if (IsDataSet("NoteTimer"))
        {
            KillTimer(GetData("NoteTimer"));
            ClearData("NoteTimer");
        }
        local lookback = Object.Named("CemGateLookback");
        if (lookback && !Link.AnyExist("AIWatchObj", self, lookback))
            Link.Create("AIWatchObj", self, lookback);
        if (Quest.Get("goal_state_1") == 0)
            Quest.Set("goal_state_1", 3);
        T2CourierTrace("the Pagan received the letter");
    }

    function OnJigUp()
    {
        local player = Object.Named("Player");
        if (Object.RenderedThisFrame(self) || (player && (Object.Position(player) - Object.Position(self)).Length() < 40))
            T2CourierFail("the Pagan found Garrett");
    }

    function OnHighAlert()
    {
        if (!IsDataSet("AttackStarted"))
            T2CourierFail("the Pagan reached high alert");
    }

    function OnAlertness()
    {
        if (message().level == eAIScriptAlertLevel.kHighAlert)
            OnHighAlert();
    }

    function OnAIModeChange()
    {
        local mode = message().mode;
        if (mode == eAIMode.kAIM_Dead ||
            (mode == eAIMode.kAIM_Combat && HasNote() && !IsDataSet("AttackStarted")))
            T2CourierFail("the Pagan entered combat or died");
    }

    function OnStartAttack()
    {
        if (IsDataSet("AttackStarted"))
            return;
        SetData("AttackStarted", true);
        Property.SetSimple(self, "AI_Team", 3);
        Link.BroadcastOnAllLinks(self, "TurnOn", "ControlDevice");
        foreach (link in Link.GetAll("ScriptParams", self))
            AI.Signal(LinkDest(link), "StartAttack");
        SetData("AttackTimer", SetOneShotTimer("EndAttack", 15.0));
        T2CourierTrace("the cemetery ambush started");
    }

    function OnDamage()
    {
        if (IsDataSet("AttackTimer") && message().culprit &&
            Object.InheritsFrom(message().culprit, "Mechanist"))
            EndAttack();
    }

    function EndAttack()
    {
        KillTimer(GetData("AttackTimer"));
        ClearData("AttackTimer");
        Property.SetSimple(self, "AI_Team", 1);
        foreach (relation in ["~AIAttack", "~AIAwareness"])
        {
            local links = [];
            foreach (link in Link.GetAll(relation, self))
                links.append(link);
            foreach (link in links)
                Link.Destroy(link);
        }
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeEmitter, eTweqDo.kTweqDoActivate);
        local note = Object.Named("TheNote");
        if (note)
        {
            local range = Property.Possessed(note, "ScriptTiming") ? Property.Get(note, "ScriptTiming") : 100;
            Property.SetSimple(note, "ScriptTiming", range + 400);
        }

        local exit = Object.Named("MawPatrol");
        Property.CopyFrom(self, "AI_FleeCond", "M-OnlyFlee");
        if (exit)
        {
            Link.Create("AIFlee", self, exit);
            SetPatrolPoint(self, exit);
        }
        Damage.Damage(self, self, 1, Object.Named("WeaponStim"));

        local conversation = 0;
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local actor = LinkDest(link);
            Object.RemoveMetaProperty(actor, "M-AlertCapHigh");
            Object.RemoveMetaProperty(actor, "M-M8NonHostile");
            Property.Set(actor, "AI_Alertness", "Level", eAIScriptAlertLevel.kNoAlert);
            local route = Link.GetOne("Route", actor);
            if (route)
            {
                local target = LinkDest(route);
                if (Link.AnyExist("AIPatrol", target) || Link.AnyExist("~AIPatrol", target))
                {
                    SetPatrolPoint(actor, target);
                    Property.SetSimple(actor, "AI_Patrol", true);
                }
                else
                {
                    Property.Set(actor, "AI_IdleOrgn", "Original Location", Object.Position(target));
                    Property.SetSimple(actor, "AI_IdlRet", true);
                }
            }
            local actorLink = Link.GetOne("~AIConversationActor", actor);
            if (actorLink)
                conversation = LinkDest(actorLink);
        }
        if (conversation)
            AI.StartConversation(conversation);
        T2CourierTrace("the Pagan fled toward the Maw");
    }

    function SetPatrolPoint(actor, point)
    {
        local current = Link.GetOne("AICurrentPatrol", actor);
        if (current)
            Link.Destroy(current);
        Link.Create("AICurrentPatrol", actor, point);
    }

    function OnPortalFade()
    {
        if (IsDataSet("PortalFade"))
            return;
        SetData("PortalFade", true);
        Object.AddMetaProperty(self, "M-AI-Stasis");
        Object.RemoveMetaProperty(self, "M-DoesPatrol");
        Property.SetSimple(self, "RenderAlpha", 1.875);
        SendMessage(self, "PhantomEnd");
        SetOneShotTimer("PortalCleanup", 2.0);
        if (Quest.Get("goal_state_1") == 0)
            Quest.Set("goal_state_1", 3);
    }

    function OnTimer()
    {
        if (message().name == "NoteDeadline")
        {
            ClearData("NoteTimer");
            if (!HasNote() && Quest.Get("goal_state_0") == 0)
            {
                Quest.Set("EndingTime", 0);
                OnNoteGone();
            }
        }
        else if (message().name == "PortalCleanup")
        {
            local note = Object.Named("TheNote");
            if (note)
                Object.Destroy(note);
            Object.Destroy(self);
        }
        else if (message().name == "EndAttack" && IsDataSet("AttackTimer"))
            EndAttack();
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
