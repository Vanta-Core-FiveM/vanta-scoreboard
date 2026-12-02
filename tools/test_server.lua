-- Tests for vanta-scoreboard's server, run with stock Lua 5.4 against fake natives and a fake Vanta Core.
-- Usage (from the repo root): lua tools/test_server.lua
local failures, passes = 0, 0
local realPrint = print
local function check(name, cond, detail)
    if cond then passes = passes + 1 else
        failures = failures + 1
        realPrint('FAIL ' .. name .. (detail ~= nil and (': ' .. tostring(detail)) or ''))
    end
end
print = function() end

local function loadFile(path)
    local f = assert(io.open(path, 'rb'))
    local src = f:read('a'):gsub('`([^`\n]*)`', "joaat('%1')"):gsub('([%w_%.%[%]\'"]+)%s*([%+%-%*/])=%s*', '%1 = %1 %2 ')
    f:close()
    assert(load(src, '@' .. path, 't', _G))()
end

-- ── natives ──
local now = 0
function GetGameTimer() return now end
function GetConvar(_, d) return d end
function GetConvarInt(name, d) return name == 'sv_maxclients' and 64 or d end
local resources, truckActive = {}, false
function GetResourceState(name) return resources[name] or 'missing' end

local net, handlers = {}, {}
function RegisterNetEvent(name, fn) net[name] = fn end
function AddEventHandler(name, fn) handlers[name] = handlers[name] or {} table.insert(handlers[name], fn) end
-- Server code: TriggerEvent (source is '' on the server). A client: TriggerServerEvent only reaches net events.
local function serverEvent(name, ...) _G.source = '' for _, fn in ipairs(handlers[name] or {}) do fn(...) end _G.source = nil end
local function clientEvent(src, name, ...) _G.source = src if net[name] then net[name](...) end _G.source = nil end
local function spoofedNet(src, name, ...) _G.source = src for _, fn in ipairs(handlers[name] or {}) do fn(...) end _G.source = nil end

local players, callbacks, aces = {}, {}, {}
local Core = { Functions = {} }
function Core.Functions.GetQBPlayers() return players end
function Core.Functions.CreateCallback(name, fn) callbacks[name] = fn end
function Core.Functions.HasPermission(id, perm)
    for _, p in ipairs(type(perm) == 'table' and perm or { perm }) do if aces[id] and aces[id][p] then return true end end
    return false
end
exports = setmetatable({}, {
    __call = function(_, name, fn) _G['export_' .. name] = fn end,
    __index = function(_, name)
        if name == 'vanta-core' then return { GetCoreObject = function() return Core end } end
        if name == 'vanta-truckrobbery' then return { IsMissionActive = function() return truckActive end } end
    end,
})

local function join(id, job, first, last)
    players[id] = { PlayerData = { source = id, job = job or { name = 'unemployed', onduty = false }, charinfo = { firstname = first or 'P', lastname = last or tostring(id) } } }
end

loadFile('../vanta-core/shared/locale.lua')
loadFile('locales/en.lua')
loadFile('config.lua')
loadFile('server/main.lua')

local function ask(src)
    local r
    callbacks['qb-scoreboard:server:GetScoreboardData'](src, function(v) r = v end)
    now = now + 1500
    return r
end
local function activity(d, key) for _, a in ipairs(d.activities) do if a.key == key then return a end end end
local function job(d, key) for _, j in ipairs(d.jobs) do if j.key == key then return j end end end

join(1)
join(2, { name = 'police', type = 'leo', onduty = true })
join(3, { name = 'sheriff', type = 'leo', onduty = true })
join(4, { name = 'police', type = 'leo', onduty = false })
join(5, { name = 'ambulance', type = 'ems', onduty = true })
join(6, { name = 'mechanic', onduty = true }, '<img src=x>', 'Hacker')
aces[6] = { admin = true }

-- ── counts from the server ──
local d = ask(1)
check('player count', d.players == 6)
check('max players come from the server (sv_maxclients isn\'t readable on the client)', d.maxPlayers == 64)
check('police on duty, counting leo jobs once each and not off-duty officers', d.police == 2 and job(d, 'police').count == 2)
check('EMS and mechanics on duty', job(d, 'ambulance').count == 1 and job(d, 'mechanic').count == 1 and job(d, 'taxi').count == 0)
check('the server name comes from config', d.server == Config.ServerName)

