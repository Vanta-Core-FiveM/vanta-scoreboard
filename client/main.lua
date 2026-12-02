-- vanta-scoreboard client: asks the server for the scoreboard when it opens and shows it. IDs above the heads of
-- people next to you are drawn only when the server says this player may see IDs.

local Core = exports['vanta-core']:GetCoreObject({ 'Functions' })
RegisterNetEvent('Vanta:Client:UpdateObject', function() Core = exports['vanta-core']:GetCoreObject({ 'Functions' }) end)

local isOpen = false
local showIds = false

local function open()
    if isOpen or not LocalPlayer.state.isLoggedIn then return end
    local data = Core.Functions.TriggerCallback('qb-scoreboard:server:GetScoreboardData')
    if type(data) ~= 'table' then return end
    showIds = data.showIds == true
    isOpen = true
    SendNUIMessage({ action = 'open', data = data })
end

local function close()
    if not isOpen then return end
    isOpen = false
    SendNUIMessage({ action = 'close' })
end

if Config.Toggle then
    RegisterCommand('scoreboard', function() if isOpen then close() else open() end end, false)
    RegisterKeyMapping('scoreboard', Lang:t('info.command'), 'keyboard', Config.OpenKey)
else
    RegisterCommand('+scoreboard', open, false)
    RegisterCommand('-scoreboard', close, false)
    RegisterKeyMapping('+scoreboard', Lang:t('info.command'), 'keyboard', Config.OpenKey)
end

-- Kept for resources that still send it; the scoreboard reads the busy state from the server when it opens.
RegisterNetEvent('qb-scoreboard:client:SetActivityBusy', function() end)

local function drawText3D(coords, text)
    local onScreen, x, y = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

CreateThread(function()
    while true do
        local sleep = 250
        if isOpen and showIds then
            sleep = 0
            local here = GetEntityCoords(PlayerPedId())
            for _, player in ipairs(GetActivePlayers()) do
                local ped = GetPlayerPed(player)
                local pos = GetEntityCoords(ped)
                if #(pos - here) <= Config.IdDistance and IsEntityVisible(ped) then
                    drawText3D(vector3(pos.x, pos.y, pos.z + 1.0), ('[%d]'):format(GetPlayerServerId(player)))
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterNUICallback('vantaAccent', function(_, cb) cb({ accent = exports['vanta-core']:GetUIAccent() }) end)
