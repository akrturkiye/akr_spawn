fx_version 'cerulean'
game 'gta5'

name 'akr_spawn'
author 'akrturkiye'
description 'Kartal Studio V | Haritada doğma yeri seçimi'
version '1.3.0'

shared_script '@ox_lib/init.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
client_script 'client/main.lua'

ui_page 'web/index.html'
files { 'language.lua', 'locales/*.json', 'client/map.lua', 'web/index.html', 'web/style.css', 'web/app.js', 'logo.png' }

dependencies { '/onesync', 'ox_lib', 'oxmysql', 'qbx_core', 'qbx_properties', 'illenium-appearance' }
