// The original mission asks the loadout purse to take the previous loot total.
class LastMissionLoot extends SqRootScript
{
    function OnDifficulty()
    {
        local total = Quest.Get("total_loot");
        if (total == 0)
        {
            Object.Destroy(self);
            return;
        }

        if (!Property.Possessed(self, "Loot"))
            Property.Add(self, "Loot");
        Property.Set(self, "Loot", "Gold", total);
        Property.Set(self, "Loot", "Gems", 0);
        Property.Set(self, "Loot", "Art", 0);
    }
}

// The original starting-point scripts share the CarryInv campaign variables.
class PlayerTally extends SqRootScript
{
    function OnSim()
    {
        if (message().starting)
            return;

        local player = Object.Named("Player");
        if (!player)
            player = self;
        local counts = {};
        foreach (link in Link.GetAll("Contains", player))
        {
            local item = LinkDest(link);
            if (!Property.Possessed(item, "CombineType"))
                continue;

            local kind = Property.Get(item, "CombineType");
            if (kind == "")
                continue;
            local count = Property.Possessed(item, "StackCount") ? Property.Get(item, "StackCount") : 1;
            counts[kind] <- (kind in counts ? counts[kind] : 0) + count;
        }
        foreach (kind, count in counts)
            Quest.Set("CarryInv" + kind, count, eQuestDataType.kQuestDataCampaign);
    }
}

class Loadup extends SqRootScript
{
    function OnSim()
    {
        if (!message().starting)
            return;

        local player = Object.Named("Player");
        if (!player)
            return;

        foreach (name in [
            "SpeedPotion", "AirPotion", "HealingPotion", "InvisiPotion", "SlowFallPotion",
            "Flare", "broadhead", "water", "firearr", "noise", "EarthArrow", "GasArrow", "RopeArrow",
            "Flashbomb", "Mine", "GasMine", "FlashMine", "ExplosiveCharge", "CameraGrenade", "FrogEgg"
        ])
        {
            local archetype = Object.Named(name);
            if (!archetype || !Property.Possessed(archetype, "CombineType"))
                continue;

            local variable = "CarryInv" + Property.Get(archetype, "CombineType");
            local count = Quest.Get(variable);
            if (count <= 0)
                continue;

            local item = Object.Create(archetype);
            if (!item)
                continue;
            if (Property.Possessed(archetype, "StackCount"))
                Property.SetSimple(item, "StackCount", count);
            if (Container.Add(item, player, 0, 1) < 0)
                Object.Destroy(item);
            else
                Quest.Set(variable, 0, eQuestDataType.kQuestDataCampaign);
        }
    }
}
