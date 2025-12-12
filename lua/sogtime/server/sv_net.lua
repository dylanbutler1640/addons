SOGTime = SOGTime or {}

util.AddNetworkString("SOGTime_OpenMenu")
util.AddNetworkString("SOGTime_SendData")
util.AddNetworkString("SOGTime_AdminLookup")
util.AddNetworkString("SOGTime_AdminLookupResult")
util.AddNetworkString("SOGTime_AdminSet")

local function buildPlayerEntry(ply)
    return {
        name = ply:Nick(),
        steam64 = ply:SteamID64(),
        steam = ply:SteamID(),
        total = ply.SOGTimeData and ply.SOGTimeData.total or SOGTime.GetTimeForSteamID(ply:SteamID64())
    }
end

local function sendPlayerData(ply)
    if not IsValid(ply) then return end

    local info = ply.SOGTimeData or { total = 0, session = 0 }

    net.Start("SOGTime_SendData")
        net.WriteUInt(math.floor(info.total or 0), 32)
        net.WriteUInt(math.floor(info.session or 0), 32)
        net.WriteBool(SOGTime.PlayerIsAdmin(ply))
        net.WriteUInt(#player.GetHumans(), 8)
        for _, target in ipairs(player.GetHumans()) do
            local entry = buildPlayerEntry(target)
            net.WriteString(entry.name)
            net.WriteString(entry.steam64)
            net.WriteUInt(math.floor(entry.total or 0), 32)
        end
    net.Send(ply)
end

local function findSteamIDFromText(text)
    text = string.Trim(text or "")
    if text == "" then return nil end

    if tonumber(text) and #text >= 15 then
        return text
    end

    local ply = player.GetBySteamID(text)
    if IsValid(ply) then
        return ply:SteamID64()
    end

    return util.SteamIDTo64(text)
end

local function handleLookup(ply)
    local lookup = net.ReadString()
    if not SOGTime.PlayerIsAdmin(ply) then return end

    local steam64 = findSteamIDFromText(lookup)
    if not steam64 then
        net.Start("SOGTime_AdminLookupResult")
            net.WriteBool(false)
            net.WriteString("Invalid SteamID / SteamID64.")
            net.WriteString("0")
            net.WriteUInt(0, 32)
        net.Send(ply)
        return
    end

    local targetPly = player.GetBySteamID64(steam64)
    local total = targetPly and targetPly.SOGTimeData and targetPly.SOGTimeData.total or SOGTime.GetTimeForSteamID(steam64)

    net.Start("SOGTime_AdminLookupResult")
        net.WriteBool(true)
        net.WriteString(steam64)
        net.WriteString(targetPly and targetPly:Nick() or "Offline Player")
        net.WriteUInt(math.floor(total or 0), 32)
    net.Send(ply)
end

local function handleAdminSet(ply)
    if not SOGTime.PlayerIsAdmin(ply) then return end

    local steam64 = net.ReadString()
    local seconds = net.ReadUInt(32)

    if not steam64 or steam64 == "" then return end

    SOGTime.SetTimeForSteamID(steam64, seconds)

    net.Start("SOGTime_AdminLookupResult")
        net.WriteBool(true)
        net.WriteString(steam64)
        net.WriteString("Time Updated")
        net.WriteUInt(seconds, 32)
    net.Send(ply)
end

net.Receive("SOGTime_OpenMenu", function(_, ply)
    sendPlayerData(ply)
end)

net.Receive("SOGTime_AdminLookup", function(_, ply)
    handleLookup(ply)
end)

net.Receive("SOGTime_AdminSet", function(_, ply)
    handleAdminSet(ply)
end)
