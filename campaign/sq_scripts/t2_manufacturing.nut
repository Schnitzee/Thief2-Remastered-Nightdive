// All original conveyors are horizontal. Their velocity is authored in belt
// coordinates, with X pointing along the length of the belt.
class ConveyorBelt extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, 2); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, 2); }

    function OnPhysContactCreate()
    {
        local item = message().contactObj;
        if (item <= 0 || !Physics.HasPhysics(item) || !Property.Possessed(self, "ConveyorVel"))
            return;

        local speed = Property.Get(self, "ConveyorVel");
        local yaw = Object.Facing(self).z * 0.0174532925199433;
        local sine = sin(yaw);
        local cosine = cos(yaw);
        local velocity = vector(speed.x * cosine - speed.y * sine,
                                speed.x * sine + speed.y * cosine, speed.z);
        if (item == Object.Named("Player"))
            Property.SetSimple(item, "ConveyorVel", velocity);
        else
            Physics.ControlVelocity(item, velocity);
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] conveyor " + self + " carrying " + item + " velocity=" + velocity);
    }

    function OnPhysContactDestroy()
    {
        local item = message().contactObj;
        if (item <= 0 || !Object.Exists(item))
            return;
        if (item == Object.Named("Player"))
            Property.Remove(item, "ConveyorVel");
        else if (Physics.HasPhysics(item))
            Physics.StopControlVelocity(item);
    }
}

// Reconnect the authored cauldron stimulus while an object touches it.
class PhysARContact extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, ePhysScriptMsgType.kContactMsg); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, ePhysScriptMsgType.kContactMsg); }

    function OnPhysContactCreate()
    {
        local target = message().contactObj;
        if (target > 0)
            ActReact.BeginContact(self, target);
    }

    function OnPhysContactDestroy()
    {
        local target = message().contactObj;
        if (target > 0)
            ActReact.EndContact(self, target);
    }
}

// The stock contacts and ScriptParams links identify the machine and input number.
class MachineSlot extends SqRootScript
{
    function OnBeginScript() { Physics.SubscribeMsg(self, 2); }
    function OnEndScript() { Physics.UnsubscribeMsg(self, 2); }
    function OnPhysContactCreate() { ForwardContact("Enter"); }
    function OnPhysContactDestroy() { ForwardContact("Exit"); }

    function ForwardContact(event)
    {
        local item = message().contactObj;
        if (item <= 0)
            return;

        foreach (link in Link.GetAll("ScriptParams", self))
        {
            local slot = LinkTools.LinkGetData(link, "");
            if (slot == "1" || slot == "2")
                PostMessage(LinkDest(link), event, item, slot.tointeger());
        }
    }
}

class TransmogrifyMachine extends SqRootScript
{
    autoProcess = false;
    rejectOutput = 1;
    stockedIngredients = [];

    function OnEnter()
    {
        local item = message().data;
        local slot = message().data2;
        if (item <= 0 || !Object.Exists(item) || (slot != 1 && slot != 2))
            return;

        local ingredient = Ingredient(item, stockedIngredients);
        if (ingredient != null)
        {
            if (Input(ingredient) == item)
                ClearData(ingredient);
            SetData(ingredient + "Stock", Stock(ingredient) + 1);
            Object.Destroy(item);
            if (autoProcess)
                Process();
            return;
        }
        local input = InputKey(item, slot);
        if (input == null)
            Eject(item, rejectOutput);
        else if (Input(input) != item)
        {
            SetData(input, item);
            if (autoProcess)
                Process();
        }
    }

    function OnExit()
    {
        local item = message().data;
        // Older saves can still have a loose ingredient recorded under its type.
        local input = Ingredient(item, stockedIngredients);
        if (input == null)
            input = InputKey(item, message().data2);
        if (input != null && Input(input) == item)
            ClearData(input);
    }

    function OnTurnOn() { Process(); }

    function InputKey(item, slot) { return "Slot" + slot; }

    function Input(key)
    {
        local item = IsDataSet(key) ? GetData(key) : 0;
        return item && Object.Exists(item) ? item : 0;
    }

    function Stock(kind)
    {
        local stock = kind + "Stock";
        return IsDataSet(stock) ? GetData(stock) : 0;
    }

    function HasStock(kind) { return Stock(kind) > 0 || IsKind(Input(kind), kind); }

    function MakeFromStock(product, ingredients, secret = null)
    {
        if (!Make(product, [], secret))
            return;
        foreach (kind in ingredients)
        {
            local count = Stock(kind);
            if (count > 0)
                SetData(kind + "Stock", count - 1);
            else
                Consume([kind]);
        }
    }

