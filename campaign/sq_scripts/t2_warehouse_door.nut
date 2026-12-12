class T2WarehouseDoorDisplay extends SqRootScript
{
    function OnBeginScript()
    {
        // Quickload starts the script without sending a new Sim-start message.
        SetOneShotTimer("SyncPanels", 0.1);
    }

    function OnTimer()
    {
        if (message().name != "SyncPanels")
            return;
        if (Door.GetDoorState(self) == eDoorStatus.kDoorClosed)
            ShowPanels();
        else
            HidePanels();
    }

    function OnDoorClose() { ShowPanels(); }
    function OnDoorOpening() { HidePanels(); }
    function OnEndScript() { HidePanels(); }

    function ShowPanels()
    {
        local center = Object.Position(self);
        local facing = Object.Facing(self);
        local model = Property.Get(self, "ModelName");
        // The model's face normal is along its local Y axis. Place each
        // render-only marker just past the closed door's half-foot depth.
        local yaw = facing.z * 0.0174532925199433;
        local normal = vector(-sin(yaw), cos(yaw), 0);
        foreach (side, offset in { Outside = 0.55, Inside = -0.55 })
        {
            if (IsDataSet(side) && Object.Exists(GetData(side)))
                Object.Destroy(GetData(side));
            ClearData(side);
            local panel = Object.BeginCreate("Marker");
            if (!panel)
                continue;
            Property.SetSimple(panel, "ModelName", model);
            Property.SetSimple(panel, "RenderType", 0);
            Object.Teleport(panel, center + normal * offset, facing);
            Property.SetSimple(panel, "HasRefs", true);
            Object.EndCreate(panel);
            SetData(side, panel);
        }
        if (Engine.ConfigIsDefined("t2compat_trace") && IsDataSet("Outside") && IsDataSet("Inside"))
            print("[T2Compat] closed warehouse door " + self + " panels=" + GetData("Outside") + "/" + GetData("Inside"));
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
