SOGTime = SOGTime or {}
local primary = SOGTime.Theme.Primary or Color(0, 183, 255)
local dark = SOGTime.Theme.Dark or Color(10, 16, 24)
local textColor = SOGTime.Theme.Text or color_white

local cachedTotals = {
    total = 0,
    session = 0,
    online = {},
    isAdmin = false
}

local function createLabel(parent, text, size)
    local lbl = parent:Add("DLabel")
    lbl:SetFont("Trebuchet24")
    lbl:SetText(text)
    lbl:SetTextColor(textColor)
    lbl:SizeToContents()
    lbl:SetContentAlignment(4)
    lbl:SetTextInset(8, 0)
    lbl:SetTall(30)
    lbl:SetExpensiveShadow(1, color_black)
    if size then
        lbl:SetFont(size)
    end
    return lbl
end

local function paintFrame(self, w, h)
    surface.SetDrawColor(dark)
    surface.DrawRect(0, 0, w, h)

    surface.SetDrawColor(primary)
    surface.DrawOutlinedRect(0, 0, w, h, 2)
    surface.DrawRect(0, 0, w, 32)

    draw.SimpleText("SOG TIME", "Trebuchet24", 12, 6, textColor, TEXT_ALIGN_LEFT)
end

local function paintPanel(self, w, h)
    surface.SetDrawColor(Color(20, 30, 44))
    surface.DrawRect(0, 0, w, h)
    surface.SetDrawColor(primary)
    surface.DrawOutlinedRect(0, 0, w, h, 1)
end

local function openMenu()
    local frame = vgui.Create("DFrame")
    frame:SetSize(720, 420)
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(true)
    frame.Paint = paintFrame
    frame:MakePopup()

    local propertySheet = vgui.Create("DPropertySheet", frame)
    propertySheet:Dock(FILL)
    propertySheet:SetFadeTime(0)
    propertySheet.Paint = function(self, w, h)
        surface.SetDrawColor(dark)
        surface.DrawRect(0, 0, w, h)
    end

    local function addTabPanel(name)
        local panel = vgui.Create("DPanel", propertySheet)
        panel:Dock(FILL)
        panel.Paint = paintPanel
        local sheet = propertySheet:AddSheet(name, panel, nil, false, false)
        return panel, sheet
    end

    -- Player view
    local myPanel = addTabPanel("My Time")

    local totalLabel = createLabel(myPanel, "Total Time: ...")
    totalLabel:Dock(TOP)
    totalLabel:SetTall(32)

    local sessionLabel = createLabel(myPanel, "Current Session: ...")
    sessionLabel:Dock(TOP)
    sessionLabel:SetTall(32)

    local onlineList = vgui.Create("DListView", myPanel)
    onlineList:Dock(FILL)
    onlineList:AddColumn("Online Player")
    onlineList:AddColumn("SteamID64")
    onlineList:AddColumn("Total Time")
    onlineList:SetHeaderHeight(26)

    local adminPanel
    local adminSheet
    if cachedTotals.isAdmin then
        adminPanel, adminSheet = addTabPanel("Admin")
        _G.SOGTimeAdminPanel = adminPanel

        local search = vgui.Create("DTextEntry", adminPanel)
        search:Dock(TOP)
        search:SetTall(28)
        search:SetPlaceholderText("Enter SteamID or SteamID64 and press Lookup")

        local onlineSelect = vgui.Create("DComboBox", adminPanel)
        onlineSelect:Dock(TOP)
        onlineSelect:SetTall(28)
        onlineSelect:SetSortItems(false)
        onlineSelect:SetValue("Select online player...")
        onlineSelect:SetTextColor(textColor)

        local lookupButton = vgui.Create("DButton", adminPanel)
        lookupButton:Dock(TOP)
        lookupButton:SetTall(28)
        lookupButton:SetText("Lookup")
        lookupButton:SetTextColor(textColor)
        lookupButton.Paint = function(self, w, h)
            surface.SetDrawColor(primary)
            surface.DrawRect(0, 0, w, h)
        end

        local resultLabel = createLabel(adminPanel, "No player selected yet.")
        resultLabel:Dock(TOP)

        local slider = vgui.Create("DNumSlider", adminPanel)
        slider:Dock(TOP)
        slider:SetText("Set Total Seconds")
        slider:SetMinMax(0, 315360000)
        slider:SetDecimals(0)
        slider:SetValue(0)
        slider.Label:SetTextColor(textColor)
        slider:SetTall(50)
        slider.PerformLayout = function(self)
            self.Label:SetTextColor(textColor)
        end

        local setButton = vgui.Create("DButton", adminPanel)
        setButton:Dock(TOP)
        setButton:SetTall(28)
        setButton:SetText("Update Time")
        setButton:SetTextColor(textColor)
        setButton.Paint = function(self, w, h)
            surface.SetDrawColor(primary)
            surface.DrawRect(0, 0, w, h)
        end
        setButton:SetEnabled(false)

        lookupButton.DoClick = function()
            net.Start("SOGTime_AdminLookup")
                net.WriteString(search:GetText())
            net.SendToServer()
        end

        local onlineButton = vgui.Create("DButton", adminPanel)
        onlineButton:Dock(TOP)
        onlineButton:SetTall(28)
        onlineButton:SetText("Use Online Selection")
        onlineButton:SetTextColor(textColor)
        onlineButton.Paint = function(self, w, h)
            surface.SetDrawColor(primary)
            surface.DrawRect(0, 0, w, h)
        end
        onlineButton.DoClick = function()
            if not onlineSelect.SelectedSteam64 then return end
            net.Start("SOGTime_AdminLookup")
                net.WriteString(onlineSelect.SelectedSteam64)
            net.SendToServer()
        end

        onlineSelect.OnSelect = function(self, _, _, data)
            self.SelectedSteam64 = data
        end

        setButton.DoClick = function()
            local steam64 = setButton.TargetSteam64
            if not steam64 then return end
            net.Start("SOGTime_AdminSet")
                net.WriteString(steam64)
                net.WriteUInt(math.floor(slider:GetValue()), 32)
            net.SendToServer()
        end

        adminPanel.ResultLabel = resultLabel
        adminPanel.Slider = slider
        adminPanel.SetButton = setButton
        adminPanel.OnlineSelect = onlineSelect
    end

    frame.MyPanel = myPanel
    frame.TotalLabel = totalLabel
    frame.SessionLabel = sessionLabel
    frame.OnlineList = onlineList
    frame.AdminPanel = adminPanel
    frame.PropertySheet = propertySheet
    frame.AdminSheet = adminSheet

    frame.UpdateData = function(self, data)
        cachedTotals = data
        self.TotalLabel:SetText("Total Time: " .. SOGTime.FormatDuration(data.total))
        self.SessionLabel:SetText("Current Session: " .. SOGTime.FormatDuration(data.session))

        self.OnlineList:Clear()
        for _, entry in ipairs(data.online or {}) do
            self.OnlineList:AddLine(entry.name or "Unknown", entry.steam64 or "", SOGTime.FormatDuration(entry.total or 0))
        end

        if self.AdminPanel and IsValid(self.AdminPanel.OnlineSelect) then
            local combo = self.AdminPanel.OnlineSelect
            combo:Clear()
            combo:SetValue("Select online player...")
            combo.SelectedSteam64 = nil

            for _, entry in ipairs(data.online or {}) do
                combo:AddChoice(string.format("%s (%s)", entry.name or "Unknown", entry.steam64 or ""), entry.steam64)
            end
        end
    end

    frame:UpdateData(cachedTotals)

    frame.OnRemove = function()
        _G.SOGTimeAdminPanel = nil
    end

    onlineList.DoDoubleClick = function(_, _, line)
        if not cachedTotals.isAdmin then return end
        local steam64 = line:GetColumnText(2)
        if not steam64 or steam64 == "" then return end

        if frame.AdminSheet and frame.AdminSheet.Tab then
            frame.PropertySheet:SetActiveTab(frame.AdminSheet.Tab)
        end

        net.Start("SOGTime_AdminLookup")
            net.WriteString(steam64)
        net.SendToServer()
    end
