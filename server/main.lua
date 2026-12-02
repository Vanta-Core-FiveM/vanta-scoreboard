-- vanta-scoreboard server: the player count, on-duty counts per job and which activities are possible, all
-- worked out here. Which IDs and names a player sees depends on Config.ShowIDs / ShowNames and is decided here
-- too, so nothing else is sent. Activities are marked busy only by server code.

Core = exports['vanta-core']:GetCoreObject()
AddEventHandler('Vanta:Server:UpdateObject', function() Core = exports['vanta-core']:GetCoreObject() end)

Scoreboard = {}

local function now() return GetGameTimer() end

-- ── Busy activities ────────────────────────────────────────────────────────
-- A count per activity, so two banks robbed at once stay busy until both reset.

local busy = {} -- [activity] = { count, since }

local function setBusy(activity, state)
    if type(activity) ~= 'string' or not Config.IllegalActions[activity] then return false end
    local b = busy[activity] or { count = 0 }
    if state then
        b.count = b.count + 1
        b.since = now()
    else
        b.count = math.max(0, b.count - 1)
    end
    busy[activity] = b
    return true
end
Scoreboard.SetBusy = setBusy

local function isBusy(activity)
    local ext = Config.ActivityExports[activity]
    if ext and GetResourceState(ext.resource) == 'started' then
        local ok, res = pcall(function() return exports[ext.resource][ext.export]() end)
        if ok and res then return true end
    end
    local b = busy[activity]
    if not b or b.count <= 0 then return false end
    if now() - b.since > Config.BusyTimeout * 60000 then -- never cleared: let it go
        busy[activity] = nil
        return false
    end
    return true
end
Scoreboard.IsBusy = isBusy

-- Server code only. AddEventHandler (not RegisterNetEvent) means a client's TriggerServerEvent never gets
-- here; the source check is a second guard in case another resource registers the name as a net event.
AddEventHandler('qb-scoreboard:server:SetActivityBusy', function(activity, state)
    local src = tonumber(source)
    if src and src > 0 then return end
    setBusy(activity, state == true)
end)
AddEventHandler('vanta-scoreboard:server:SetActivityBusy', function(activity, state)
    local src = tonumber(source)
    if src and src > 0 then return end
    setBusy(activity, state == true)
end)
exports('SetActivityBusy', function(activity, state) return setBusy(activity, state == true) end)

-- ── Counts ─────────────────────────────────────────────────────────────────

local function dutyCounts()
    local counts = {}
    for _, group in ipairs(Config.Jobs) do counts[group.key] = 0 end
    for _, P in pairs(Core.Functions.GetQBPlayers()) do
        local job = P.PlayerData.job
        if job and job.onduty then
            for _, group in ipairs(Config.Jobs) do
                for _, name in ipairs(group.jobs) do
                    if job.name == name or job.type == name then
                        counts[group.key] = counts[group.key] + 1
                        break
                    end
                end
            end
        end
    end
    return counts
end
Scoreboard.DutyCounts = dutyCounts

local function allowed(setting, src)
    if setting == 'all' then return true end
    if setting == 'admins' then return Core.Functions.HasPermission(src, Config.AdminPermissions) end
    return false
end
Scoreboard.Allowed = allowed

local function cleanName(text)
    return (tostring(text or ''):gsub('[%c<>]', ''):sub(1, 40))
end

local lastAsk = {}

--- Everything the scoreboard shows, for this player.
local function dataFor(src)
    local players = Core.Functions.GetQBPlayers()
    local total = 0
    for _ in pairs(players) do total = total + 1 end
    local counts = dutyCounts()

    local activities = {}
    for key, a in pairs(Config.IllegalActions) do
        activities[#activities + 1] = { key = key, label = a.label, minimumPolice = a.minimumPolice, busy = isBusy(key) }
    end
    table.sort(activities, function(a, b) return a.label < b.label end)

    local jobs = {}
    for _, group in ipairs(Config.Jobs) do jobs[#jobs + 1] = { key = group.key, label = group.label, count = counts[group.key] } end

    local showIds, showNames = allowed(Config.ShowIDs, src), allowed(Config.ShowNames, src)
    local list = nil
    if showIds or showNames then
        list = {}
        for id, P in pairs(players) do
            local info = P.PlayerData.charinfo or {}
            list[#list + 1] = {
                id = showIds and id or nil,
                name = showNames and cleanName((info.firstname or '') .. ' ' .. (info.lastname or '')) or nil,
            }
        end
        table.sort(list, function(a, b)
            if a.id and b.id then return a.id < b.id end
            return (a.name or '') < (b.name or '')
        end)
    end

    return {
        server = Config.ServerName,
        players = total,
        maxPlayers = GetConvarInt('sv_maxclients', 48),
        police = counts[Config.PoliceKey] or 0,
        jobs = jobs,
        activities = activities,
        list = list,
        showIds = showIds,
    }
end
Scoreboard.DataFor = dataFor

Core.Functions.CreateCallback('qb-scoreboard:server:GetScoreboardData', function(source, cb)
    local t = lastAsk[source]
    if t and now() - t < 1000 then return cb(nil) end -- the key can be held down; don't rebuild every frame
    lastAsk[source] = now()
    cb(dataFor(source))
end)

AddEventHandler('playerDropped', function() lastAsk[source] = nil end)
