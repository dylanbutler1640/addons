SOGTime = SOGTime or {}

function SOGTime.FormatDuration(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local weeks = math.floor(seconds / 604800)
    local days = math.floor(seconds / 86400) % 7
    local hours = math.floor(seconds / 3600) % 24
    local minutes = math.floor(seconds / 60) % 60
    local secs = seconds % 60

    local function pad(value)
        return string.format("%02d", value)
    end

    return string.format("%sw %sd %sh %sm %ss", pad(weeks), pad(days), pad(hours), pad(minutes), pad(secs))
end

function SOGTime.PlayerIsAdmin(ply)
    if not IsValid(ply) then
        return false
    end

    local group = string.lower(ply:GetUserGroup() or "")
    if SOGTime.Config.AdminGroups[group] then
        return true
    end

    if ULib and ULib.ucl and ULib.ucl.query then
        for targetGroup, _ in pairs(SOGTime.Config.AdminGroups) do
            if ULib.ucl.query(ply, string.format("ulx %s", targetGroup)) then
                return true
            end
        end
    end

    return false
end
