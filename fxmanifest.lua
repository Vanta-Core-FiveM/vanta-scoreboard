fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vanta-scoreboard'
author 'Vanta Core (based on qb-scoreboard by Kakarot)'
description 'Scoreboard for Vanta Core: players, on-duty jobs and which robberies are possible, all from the server'
version '2.0.0'
repository 'https://github.com/Vanta-Core-FiveM/vanta-scoreboard'

-- Robbery resources that send qb-scoreboard's busy event keep working.
provide 'qb-scoreboard'

shared_scripts {
    '@vanta-core/shared/locale.lua',
    'locales/en.lua',
    'config.lua',
}
client_script 'client/main.lua'
server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/vanta.css',
    'html/scoreboard.css',
    'html/app.js',
}

dependency 'vanta-core'