    function Ingredient(item, kinds)
    {
        foreach (kind in kinds)
            if (IsKind(item, kind))
                return kind;
        return null;
    }

    function IsKind(item, kind)
    {
        return item > 0 && Object.Exists(item) && Object.InheritsFrom(item, kind);
    }

    function Output(slot)
    {
        local marker = slot.tostring();
        foreach (link in Link.GetAll("ScriptParams", self))
            if (LinkTools.LinkGetData(link, "") == marker)
                return LinkDest(link);
        return 0;
    }

    function MoveToOutput(item, output)
    {
        Object.Teleport(item, vector(), vector(), output);
        if (Physics.HasPhysics(item))
            Physics.SetVelocity(item, vector(0, 0, 0.1));
    }

    function Eject(item, slot, key = null)
    {
        if (!item || !Object.Exists(item))
            return;
        local output = Output(slot);
        if (!output)
            return;

        if (key != null)
            ClearData(key);
        MoveToOutput(item, output);
    }

    function Make(product, inputs, secret = null)
    {
        local recipe = Object.Named(product);
        local output = Output(1);
        if (!recipe || !output)
            return false;

        local result = Object.Create(recipe);
        if (!result)
            return false;

        if (product == "Flashbomb")
            Property.Remove(result, "PhysType");
        MoveToOutput(result, output);
        Consume(inputs);
        if (secret != null)
        {
            local trap = Object.Named(secret);
            if (trap)
                PostMessage(trap, "TurnOn");
        }
        if (Engine.ConfigIsDefined("t2compat_trace"))
            print("[T2Compat miss16] manufacture " + self + " " + product + " object=" + result + " output=" + output);
        return true;
    }

    function Consume(inputs)
    {
        foreach (key in inputs)
        {
            local item = Input(key);
            ClearData(key);
            if (item && Object.Exists(item))
                Object.Destroy(item);
        }
    }

    function Process() {}
}

class BellowingMachine extends TransmogrifyMachine
{
    autoProcess = true;
    stockedIngredients = ["FluxSpheroid", "BantamNode"];

    function InputKey(item, slot)
    {
        return IsKind(item, "HIPStage0") ? "HIPStage0" : null;
    }

    function Process()
    {
        if (Input("HIPStage0"))
            Make("HIPStage1", ["HIPStage0"]);
        else if (HasStock("FluxSpheroid") && HasStock("BantamNode"))
            MakeFromStock("CameraGrenade", ["FluxSpheroid", "BantamNode"]);
    }
}

class LinkingMachine extends TransmogrifyMachine
{
    stockedIngredients = ["InvGauge", "BantamNode"];

    function InputKey(item, slot) { return null; }

    function Process()
    {
        if (HasStock("InvGauge") && HasStock("BantamNode"))
            MakeFromStock("RegRound", ["InvGauge", "BantamNode"]);
    }
}

class RollingMachine extends TransmogrifyMachine
{
    function Process()
    {
        local first = Input("Slot1");
        local second = Input("Slot2");
        if (!first)
            return;

        local inputs = ["Slot1", "Slot2"];
        if (IsKind(second, "PlateO'Metal"))
        {
            if (IsKind(first, "HIPStage1"))
            {
                Make("HIPStage2", inputs);
                return;
            }
            if (IsKind(first, "FlareMixture"))
            {
                Make("Flare", inputs);
                return;
            }
            if (IsKind(first, "CombatBotBoiler"))
            {
                local boilers = (IsDataSet("Boilers") ? GetData("Boilers") : 0) + 1;
                if (boilers == 5)
                {
                    if (Make("QuoteList", inputs))
                        ClearData("Boilers");
                }
                else
                {
                    Consume(inputs);
                    SetData("Boilers", boilers);
                }
                return;
            }
        }
        Eject(first, 1, "Slot1");
    }
}

class SealingMachine extends TransmogrifyMachine
{
    function Process()
    {
        local first = Input("Slot1");
        local second = Input("Slot2");
        local inputs = ["Slot1", "Slot2"];
        if (Pair(first, second, "MineBulb", "PlateO'Metal"))
            Make("Mine", inputs);
        else if (Pair(first, second, "HIPStage2", "RegRound"))
            Make("HIPStage3", inputs);
        else if (IsKind(first, "MineBulb") && IsKind(second, "BantamNode"))
            Make("ExplosiveCharge", inputs, "ManufactureSecret3");
        else
        {
            Eject(first, 1, "Slot1");
            Eject(second, 2, "Slot2");
        }
    }

