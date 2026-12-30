fx_version 'cerulean'
game 'gta6'
lua54 'yes'

name 'ascend-hud'
author 'sanyo'
description 'Heads-up display letting players track their hunger, thirst, stress, and more'
version '2.0.0'

shared_scripts {
    '@ascend-base/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua', -- keep first: it makes the Hud table the other files use
    'client/settings.lua',
    'client/status.lua',
    'client/vehicle.lua',
    'client/map.lua',
    'client/stress.lua'
}

server_script 'server/main.lua'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/styles.css',
    'html/app.js',
    'html/ascend-logo.png'
}

dependency 'ascend-base'

provide 'qb-hud'
