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

    function OnEnter()
    {
        local item = message().data;
        local slot = message().data2;
        if (item <= 0 || (slot != 1 && slot != 2))
            return;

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
        local input = InputKey(item, message().data2);
        if (input != null && Input(input) == item)
            ClearData(input);
    }

    function OnTurnOn() { Process(); }

    function InputKey(item, slot) { return "Slot" + slot; }

    function Input(key) { return IsDataSet(key) ? GetData(key) : 0; }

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

        if (product == "FlashBomb")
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

    function InputKey(item, slot)
    {
        return Ingredient(item, ["HIPStage0", "FluxSpheroid", "BantamNode"]);
    }

    function Process()
    {
        if (Input("HIPStage0"))
            Make("HIPStage1", ["HIPStage0"]);
        else if (Input("FluxSpheroid") && Input("BantamNode"))
            Make("CameraGrenade", ["FluxSpheroid", "BantamNode"]);
    }
}