-- ── what each player sees ──
check('players see IDs (Config.ShowIDs = all)', d.showIds == true and d.list and d.list[1].id == 1)
check('but not names unless they are admin (Config.ShowNames = admins)', d.list[1].name == nil)
check('no one learns who the admins are (qb sent every player\'s admin opt-in to everyone)', d.list[1].optin == nil and d.optin == nil)
local admin = ask(6)
local named
for _, p in ipairs(admin.list) do if p.id == 6 then named = p.name end end
check('admins see names', admin.list[2].name ~= nil)
check('names are cleaned of markup', named == 'img src=x Hacker', named)
Config.ShowIDs, Config.ShowNames = 'none', 'none'
d = ask(1)
check('with both off nothing is sent', d.list == nil and d.showIds == false)
Config.ShowIDs, Config.ShowNames = 'admins', 'admins'
check('admin-only IDs: players get none', ask(1).list == nil and ask(6).list ~= nil)
Config.ShowIDs, Config.ShowNames = 'all', 'admins'

local r
callbacks['qb-scoreboard:server:GetScoreboardData'](1, function(v) r = v end)
callbacks['qb-scoreboard:server:GetScoreboardData'](1, function(v) r = v end)
check('asking every frame is rate limited', r == nil)
now = now + 1500

-- ── busy activities: server code only ──
check('the busy event is not a net event (qb let any client mark any robbery busy or free)', net['qb-scoreboard:server:SetActivityBusy'] == nil)
clientEvent(1, 'qb-scoreboard:server:SetActivityBusy', 'bankrobbery', true)
spoofedNet(1, 'qb-scoreboard:server:SetActivityBusy', 'bankrobbery', true)
check('a player can\'t mark an activity busy, even if the name is reachable as a net event', not activity(ask(1), 'bankrobbery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', true)
check('vanta-bankrobbery\'s server marks a bank busy', activity(ask(1), 'bankrobbery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', true)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', false)
check('two banks robbed: still busy when one resets', activity(ask(1), 'bankrobbery').busy)
spoofedNet(1, 'qb-scoreboard:server:SetActivityBusy', 'bankrobbery', false)
check('a player can\'t clear it either', activity(ask(1), 'bankrobbery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', false)
check('free once both reset', not activity(ask(1), 'bankrobbery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', false)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'bankrobbery', true)
check('an extra reset doesn\'t go below zero', activity(ask(1), 'bankrobbery').busy)
now = now + Config.BusyTimeout * 60000 + 1
check('a busy mark that is never cleared expires', not activity(ask(1), 'bankrobbery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'jewellery', true)
check('vanta-jewelery marks the store busy', activity(ask(1), 'jewellery').busy)
serverEvent('qb-scoreboard:server:SetActivityBusy', 'nope', true)
serverEvent('qb-scoreboard:server:SetActivityBusy', { 'x' }, true)
check('unknown activities are ignored (qb errored on them)', true)
check('the export works for other resources', _G.export_SetActivityBusy('storerobbery', true) == true and activity(ask(1), 'storerobbery').busy)
serverEvent('vanta-scoreboard:server:SetActivityBusy', 'paleto', true)
check('the vanta event name works too', activity(ask(1), 'paleto').busy)
resources['vanta-truckrobbery'] = 'started'
check('the armored truck is read from vanta-truckrobbery', not activity(ask(1), 'truckrobbery').busy)
truckActive = true
check('busy while its mission runs', activity(ask(1), 'truckrobbery').busy)

-- ── every text key exists ──
for _, file in ipairs({ 'server/main.lua', 'client/main.lua' }) do
    local f = assert(io.open(file, 'rb'))
    local src = f:read('a')
    f:close()
    for key in src:gmatch("Lang:t%('([%w_%.]+)'") do check('English has ' .. key, Lang:t(key) ~= key) end
end

realPrint(('%d passed, %d failed'):format(passes, failures))
os.exit(failures == 0 and 0 or 1)
