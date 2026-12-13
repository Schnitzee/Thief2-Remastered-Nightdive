// The original receptrons decide whether a hit reaches the flame.
class T2ExtinguishSync extends SqRootScript
{
    function OnWaterStimStimulus() { PostMessage(self, "T2CheckDoused"); }
    function OnKOGasStimulus() { PostMessage(self, "T2CheckDoused"); }

    function OnT2CheckDoused()
    {
        // Some hits play the native extinguish sound without changing the
        // animated light. Use the native off path only if the hit left it lit.
        if (Light.GetMode(self) != 5)
            SendMessage(self, "TurnOff");
    }
}

// An unlit gas lamp is frobbable so an investigating guard can relight it.
class T2GasLight extends T2ExtinguishSync
{
    function OnBeginScript() { UpdateFrob(); }

    function OnSim()
    {
        if (message().starting)
            UpdateFrob();
    }

    function OnTurnOn() { UpdateFrob(); }
    function OnTurnOff() { UpdateFrob(); }
    function OnToggle() { UpdateFrob(); }
    function OnWaterStimStimulus() { base.OnWaterStimStimulus(); UpdateFrob(); }
    function OnKOGasStimulus() { base.OnKOGasStimulus(); UpdateFrob(); }
    function OnFireStimStimulus() { UpdateFrob(); }

    function OnFrobWorldEnd()
    {
        if (!message().Abort && Light.GetMode(self) == 5)
            PostMessage(self, "TurnOn");
    }

    function UpdateFrob()
    {
        // Let the native script finish changing the model and light first.
        PostMessage(self, "T2UpdateGasFrob");
    }

    function OnT2UpdateGasFrob()
    {
        if (Light.GetMode(self) == 5)
            Object.RemoveMetaProperty(self, "FrobInert");
        else if (!Object.HasMetaProperty(self, "FrobInert"))
            Object.AddMetaProperty(self, "FrobInert");
    }
}

class T2GasFlame extends SqRootScript
{
    function OnBeginScript()
    {
        Property.Set(self, "ParticleGroup", "Particle Render Type", 6);
        Property.Set(self, "ParticleGroup", "bitmap name", "ND-flameprt");
        Property.Set(self, "ParticleGroup", "bm-disk flags", 34);
        Property.Set(self, "ParticleGroup", "bm-disk rgb", "196, 213, 255");
    }
}
