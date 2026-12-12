// The original listening rooms, SoundDescription links, and convcont links
// hold the conversation. The variant chooses both the real key and its line.
function T2EavesLink(source, tag, destination = 0)
{
    foreach (link in Link.GetAll("ScriptParams", source, destination))
    {
        if (LinkTools.LinkGetData(link, "") == tag)
            return link;
    }
    return 0;
}

function T2EavesTrace(text)
{
    if (Engine.ConfigIsDefined("t2compat_trace"))
        print("[T2Compat miss6] " + text);
}

class ListenClosely extends SqRootScript
{
    function OnBeginScript()
    {
        for (local goal = 0; goal <= 5; ++goal)
            Quest.SubscribeMsg(self, "goal_state_" + goal);
    }

    function OnEndScript()
    {
        for (local goal = 0; goal <= 5; ++goal)
            Quest.UnsubscribeMsg(self, "goal_state_" + goal);
    }

    function OnQuestChange()
    {
        if (IsDataSet("PlayedWon"))
            return;

        for (local goal = 0; goal <= 3; ++goal)
            if (Quest.Get("goal_state_" + goal) != 1)
                return;

        // The original cue checks the Normal and Hard loot goals.
        if (Quest.Get("goal_state_4") == 1 || Quest.Get("goal_state_5") == 1)
        {
            SetData("PlayedWon", true);
            Sound.PlaySchemaAmbient(self, "gar0618");
        }
    }

    function OnSim()
    {
        if (!message().starting || self != Object.Named("StartingPoint"))
            return;
        if (IsDataSet("Variant"))
        {
            local key = T2EavesLink(self, "keyobj");
            if (key)
                SendMessage(LinkDest(key), "T2EavesVariant", GetData("Variant"));
        }
        else
            Initialize();
    }

    function Initialize()
    {
        if (IsDataSet("Variant"))
            return true;

        local voice = T2EavesLink(self, "soundset");
        local key = T2EavesLink(self, "keyobj");
        local reveal = T2EavesLink(self, "convtrig");
        if (!voice || !key || !reveal)
            return false;

        local variant = Data.RandInt(1, 9);
        local debugVariant = int_ref();
        if (Engine.ConfigGetInt("eaves", debugVariant) &&
            debugVariant.tointeger() >= 1 && debugVariant.tointeger() <= 9)
            variant = debugVariant.tointeger();

        if (!SendMessage(LinkDest(voice), "T2EavesVariant", variant) ||
            !SendMessage(LinkDest(key), "T2EavesVariant", variant))
            return false;

        local marker = T2EavesLink(LinkDest(reveal), "", LinkDest(reveal));
        if (marker)
            LinkTools.LinkSetData(marker, "", variant.tostring());
        SetData("Variant", variant);
        T2EavesTrace("selected key and recording variant " + variant);
        return true;
    }

    function OnT2EavesEnter()
    {
        if (Quest.Get("goal_state_0") != 0 || IsDataSet("Line") || !Initialize())
            return;
        local bell = T2EavesLink(message().from, "convobj");
        if (bell)
            PlayLine(LinkDest(bell));
    }

    function OnT2EavesLeave()
    {
        if (!IsDataSet("Line") || Quest.Get("goal_state_0") != 0)
            return;

        ClearData("Line");
        ClearData("Schema");
        Sound.HaltSchema(self);
        Quest.Set("goal_state_0", 3);
        T2EavesTrace("Garrett left before hearing the key location");
    }

    function PlayLine(node)
    {
        local link = Link.GetOne("SoundDescription", node);
        if (!link)
            return;
        local schema = LinkDest(link);
        if (Object.InheritsFrom(schema, "KARRAS_SCRIPTED"))
            T2BufferSpeechSchema(schema, "KARRAS_SCRIPTED");
        SetData("Line", node);
        SetData("Schema", schema);
        if (Sound.PlaySchemaAmbient(self, schema))
            T2EavesTrace("playing " + Object.GetName(schema));
        else
        {
            ClearData("Line");
            ClearData("Schema");
            T2EavesTrace("could not play " + Object.GetName(schema));
        }
    }

    function OnSchemaDone()
    {
        if (!IsDataSet("Schema") ||
            Object.GetName(GetData("Schema")).tolower() != message().name.tolower())
            return;

        local node = GetData("Line");
        ClearData("Schema");
        T2EavesTrace("finished " + message().name);

        // The key-location line has the authored self-link.
        if (Link.AnyExist("ScriptParams", node, node) && Quest.Get("goal_state_0") == 0)
        {
            Quest.Set("goal_state_0", 1);
            Quest.Set("goal_visible_1", 1);
            local key = LinkDest(T2EavesLink(self, "keyobj"));
            if (Link.AnyExist("Contains", Object.Named("Player"), key))
                SendMessage(key, "HeardIt");
            local wax = T2EavesLink(self, "waxobject");
            if (wax)
            {
                SendMessage(LinkDest(wax), "HeardIt");
                Quest.Set("goal_visible_3", 1);
            }
            if (Quest.Get("goal_state_1") == 1)
                Quest.Set("goal_visible_2", 1);
            T2EavesTrace("key location heard");
        }

        local next = T2EavesLink(node, "convcont");
        if (next)
            PostMessage(self, "T2EavesNext", LinkDest(next));
        else
        {
            ClearData("Line");
            if (Quest.Get("goal_state_0") == 1)
                SetOneShotTimer("KeyHint", 1.0);
        }
    }

