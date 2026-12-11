fx_version 'cerulean'
game 'gta5'

name 'mnr_api'
description 'Monarch Devs utilities APIs'
author 'IlMelons'
version '1.6.1'
repository 'https://github.com/Monarch-Devs/mnr_api'
checker 'https://raw.githubusercontent.com/Monarch-Devs/mnr_api/refs/heads/main/version.json'

use_experimental_fxv2_oal 'yes'

files {
    'api/loader.lua',
    'api/require.lua',
    'api.lua',
    'api/shared/*.lua',
    'api/client/*.lua',
}

shared_scripts {
    'internal.lua',
}

client_scripts {
    'client/*.lua',
}

server_scripts {
    'server/*.lua',
}