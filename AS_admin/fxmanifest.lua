fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'saiz2009'
description 'AS_admin - Panel de administración completo para FiveM (standalone + bridges ESX/QB/Qbox y ox/qb/origen/quasar inventory)'
version '1.0.0'

shared_scripts {
    'config.lua'
}

client_scripts {
    'client/main.lua',
    'client/noclip.lua',
    'client/spectate.lua'
}

server_scripts {
    'server/inventory.lua',
    'server/logs.lua',
    'server/main.lua'
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/vehicles.json'
}