    function Pair(first, second, kindA, kindB)
    {
        return (IsKind(first, kindA) && IsKind(second, kindB)) ||
            (IsKind(first, kindB) && IsKind(second, kindA));
    }
}

class FusingMachine extends TransmogrifyMachine
{
    rejectOutput = 2;
    stockedIngredients = ["AcidMixture", "WireSpool", "PlateO'Metal", "FluxSpheroid"];

    function InputKey(item, slot)
    {
        return IsKind(item, "HIPStage3") ? "HIPStage3" : null;
    }

    function Process()
    {
        if (Input("HIPStage3"))
        {
            if (Make("HomingIntact", ["HIPStage3"]))
                Quest.Set("goal_state_1", 1);
        }
        else if (HasStock("AcidMixture") && HasStock("WireSpool"))
            MakeFromStock("FluxSpheroid", ["AcidMixture", "WireSpool"]);
        else if (HasStock("PlateO'Metal") && HasStock("FluxSpheroid"))
            MakeFromStock("Flashbomb", ["PlateO'Metal", "FluxSpheroid"], "ManufactureSecret2");
    }
}

class AmalgMachine extends TransmogrifyMachine
{
    stockedIngredients = ["IronChassis", "QuickLimeMixture", "AcidMixture", "FlareMixture"];

    function InputKey(item, slot) { return null; }

    function Process()
    {
        if (HasStock("IronChassis") && HasStock("QuickLimeMixture"))
            MakeFromStock("MineBulb", ["IronChassis", "QuickLimeMixture"]);
        else if (HasStock("QuickLimeMixture") && HasStock("AcidMixture"))
            MakeFromStock("FlareMixture", ["QuickLimeMixture", "AcidMixture"]);
        else if (HasStock("IronChassis") && HasStock("FlareMixture"))
            MakeFromStock("FlashMine", ["IronChassis", "FlareMixture"], "ManufactureSecret1");
    }
}

class RenewableResource extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && !IsDataSet("RefillTimer"))
            ScheduleRefill();
    }

    function ScheduleRefill()
    {
        local seconds = Property.Possessed(self, "ScriptTiming") ? Property.Get(self, "ScriptTiming") : 180;
        SetData("RefillTimer", SetOneShotTimer("Refill", seconds.tofloat()));
    }

    function OnTimer()
    {
        if (message().name != "Refill")
            return;

        ScheduleRefill();
        local source = Link.GetOne("ScriptParams", self);
        if (!source || Link.AnyExist("~ControlDevice", self))
            return;

        local limit = LinkTools.LinkGetData(source, "");
        if (typeof limit != "string" || limit == "" || limit.tointeger() <= 0)
            return;

        local ingredient = LinkDest(source);
        local player = Object.Named("Player");
        if (player && CountHeld(player, ingredient) < limit.tointeger())
            IssueItem(ingredient);
    }

    function OnTurnOn()
    {
        local issued = Link.GetOne("~ControlDevice", self, message().from);
        if (issued)
            Link.Destroy(issued);
    }

    function CountHeld(player, ingredient)
    {
        // Crystal pickups become these arrow archetypes in Garrett's inventory.
        local crystals = {
            WaterCrystal = "water", EarthCrystal = "EarthArrow",
            AirCrystal = "GasArrow", FireCrystal = "firearr"
        };
        local name = Object.GetName(ingredient);
        local arrow = name in crystals ? Object.Named(crystals[name]) : 0;
        local count = 0;
        foreach (link in Link.GetAll("Contains", player))
        {
            local item = LinkDest(link);
            if (Object.InheritsFrom(item, ingredient) || (arrow && Object.InheritsFrom(item, arrow)))
                count += Property.Possessed(item, "StackCount") ? Property.Get(item, "StackCount") : 1;
        }
        return count;
    }

    function IssueItem(ingredient)
    {
        local item = Object.BeginCreate(ingredient);
        if (!item)
            return;

        for (local index = 0; index < 4; ++index)
        {
            local field = "Script " + index;
            local script = Property.Get(item, "Scripts", field);
            if (typeof script != "string" || script == "")
            {
                Property.Set(item, "Scripts", field, "TrigWorldFrob");
                break;
            }
        }
        Property.Remove(item, "PhysInitVel");
        Property.Remove(item, "PhysType");
        Object.Teleport(item, vector(), vector(), self);
        Link.Create("ControlDevice", item, self);
        Object.EndCreate(item);
    }
}
