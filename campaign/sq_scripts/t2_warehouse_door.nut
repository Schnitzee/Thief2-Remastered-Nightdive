class T2WarehouseDoorDisplay extends SqRootScript
{
    function OnSim()
    {
        if (message().starting && Door.GetDoorState(self) == eDoorStatus.kDoorClosed)
            ShowPanels();
    }

    function OnDoorClose() { ShowPanels(); }
    function OnDoorOpening() { HidePanels(); }
    function OnEndScript() { HidePanels(); }

    function ShowPanels()
    {
        local center = Object.Position(self);
        local facing = Object.Facing(self);
        local model = Property.Get(self, "ModelName");
        // Bay 0457 faces along the world X axis. These markers only render
        // the panels. The original door handles collision and movement.
        foreach (side, offset in { Outside = -0.25, Inside = 0.25 })
        {
            if (IsDataSet(side) && Object.Exists(GetData(side)))
                continue;
            local panel = Object.Create("Marker");
            if (!panel)
                continue;
            Property.SetSimple(panel, "ModelName", model);
            Property.SetSimple(panel, "RenderType", 0);
            Object.Teleport(panel, center + vector(offset, 0, 0), facing);
            Property.SetSimple(panel, "HasRefs", true);
            SetData(side, panel);
        }
    }

    function HidePanels()
    {
        foreach (side in ["Outside", "Inside"])
        {
            if (!IsDataSet(side))
                continue;
            local panel = GetData(side);
            ClearData(side);
            if (Object.Exists(panel))
                Object.Destroy(panel);
        }
    }
}