end

concommand.Add("sogtime_open", function()
    net.Start("SOGTime_OpenMenu")
    net.SendToServer()
end)

hook.Add("OnPlayerChat", "SOGTime_ChatCommand", function(_, text)
    text = string.lower(text or "")
    for _, cmd in ipairs(SOGTime.Config.ChatCommands) do
        if text == string.lower(cmd) then
            net.Start("SOGTime_OpenMenu")
            net.SendToServer()
            return true
        end
    end
end)

net.Receive("SOGTime_SendData", function()
    cachedTotals.total = net.ReadUInt(32)
    cachedTotals.session = net.ReadUInt(32)
    cachedTotals.isAdmin = net.ReadBool()

    cachedTotals.online = {}
    local count = net.ReadUInt(8)
    for _ = 1, count do
        local name = net.ReadString()
        local steam64 = net.ReadString()
        local total = net.ReadUInt(32)
        table.insert(cachedTotals.online, {
            name = name,
            steam64 = steam64,
            total = total
        })
    end

    openMenu()
end)

net.Receive("SOGTime_AdminLookupResult", function()
    local success = net.ReadBool()
    local steam64 = net.ReadString()
    local name = net.ReadString()
    local total = net.ReadUInt(32)

    if not success then
        notification.AddLegacy(steam64, NOTIFY_ERROR, 4)
        surface.PlaySound("buttons/button10.wav")
        return
    end

    if not cachedTotals.isAdmin then return end

    if IsValid(vgui.GetHoveredPanel()) then
        surface.PlaySound("buttons/button15.wav")
    end

    local adminPanel = _G.SOGTimeAdminPanel
    if not IsValid(adminPanel) then return end

    adminPanel.ResultLabel:SetText(string.format("%s (%s) - %s", name, steam64, SOGTime.FormatDuration(total)))
    adminPanel.Slider:SetValue(total)
    adminPanel.SetButton:SetEnabled(true)
    adminPanel.SetButton.TargetSteam64 = steam64
end)
