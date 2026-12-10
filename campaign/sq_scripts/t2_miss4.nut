// Framed's native victory script still decides when to end the mission.
class T2FramedCasualties extends SqRootScript
{
    function OnBeginScript() { Quest.SubscribeMsg(self, "DrSKnockout"); }
    function OnEndScript() { Quest.UnsubscribeMsg(self, "DrSKnockout"); }

    function OnSim()
    {
        if (message().starting)
            CheckLimits();
    }

    function OnQuestChange() { CheckLimits(); }

    function OnMessage()
    {
        local event = message();
        if (event.message != "J'Accuse" || !event.from ||
            Object.HasMetaProperty(event.from, "M-WasKnockedOut"))
            return;

        local kills = IsDataSet("Kills") ? GetData("Kills") : 0;
        SetData("Kills", kills + 1);
        CheckLimits();
    }

    function CheckLimits()
    {
        local casualties = Quest.Get("DrSKnockout") + (IsDataSet("Kills") ? GetData("Kills") : 0);
        local difficulty = Quest.Get("difficulty");
        local goal = difficulty + 1;
        local state = "goal_state_" + goal;
        if (Quest.Get("goal_visible_" + goal) && Quest.Get(state) == 0 &&
            casualties > Quest.Get("casualty_limit_" + difficulty))
            Quest.Set(state, 3);
    }
}