    function OnT2EavesNext()
    {
        if (IsDataSet("Line"))
            PlayLine(message().data);
    }

    function OnTimer()
    {
        if (message().name == "KeyHint")
            Sound.PlaySchemaAmbient(self, "gar0607");
    }

    function OnT2EavesWaxChanged()
    {
        local player = Object.Named("Player");
        local current = T2EavesLink(self, "waxobject");
        if (current)
            Link.Destroy(current);

        foreach (link in Link.GetAll("Contains", player))
        {
            local wax = LinkDest(link);
            if (!Object.InheritsFrom(wax, "GoodWax"))
                continue;
            local waxLink = Link.Create("ScriptParams", self, wax);
            if (waxLink)
                LinkTools.LinkSetData(waxLink, "", "waxobject");
            Quest.Set("goal_state_2", 1);
            if (Quest.Get("goal_state_0") == 1)
            {
                SendMessage(wax, "HeardIt");
                Quest.Set("goal_visible_3", 1);
            }
            if (!IsDataSet("WaxHintPlayed"))
            {
                SetData("WaxHintPlayed", true);
                Sound.PlaySchemaAmbient(self, "gar0617");
            }
            return;
        }
        Quest.Set("goal_state_2", 0);
    }

    function OnT2EavesBadKey()
    {
        if (Quest.Get("goal_state_0") == 1)
        {
            local hint = Link.GetOne("SoundDescription", message().from);
            if (hint)
                Sound.PlaySchemaAmbient(self, LinkDest(hint));
        }
    }
}

class T2EavesListeningRoom extends SqRootScript
{
    function OnPlayerRoomEnter()
    {
        PostMessage("StartingPoint", "T2EavesEnter");
    }

    function OnPlayerRoomExit()
    {
        local room = message().ToObjId;
        if (room == 0 || !T2EavesLink(room, "convroom", room))
            PostMessage("StartingPoint", "T2EavesLeave");
    }
}

class SoundGuy extends SqRootScript
{
    function OnT2EavesVariant()
    {
        local prefix = message().data.tostring();
        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local data = LinkTools.LinkGetData(link, "");
            if (data == null || data.len() <= prefix.len() ||
                data.slice(0, prefix.len()) != prefix ||
                (data[prefix.len()] >= 48 && data[prefix.len()] <= 57))
                continue;

            local schema = Object.Named(data.slice(prefix.len()));
            if (schema)
            {
                local node = LinkDest(link);
                if (!Link.AnyExist("SoundDescription", node, schema))
                    Link.Create("SoundDescription", node, schema);
                Reply(Link.AnyExist("SoundDescription", node, schema));
            }
            return;
        }
    }
}

class KeyGuy extends SqRootScript
{
    function OnT2EavesVariant()
    {
        // Original room objects containing the ten authored decoy positions.
        local returnRooms = ["Acolytes", "Barracks", "UpperCathedral", "RobotVoiceover", "EastTop",
            "WestTop", "Shack", "CenterSanct", "Closet1", "Catacombs"];
        local room = Object.Named(returnRooms[message().data.tointeger() - 1]);
        if (IsDataSet("Placed"))
        {
            // Saves from before the wax port already have a placed key.
            if (!IsDataSet("ReturnRoom"))
                SetData("ReturnRoom", room);
            Reply(true);
            return;
        }

        local replacement = T2EavesLink(self, message().data.tostring());
        if (!replacement)
            return;
        local decoy = LinkDest(replacement);
        local containing = Link.GetOne("~Contains", decoy);
        local result;
        if (containing)
        {
            local owner = LinkDest(containing);
            result = Container.Add(self, owner, Container.IsHeld(owner, decoy), 0);
        }
        else
            result = Object.Teleport(self, vector(), vector(), decoy);
        if (result < 0)
            return;

        Object.Destroy(decoy);
        SetData("Placed", true);
        SetData("ReturnRoom", room);
        SetData("CurrentRoom", room);
        Reply(true);
    }

    function OnHeardIt()
    {
        Property.SetSimple(self, "GameName", "Name_SDBoxKey");
    }

