// The original discovery conversation sends this message to its guard actor.
class OhMyGod extends SqRootScript
{
    function OnOhMyGod()
    {
        Quest.Set("goal_state_1", 2);
        Quest.Set("goal_visible_2", 1);
    }
}
