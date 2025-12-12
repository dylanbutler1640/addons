SOGTime = SOGTime or {}
SOGTime.Storage = SOGTime.Storage or {}

local DATA_DIR = "sog_time"

local function ensureDirectory()
    if not file.IsDir(DATA_DIR, "DATA") then
        file.CreateDir(DATA_DIR)
    end
end

local function getPlayerPath(steam64)
    ensureDirectory()
    return string.format("%s/%s.json", DATA_DIR, steam64)
end

function SOGTime.LoadPlayerData(steam64)
    local path = getPlayerPath(steam64)
    if file.Exists(path, "DATA") then
        local json = file.Read(path, "DATA") or ""
        local tbl = util.JSONToTable(json)
        if istable(tbl) then
            return tbl
        end
    end

    return { total = 0, lastUpdated = os.time() }
end

function SOGTime.SavePlayerData(steam64, data)
    data = data or { total = 0, lastUpdated = os.time() }
    data.lastUpdated = os.time()
    file.Write(getPlayerPath(steam64), util.TableToJSON(data, true))

    if SOGTime.Config.Web.Enabled and SOGTime.Config.Web.Endpoint ~= "" then
        -- Future web sync can be added here without altering the local storage contract.
    end
end

function SOGTime.AttachPlayer(ply)
    if not IsValid(ply) or not ply.SteamID64 then return end

    local steam64 = ply:SteamID64()
    local data = SOGTime.LoadPlayerData(steam64)

    ply.SOGTimeData = {
        total = data.total or 0,
        session = 0,
        lastTick = CurTime(),
        steam64 = steam64
    }
end

local function tickPlayer(ply)
    if not IsValid(ply) or not ply.SOGTimeData then return end

    local now = CurTime()
    local elapsed = math.max(0, now - (ply.SOGTimeData.lastTick or now))

    ply.SOGTimeData.lastTick = now
    ply.SOGTimeData.session = (ply.SOGTimeData.session or 0) + elapsed
    ply.SOGTimeData.total = (ply.SOGTimeData.total or 0) + elapsed
end

local function persistPlayer(ply)
    if not IsValid(ply) or not ply.SOGTimeData then return end
    tickPlayer(ply)

    SOGTime.SavePlayerData(ply.SOGTimeData.steam64, {
        total = ply.SOGTimeData.total,
        lastSession = ply.SOGTimeData.session,
    })
end

function SOGTime.GetTimeForSteamID(steam64)
    local info = SOGTime.Storage[steam64]
    if info then
        return info.total or 0
    end

    local data = SOGTime.LoadPlayerData(steam64)
    return data.total or 0
end

function SOGTime.SetTimeForSteamID(steam64, seconds)
    seconds = math.max(0, math.floor(seconds or 0))

    local targetPly = player.GetBySteamID64(steam64)
    if IsValid(targetPly) and targetPly.SOGTimeData then
        targetPly.SOGTimeData.total = seconds
    end

    SOGTime.SavePlayerData(steam64, {
        total = seconds,
        lastSession = 0,
    })
end

hook.Add("PlayerInitialSpawn", "SOGTime_LoadPlayer", function(ply)
    timer.Simple(1, function()
        if IsValid(ply) then
            SOGTime.AttachPlayer(ply)
        end
    end)
end)

hook.Add("PlayerDisconnected", "SOGTime_SaveOnLeave", function(ply)
    if not ply.SOGTimeData then return end
    persistPlayer(ply)
end)

hook.Add("ShutDown", "SOGTime_SaveAll", function()
    for _, ply in ipairs(player.GetHumans()) do
        if ply.SOGTimeData then
            persistPlayer(ply)
        end
    end
end)

hook.Add("Think", "SOGTime_TickPlayers", function()
    for _, ply in ipairs(player.GetHumans()) do
        tickPlayer(ply)
    end
end)

timer.Create("SOGTime_Persist", SOGTime.Config.SaveInterval, 0, function()
    for _, ply in ipairs(player.GetHumans()) do
        persistPlayer(ply)
    end
end)