    function OnContained()
    {
        if (message().container != Object.Named("Player"))
            return;
        if (message().event == eContainsEvent.kContainAdd)
        {
            SetData("WasHeld", true);
            if (Quest.Get("goal_state_0") == 1)
            {
                OnHeardIt();
                local hint = T2EavesLink(self, "returnme");
                if (hint)
                    Sound.PlaySchemaAmbient(self, LinkDest(hint));
            }
        }
        PostMessage(self, "T2EavesCheckReturn");
    }

    function OnObjRoomTransit()
    {
        SetData("CurrentRoom", message().ToObjId);
        if (IsDataSet("WasHeld"))
            PostMessage(self, "T2EavesCheckReturn");
    }

    function OnT2EavesCheckReturn()
    {
        if (!IsDataSet("WasHeld") || !IsDataSet("ReturnRoom") || !GetData("ReturnRoom"))
            return;
        local returned = IsDataSet("CurrentRoom") && GetData("CurrentRoom") == GetData("ReturnRoom") &&
            !Link.AnyExist("Contains", Object.Named("Player"), self);
        Quest.Set("goal_state_3", returned ? 1 : 0);
    }

    function OnFrobToolEnd()
    {
        if (!message().Abort && message().DstObjId)
            PostMessage(message().DstObjId, "RealKeyFrob");
    }
}

class BadKey extends SqRootScript
{
    function OnContained()
    {
        if (message().event == eContainsEvent.kContainAdd && message().container == Object.Named("Player"))
            PostMessage("StartingPoint", "T2EavesBadKey");
    }

    function OnFrobToolEnd()
    {
        if (!message().Abort && message().DstObjId)
            PostMessage(message().DstObjId, "FakeKeyFrob");
    }
}

class PuttyKnife extends SqRootScript
{
    function OnFrobToolEnd()
    {
        if (!message().Abort && message().DstObjId)
            PostMessage(message().DstObjId, "PuttyKnifeFrob");
    }
}

class WaxCube extends SqRootScript
{
    function OnRealKeyFrob() { PressKey(message().from); }
    function OnFakeKeyFrob() { PressKey(message().from); }

    function PressKey(key)
    {
        local kind = 0;
        if (key && Object.InheritsFrom(key, "Key"))
            kind = T2EavesLink(self, "realkey", key) ? 2 : 1;

        SetData("Impression", kind);
        local combineType = kind && Property.Possessed(key, "CombineType")
            ? Property.Get(key, "CombineType") : "";
        SetData("CombineType", kind ? combineType + "wax" : "blank");
        local model = Property.Get(self, "CfgTweqModels", "Model " + kind);
        if (typeof model == "string" && model.len())
            Property.SetSimple(self, "ModelName", model);

        if (kind == 2)
        {
            Quest.Set("goal_state_1", 1);
            if (Quest.Get("goal_visible_1") == 1)
                Quest.Set("goal_visible_2", 1);
        }
        else if (kind == 1 && !IsDataSet("BadHintPlayed"))
        {
            SetData("BadHintPlayed", true);
            local hint = T2EavesLink(self, "screwed");
            if (hint)
                Sound.PlaySchemaAmbient(self, LinkDest(hint));
        }
    }

    function OnPuttyKnifeFrob()
    {
        local held = Link.GetOne("~Contains", message().from);
        if (!held)
            return;
        local owner = LinkDest(held);
        local kind = IsDataSet("Impression") ? GetData("Impression") : 0;
        local archetypes = ["JunkWax", "BadWax", "GoodWax"];
        local wax = Object.Create(archetypes[kind]);
        if (!wax)
            return;
        Property.SetSimple(wax, "CombineType", IsDataSet("CombineType") ? GetData("CombineType") : "blank");
        if (kind == 2)
        {
            local hint = T2EavesLink(self, "havewax");
            if (hint)
            {
                local hintLink = Link.Create("ScriptParams", wax, LinkDest(hint));
                if (hintLink)
                    LinkTools.LinkSetData(hintLink, "", "havewax");
            }
        }
        if (Container.Add(wax, owner, 0, 0) < 0)
            Object.Destroy(wax);
    }
}

class WaxDoll extends SqRootScript
{
    function OnHeardIt() { Property.SetSimple(self, "GameName", "Name_WaxBankKey"); }

    function OnContained()
    {
        if (message().container == Object.Named("Player"))
            PostMessage("StartingPoint", "T2EavesWaxChanged");
    }
}

class KillWax extends SqRootScript
{
    function OnContained()
    {
        if (message().event != eContainsEvent.kContainAdd && message().event != eContainsEvent.kContainRemove)
            return;
        ActReact.React("tweq_control", 1.0, self, 0, eTweqType.kTweqTypeDelete,
            message().event == eContainsEvent.kContainAdd ? eTweqDo.kTweqDoHalt : eTweqDo.kTweqDoActivate);
    }
}
