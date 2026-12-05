// The matching Thief II metaproperty suppresses AI alert broadcasts on death.
class NoPingBack extends SqRootScript
{
    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead)
            Object.AddMetaProperty(self, "NoPingBack");
    }
}

class CleanUpAttack extends SqRootScript
{
    function OnAIModeChange()
    {
        if (message().mode == eAIMode.kAIM_Dead)
            SendMessage(self, "AbortAttack");
    }
}

class SlayHaltSpeech extends SqRootScript
{
    function OnSlain()
    {
        Sound.HaltSpeech(self);
    }
}
