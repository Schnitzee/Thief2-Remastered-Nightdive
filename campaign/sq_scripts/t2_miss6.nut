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
    function OnSim()
    {
        if (message().starting && self == Object.Named("StartingPoint"))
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
            debugVariant.tointeger() >= 1 && debugVariant.tointeger() <= 10)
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
        if (IsDataSet("Placed"))
        {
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
        Reply(true);
    }

    function OnHeardIt()
    {
        Property.SetSimple(self, "GameName", "Name_SDBoxKey");
    }

    function OnContained()
    {
        if (message().event == eContainsEvent.kContainAdd &&
            message().container == Object.Named("Player") && Quest.Get("goal_state_0") == 1)
            OnHeardIt();
    }

    function OnFrobToolEnd()
    {
        if (!message().Abort && message().DstObjId)
            PostMessage(message().DstObjId, "RealKeyFrob");
    }
}
