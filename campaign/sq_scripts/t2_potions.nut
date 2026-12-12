class T2TimedPotionPickup extends SqRootScript
{
    effect = null;

    function OnFrobInvEnd()
    {
        local player = message().Frobber;
        if (message().Abort || player != Object.Named("Player"))
            return;

        local duration = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 8600;
        SendMessage(player, "T2StartPotion", effect, duration >= 1000 ? duration : 1000);
    }
}

class InvisiPotion extends T2TimedPotionPickup { effect = "Invisibility"; }
class LoGravPotion extends T2TimedPotionPickup { effect = "Slowfall"; }

class T2PotionEffects extends SqRootScript
{
    function OnBeginScript()
    {
        if (self == Object.Named("Player"))
            SetOneShotTimer("RestoreSlowfall", 0.1);
    }

    function OnEndScript()
    {
        if (IsDataSet("Slowfall"))
            DrkInv.RemoveSpeedControl("LoGrav");
    }

    function OnT2StartPotion()
    {
        local effect = message().data;
        local duration = message().data2;
        if (self != Object.Named("Player") || (effect != "Invisibility" && effect != "Slowfall"))
            return;

        if (IsDataSet(effect))
            KillTimer(GetData(effect));

        if (effect == "Invisibility")
        {
            Object.AddMetaProperty(self, "M-Invisible");
            Property.SetSimple(self, "Invisible", -1);
            Property.Set(self, "AI_Visibility", "Last update time", message().time + duration);
            T2ClearVisibility(self);
        }
        else
        {
            if (!IsDataSet("OriginalGravity"))
                SetData("OriginalGravity", Physics.GetGravity(self));
            ApplySlowfall();
            local velocity = vector();
            Physics.GetVelocity(self, velocity);
            Physics.SetVelocity(self, vector(velocity.x, velocity.y, velocity.z * 0.5));
        }

        SetData(effect, SetOneShotTimer("PotionWarning", duration / 1000.0, effect));
    }

    function ApplySlowfall()
    {
        Physics.SetGravity(self, 0.5);
        DrkInv.AddSpeedControl("LoGrav", 0.5, 1.0);
    }

    function OnTimer()
    {
        switch (message().name)
        {
            case "RestoreSlowfall":
                if (IsDataSet("Slowfall"))
                    ApplySlowfall();
                break;
            case "PotionWarning":
                Sound.PlaySchemaAmbient(self, "potion_deact");
                local effect = message().data;
                SetData(effect, SetOneShotTimer("PotionExpired", 1.0, effect));
                break;
            case "PotionExpired":
                StopEffect(message().data);
                break;
        }
    }

    function StopEffect(effect)
    {
        if (!IsDataSet(effect))
            return;
        ClearData(effect);

        if (effect == "Invisibility")
        {
            Property.SetSimple(self, "Invisible", 0);
            Object.RemoveMetaProperty(self, "M-Invisible");
            Property.Set(self, "AI_Visibility", "Last update time", message().time);
            SendMessage(self, "Visible");
        }
        else
        {
            Physics.SetGravity(self, GetData("OriginalGravity"));
            DrkInv.RemoveSpeedControl("LoGrav");
            ClearData("OriginalGravity");
        }
    }
}

class Invisible extends SqRootScript
{
    function OnInvisible() { T2ClearVisibility(self); }
}

function T2ClearVisibility(player)
{
    foreach (field in ["Level", "Light rating", "Movement rating", "Exposure rating"])
        Property.Set(player, "AI_Visibility", field, 0);

    local attacks = [];
    foreach (link in Link.GetAll("~AIAttack", player))
        attacks.append(link);
    foreach (link in attacks)
        Link.Destroy(link);
}
