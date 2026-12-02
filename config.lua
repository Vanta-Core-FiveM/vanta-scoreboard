Config = Config or {}

Config.Toggle = true          -- true: press to open and close. false: hold the key
Config.OpenKey = 'HOME'
Config.ServerName = 'Vanta Core' -- Shown at the top of the scoreboard

-- Who sees what ('all', 'admins' or 'none'). Decided on the server: what a player may not see is never sent.
Config.ShowIDs = 'all'        -- Server IDs: in the player list and above the heads of people next to you
Config.ShowNames = 'admins'   -- Character names in the player list
Config.AdminPermissions = { 'god', 'admin' } -- Ace permissions that count as admin here
Config.IdDistance = 10.0      -- How far away IDs show above heads

-- On-duty counts shown on the scoreboard. A job counts when its name or type is in `jobs`.
Config.Jobs = {
    { key = 'police', label = 'Police', jobs = { 'police', 'leo' } },
    { key = 'ambulance', label = 'EMS', jobs = { 'ambulance', 'ems' } },
    { key = 'mechanic', label = 'Mechanics', jobs = { 'mechanic' } },
    { key = 'taxi', label = 'Taxi', jobs = { 'taxi' } },
}
Config.PoliceKey = 'police'   -- The group above that counts for minimumPolice

-- Activities that need police on duty. `busy` is set from the server code of the robbery resources
-- (TriggerEvent('qb-scoreboard:server:SetActivityBusy', key, true/false)); clients can't change it.
Config.IllegalActions = {
    ['storerobbery'] = { minimumPolice = 1, label = 'Store Robbery' },
    ['bankrobbery'] = { minimumPolice = 3, label = 'Bank Robbery' },
    ['jewellery'] = { minimumPolice = 2, label = 'Jewelery' },
    ['pacific'] = { minimumPolice = 5, label = 'Pacific Bank' },
    ['paleto'] = { minimumPolice = 4, label = 'Paleto Bay Bank' },
    ['truckrobbery'] = { minimumPolice = 3, label = 'Armored Truck' },
}

-- Activities whose state is read from another resource's server export instead (true = busy)
Config.ActivityExports = {
    truckrobbery = { resource = 'vanta-truckrobbery', export = 'IsMissionActive' },
}

Config.BusyTimeout = 60 -- Minutes: a busy mark that is never cleared (the robbery resource restarted) expires
