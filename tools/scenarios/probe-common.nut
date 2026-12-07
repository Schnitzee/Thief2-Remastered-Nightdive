// Include only in a temporary diagnostic payload.
function T2TestEvent(scenario, step, evidence = "")
{
    print("[T2TEST " + scenario + "] " + step + (evidence.len() ? " " + evidence : ""));
}

function T2TestGoal(number)
{
    return Quest.Get("goal_state_" + number);
}

function T2TestHeld(container, item)
{
    return Link.AnyExist("Contains", container, item);
}
