// Masks uses the shared miss12 library for the original Cultivator discovery.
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
