--[[
Copyright © 2013, 2014, 2020 Ricky Gall, Nifim
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright
    notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in the
    documentation and/or other materials provided with the distribution.
    * Neither the name of <addon name> nor the
    names of its contributors may be used to endorse or promote products
    derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL <your name> BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
]]

_addon.name = 'autocontrol'
_addon.version = '2.0.5'
_addon.author = 'Nitrous (Shiva)'
_addon.commands = {'autocontrol','acon'}

require('tables')
require('strings')
require('logger')
require('sets')
res = require('resources')
config = require('config')
files = require('files')
chat = require('chat')

defaults = {}
defaults.bg = {}
defaults.bg.red = 0
defaults.bg.blue = 0
defaults.bg.green = 0
defaults.pos = {}
defaults.pos.x = 400
defaults.pos.y = 300
defaults.text = {}
defaults.text.red = 255
defaults.text.green = 255
defaults.text.blue = 255
defaults.text.font = 'Consolas'
defaults.text.size = 10
defaults.autosets = T{}
defaults.autosets.default = T{ }
defaults.AutoActivate = true
defaults.AutoDeusExAutomata = false
defaults.EnableStringTheorySets = true
defaults.maneuvertimers = true
defaults.burdentracker = true

local function ensure_settings_file()
    local settings_file = files.new('data/settings.xml', true)
    if settings_file:exists() then
        return
    end

    local template_file = files.new('data/template_settings.xml', false)
    if template_file:exists() then
        local content = template_file:read()
        if content and content ~= '' then
            settings_file:write(content)
        end
    end
end

ensure_settings_file()
settings = config.load(defaults)

local string_theory_library = {
    autosets = T{},
    aliases = {},
    family_lookup = {}
}

local string_theory_family_groups = {
    ['tank'] = T{'turtle', 'bruiser', 'harle', 'sharptank'},
    ['dd'] = T{'standard', 'ranger', 'bone'},
    ['mage'] = T{'whm', 'rdm', 'blm'},
    ['overdrive'] = T{'od'},
    ['utility'] = T{'skillups'}
}

local string_theory_family_help = {
    ['st_turtle_tank'] = {
        title = 'Turtle Tank',
        purpose = 'Defensive all-rounder tank with very high safety and sustain.',
        maneuvers = 'Light/Fire/Fire, or Light/Fire/Water vs magic, or Light/Fire/Dark for dispel usage.',
        variants = 'st_turtle_tank, st_turtle_tank_analyzer, st_turtle_tank_steam_jacket, st_turtle_tank_galvanizer'
    },
    ['st_bruiser_tank'] = {
        title = 'Bruiser Tank',
        purpose = 'More offensive tank for everyday content and lower-threat NMs.',
        maneuvers = 'Light/Fire/Fire, or Light/Fire/Wind.',
        variants = 'st_bruiser_tank, st_bruiser_tank_analyzer, st_bruiser_tank_steam_jacket, st_bruiser_tank_regulator, st_bruiser_tank_galvanizer'
    },
    ['st_harle_tank'] = {
        title = 'Harle Tank',
        purpose = 'Magic-defense oriented tank that self-buffs and trades away damage output.',
        maneuvers = 'Light/Fire/Water vs magic damage.',
        variants = 'st_harle_tank, st_harle_tank_analyzer, st_harle_tank_steam_jacket, st_harle_tank_regulator, st_harle_tank_galvanizer'
    },
    ['st_sharpshot_tank'] = {
        title = 'Sharpshot Tank',
        purpose = 'Highest damage tank option, useful for flying targets and lower-defense situations.',
        maneuvers = 'Light/Fire/Fire, or Light/Fire/Wind.',
        variants = 'st_sharpshot_tank, st_sharpshot_tank_magic_defense, st_sharpshot_tank_analyzer, st_sharpshot_tank_steam_jacket, st_sharpshot_tank_regulator, st_sharpshot_tank_galvanizer'
    },
    ['st_standard_dd'] = {
        title = 'Standard DD',
        purpose = 'Default physical damage setup with strong self-skillchain support.',
        maneuvers = 'Wind/Fire/Fire, or Light/Fire/Wind.',
        variants = 'st_standard_dd, st_standard_dd_survival, st_standard_dd_zerg'
    },
    ['st_ranger_dd'] = {
        title = 'Ranger DD',
        purpose = 'Triple-wind ranged setup focused on frequent ranged attacks and strong ranged WS.',
        maneuvers = 'Wind/Wind/Wind. Overdrive forcing variant uses Fire/Fire/Wind.',
        variants = 'st_ranger_dd, st_ranger_dd_overdrive, st_ranger_dd_overdrive_heat, st_ranger_dd_survival'
    },
    ['st_bone_slayer'] = {
        title = 'Bone Slayer',
        purpose = 'Undead-focused Valoredge damage setup centered around Bone Crusher.',
        maneuvers = 'Light/Fire/Wind. Avoid Thunder or you may force String Shredder instead.',
        variants = 'st_bone_slayer, st_bone_slayer_survival'
    },
    ['st_white_mage'] = {
        title = 'White Mage',
        purpose = 'Healing setup for steady incoming single-target damage and support situations.',
        maneuvers = 'Light/Dark/Ice, Light/Light/Dark for heavy healing, or Light/Dark/Water to encourage -na spells.',
        variants = 'st_white_mage'
    },
    ['st_red_mage'] = {
        title = 'Red Mage',
        purpose = 'General support/cure/nuke utility setup, especially good where trusts are unavailable.',
        maneuvers = 'Light/Dark/Ice.',
        variants = 'st_red_mage'
    },
    ['st_black_mage'] = {
        title = 'Black Mage',
        purpose = 'Magic burst setup with overload pressure and high babysitting requirements.',
        maneuvers = 'Ice/Ice/Ice, or Light/Dark/Ice.',
        variants = 'st_black_mage, st_black_mage_freecast, st_black_mage_macc'
    },
    ['st_overdrive'] = {
        title = 'Overdrive',
        purpose = 'Sharpshot Overdrive family for soloing and high-output OD windows.',
        maneuvers = 'Fire/Thunder/Light.',
        variants = 'st_overdrive, st_overdrive_base, st_overdrive_damage, st_overdrive_accuracy, st_overdrive_physical_defense, st_overdrive_magic_defense'
    },
    ['st_skillups'] = {
        title = 'Skill-ups',
        purpose = 'Minimal utility attachment setup for automaton skill-up sessions.',
        maneuvers = 'Usually Water-based support for Percolator setups.',
        variants = 'st_skillups. Use equip_noactivate here when you do not want auto-Activate.'
    }
}

local function to_t_autoset(entries)
    local autoset = T{}

    for key, value in pairs(entries or {}) do
        autoset[key] = value
    end

    return autoset
end

local function load_string_theory_library()
    if settings.EnableStringTheorySets == false then
        return
    end

    local path = windower.addon_path .. 'data/string_theory_sets.lua'
    local chunk, err = loadfile(path)

    if not chunk then
        return
    end

    local ok, data = pcall(chunk)
    if not ok or type(data) ~= 'table' then
        return
    end

    string_theory_library.aliases = data.aliases or {}
    string_theory_library.family_lookup = data.family_lookup or {}

    for key, entries in pairs(data.autosets or {}) do
        string_theory_library.autosets[key] = to_t_autoset(entries)
    end
end

local function get_attachment_tier()
    local player = windower.ffxi.get_player()
    if not player then
        return '0jp'
    end

    if (player.main_job_level or 0) < 99 then
        return '0jp'
    end

    local main_job = player.main_job and player.main_job:lower()
    local job_points = main_job and player.job_points and player.job_points[main_job]
    local jp_spent = (job_points and job_points.jp_spent) or 0

    if jp_spent >= 1200 then
        return '1200jp'
    elseif jp_spent >= 100 then
        return '100jp'
    end

    return '0jp'
end

local function strip_tier_suffix(name)
    return name:gsub('_1200jp$', ''):gsub('_100jp$', ''):gsub('_0jp$', '')
end

local function get_profile_name(name)
    local base_name = strip_tier_suffix(name or '')

    local profile_prefixes = {
        'st_overdrive_accuracy',
        'st_overdrive',
        'st_black_mage',
        'st_white_mage',
        'st_red_mage',
        'st_bone_slayer',
        'st_ranger_dd',
        'st_standard_dd',
        'st_sharpshot_tank',
        'st_harle_tank',
        'st_bruiser_tank',
        'st_turtle_tank'
    }

    for _, prefix in ipairs(profile_prefixes) do
        if base_name:startswith(prefix) then
            return prefix
        end
    end

    if base_name:startswith('st_') then
        return base_name
    end

    return nil
end

local function get_autoset_by_name(name)
    if settings.autosets[name] then
        return settings.autosets[name], 'user'
    elseif string_theory_library.autosets[name] then
        return string_theory_library.autosets[name], 'builtin'
    end
end

local function resolve_autoset_name(requested_name)
    if not requested_name then
        return nil
    end

    local exact_autoset, source = get_autoset_by_name(requested_name)
    if exact_autoset then
        return {
            requested_name = requested_name,
            resolved_name = requested_name,
            autoset = exact_autoset,
            source = source,
            profile_name = requested_name:startswith('st_') and get_profile_name(requested_name) or nil
        }
    end

    local alias = string_theory_library.aliases[requested_name]
    if not alias then
        return nil
    end

    local resolved_name
    if type(alias) == 'string' then
        resolved_name = alias
    elseif type(alias) == 'table' and alias.type == 'tiered' then
        resolved_name = alias.base .. '_' .. get_attachment_tier()
    end

    if not resolved_name then
        return nil
    end

    local autoset, alias_source = get_autoset_by_name(resolved_name)
    if not autoset then
        return nil
    end

    return {
        requested_name = requested_name,
        resolved_name = resolved_name,
        autoset = autoset,
        source = alias_source,
        profile_name = get_profile_name(resolved_name)
    }
end

local function sorted_keys(tbl)
    local keys = T{}
    for key in pairs(tbl or {}) do
        keys:append(key)
    end
    table.sort(keys)
    return keys
end

local function notify_gearswap_profile(profile_name)
    if profile_name then
        windower.send_ipc_message('pup_ac:' .. profile_name)
    end
end

local function notify_xivparty_set(set_name)
    if set_name then
        windower.send_ipc_message('pup_acset:' .. set_name)
    end
end

local function autosets_match(left, right)
    if not left or not right then
        return false
    end

    return left:map(string.lower):equals(right:map(string.lower))
end

local function get_current_equipped_set_name()
    if windower.ffxi.get_player().main_job_id ~= 18 then
        return nil
    end

    local current = get_current_autoset()
    if not current then
        return nil
    end

    for name, autoset in pairs(string_theory_library.autosets) do
        if autosets_match(autoset, current) then
            return name
        end
    end

    for name, autoset in pairs(settings.autosets or {}) do
        if autosets_match(autoset, current) then
            return name
        end
    end

    return nil
end

local function resolve_family_prefix(query)
    if not query then
        return nil
    end

    local normalized = query:lower():gsub('%s+', '_')
    local looked_up = string_theory_library.family_lookup[normalized]

    if looked_up then
        return looked_up
    elseif normalized:startswith('st_') then
        return normalized
    end

    return nil
end

local function get_help_key_for_family(family_prefix)
    if not family_prefix then
        return nil
    end

    local help_prefixes = {
        'st_overdrive',
        'st_black_mage',
        'st_white_mage',
        'st_red_mage',
        'st_bone_slayer',
        'st_ranger_dd',
        'st_standard_dd',
        'st_sharpshot_tank',
        'st_harle_tank',
        'st_bruiser_tank',
        'st_turtle_tank',
        'st_skillups'
    }

    for _, prefix in ipairs(help_prefixes) do
        if family_prefix:startswith(prefix) then
            return prefix
        end
    end

    return family_prefix
end

local function get_family_members(query)
    local family_prefix = resolve_family_prefix(query)
    if not family_prefix then
        return nil, nil, nil
    end

    local tier = get_attachment_tier()
    local alias_rows = T{}
    local explicit_rows = T{}

    for _, key in ipairs(sorted_keys(string_theory_library.aliases)) do
        local alias = string_theory_library.aliases[key]
        if type(alias) == 'string' then
            if alias == family_prefix or key == family_prefix then
                alias_rows:append({
                    name = key,
                    resolved = alias
                })
            end
        elseif alias.base and alias.base:startswith(family_prefix) then
            alias_rows:append({
                name = key,
                resolved = alias.base .. '_' .. tier
            })
        end
    end

    for _, key in ipairs(sorted_keys(string_theory_library.autosets)) do
        if key:startswith(family_prefix) then
            explicit_rows:append(key)
        end
    end

    return family_prefix, alias_rows, explicit_rows
end

function get_autoset_families()
    if settings.EnableStringTheorySets == false then
        log('String Theory preset support is disabled in settings.xml.')
        return
    end

    log('Listing String Theory families:')

    for _, group_name in ipairs(T{'tank', 'dd', 'mage', 'overdrive', 'utility'}) do
        local entries = string_theory_family_groups[group_name]
        if entries and entries:length() > 0 then
            log(group_name:upper() .. ':')
            for _, key in ipairs(entries) do
                local canonical = string_theory_library.family_lookup[key]
                if canonical then
                    log('  ' .. key .. ' -> ' .. canonical)
                end
            end
        end
    end
end

function get_autoset_families_by_group(group_name)
    if settings.EnableStringTheorySets == false then
        log('String Theory preset support is disabled in settings.xml.')
        return
    end

    local group_key = group_name and group_name:lower()
    local entries = group_key and string_theory_family_groups[group_key]

    if not entries then
        error('Unknown family group [' .. tostring(group_name) .. '].')
        return
    end

    log('Listing String Theory families for group [' .. group_key .. ']:')
    for _, key in ipairs(entries) do
        local canonical = string_theory_library.family_lookup[key]
        if canonical then
            log('  ' .. key .. ' -> ' .. canonical)
        end
    end
end

load_string_theory_library()

burden_hud = require('burdometer') -- has to be loaded after settings are parsed.
require("autoabils")
recast_ids = {}
recast_ids.deactivate = res.job_abilities:with('english', 'Deactivate').recast_id
recast_ids.activate = res.job_abilities:with('english', 'Activate').recast_id
recast_ids.deusex = res.job_abilities:with('english', 'Deus Ex Automata').recast_id

petlessZones = S{50,235,234,224,284,233,70,257,251,14,242,250,226,245,
                 237,249,131,53,252,231,236,246,232,240,247,243,223,248,230,
                 26,71,244,239,238,241,256,257}

function initialize()
    local player = windower.ffxi.get_player()
    if not player then
        windower.send_command('@wait 5;lua i autocontrol initialize')
        return
    end

    mjob_id = player.main_job_id
    atts = res.items:category('Automaton')

    local playermob = windower.ffxi.get_mob_by_index(player.index)
    while(playermob == nil) do
        coroutine.sleep(1)
        playermob = windower.ffxi.get_mob_by_index(player.index)
    end

    if mjob_id == 18 then
        if playermob.pet_index then
            if settings.burdentracker then
                burden_hud:show()
            end
        end
    end
end

windower.register_event('load', 'login', initialize)

function attach_set(autoset, should_deploy)
    if should_deploy == nil then
        should_deploy = true
    end

    local resolution = resolve_autoset_name(autoset)

    if windower.ffxi.get_player().main_job_id ~= 18 or not resolution then
        return
    end

    if resolution.requested_name ~= resolution.resolved_name then
        log('Resolved ' .. resolution.requested_name .. ' to ' .. resolution.resolved_name .. '.')
    end

    if resolution.autoset:map(string.lower):equals(get_current_autoset():map(string.lower)) then
        log('The '..resolution.resolved_name..' set is already equipped.')
        return
    end
   
    local playermob = windower.ffxi.get_mob_by_index(windower.ffxi.get_player().index)
    if playermob.pet_index and playermob.pet_index ~= 0 then 
        local recast = windower.ffxi.get_ability_recasts()[recast_ids.deactivate]
        if recast == 0 then
            windower.send_command('input /pet "Deactivate" <me>')
            log('Deactivating ' .. windower.ffxi.get_mjob_data().name .. '.')
            windower.send_command('@wait 2;lua i autocontrol attach_set '..resolution.requested_name)
        elseif recast then
            error('Deactivate on cooldown wait ' .. (recast / 60) .. ' seconds and try again')
        end
    else
        windower.ffxi.reset_attachments()
        log('Starting to equip '..resolution.resolved_name..' to '..windower.ffxi.get_mjob_data().name..'.')
        set_attachments_from_autoset(resolution, 'head', should_deploy)
    end
end

function set_attachments_from_autoset(resolution,slot,should_deploy)
    local autoset = resolution.autoset

    if slot == 'head' then
        local tempHead = autoset.head and autoset.head:lower()
        if tempHead then
            for att in atts:it() do
                if att.name:lower() == tempHead and att.id > 5000 then
                    windower.ffxi.set_attachment(att.id)
                    break
                end
            end
        end
        coroutine.schedule(set_attachments_from_autoset:prepare(resolution, 'frame', should_deploy), 0.5)
    elseif slot == 'frame' then
        local tempFrame = autoset.frame and autoset.frame:lower()
        if tempFrame then
            for att in atts:it() do
                if att.name:lower() == tempFrame and att.id > 5000 then
                    windower.ffxi.set_attachment(att.id)
                    break
                end
            end
        end
        coroutine.schedule(set_attachments_from_autoset:prepare(resolution, '1', should_deploy), 0.5)
    else
        local attachment_name = autoset['slot' .. tostring(slot):zfill(2)]
        local tempname = attachment_name and attachment_name:lower()
        if tempname then
            for att in atts:it() do
                if att.name:lower() == tempname and att.id > 5000 then
                    windower.ffxi.set_attachment(att.id, tonumber(slot))
                    break
                end
            end
        end
    
        if tonumber(slot) < 12 then
            coroutine.schedule(set_attachments_from_autoset:prepare(resolution, slot + 1, should_deploy), 0.5)
        else
            log(windower.ffxi.get_mjob_data().name..' has been equipped with the '..resolution.resolved_name..' set.')
            notify_gearswap_profile(resolution.profile_name)
            notify_xivparty_set(resolution.resolved_name)
            if not should_deploy then
                return
            elseif petlessZones:contains(windower.ffxi.get_info().zone) then 
                return
            else
                coroutine.schedule(activate_puppet, 0.5)
            end
        end
    end
end

function activate_puppet()
    local recasts = windower.ffxi.get_ability_recasts()
    if settings.AutoActivate and recasts[recast_ids.activate] == 0 then
        windower.send_command('input /ja "Activate" <me>')
    elseif settings.AutoDeusExAutomata and recasts[recast_ids.deusex] == 0 then
        if settings.AutoActivate then
            log('Activate is down, using Deus Ex Automata instead.')
        end
        windower.send_command('input /ja "Deus Ex Automata" <me>')
    elseif settings.AutoActivate and settings.AutoDeusExAutomata then
        log('Activate and Deus Ex Automata timers were not ready.')
    elseif settings.AutoActivate then
        log('Activate timer was not ready.')
    elseif settings.AutoDeusExAutomata then
        log('Deus Ex Automata timer was not ready.')
    end
end

function get_current_autoset()
    if windower.ffxi.get_player().main_job_id == 18 then
        local autoTable = T{}
        local mjob_data = windower.ffxi.get_mjob_data()
        local tmpTable = mjob_data.attachments
        for i = 1, 12 do
            local t = ''
            if tmpTable[i] then
                if i < 10 then
                    t = '0'
                end
                autoTable['slot' .. tostring(i):zfill(2)] = atts[tmpTable[i]].name:lower()
            end
        end
        autoTable.head = atts[mjob_data.head].name:lower()
        autoTable.frame = atts[mjob_data.frame].name:lower()
        return autoTable
    end
end

function save_set(setname)
    if setname == 'default' then 
        error('Please choose a name other than default.') 
        return 
    end

    settings.autosets[setname] = get_current_autoset()
    config.save(settings, 'all')
    notice('Set '..setname..' saved.')
end

function get_autoset_list()
    log('Listing user-defined sets:')
    for _, key in ipairs(sorted_keys(settings.autosets)) do
        if key ~= 'default' then
            log('\t' .. key .. ': ' .. (settings.autosets[key]:length()-2) .. ' attachments.')
        end
    end

    if settings.EnableStringTheorySets == false then
        log('Built-in String Theory presets are disabled in settings.xml.')
    else
        log('Listing built-in String Theory sets:')
        for _, key in ipairs(sorted_keys(string_theory_library.autosets)) do
            log('\t' .. key .. ': ' .. (string_theory_library.autosets[key]:length()-2) .. ' attachments.')
        end

        log('Listing built-in aliases:')
        for _, key in ipairs(sorted_keys(string_theory_library.aliases)) do
            local alias = string_theory_library.aliases[key]
            if type(alias) == 'string' then
                log('\t' .. key .. ' -> ' .. alias)
            else
                log('\t' .. key .. ' -> ' .. alias.base .. '_<tier>')
            end
        end
    end
end

function get_autoset_content(autoset)
    local resolution = resolve_autoset_name(autoset)
    if not resolution then
        error('Unknown autoset [' .. autoset .. '].')
        return
    end

    if resolution.requested_name ~= resolution.resolved_name then
        log('Resolved ' .. resolution.requested_name .. ' to ' .. resolution.resolved_name .. '.')
    end

    log('Getting '..resolution.resolved_name..'\'s attachment list:')
    resolution.autoset:vprint()
end

function get_autoset_variants(family)
    if settings.EnableStringTheorySets == false then
        log('String Theory preset support is disabled in settings.xml.')
        return
    end

    local family_prefix, aliases, explicit_sets = get_family_members(family)

    if not family_prefix then
        error('Unknown String Theory family [' .. tostring(family) .. '].')
        return
    end

    log('Listing variants for family [' .. family_prefix .. '] using tier [' .. get_attachment_tier() .. ']:')

    if aliases:length() > 0 then
        log('  Generic aliases:')
        for _, row in ipairs(aliases) do
            log('    ' .. row.name .. ' -> ' .. row.resolved)
        end
    end

    if explicit_sets:length() > 0 then
        log('  Explicit variants:')
        for _, key in ipairs(explicit_sets) do
            log('    ' .. key)
        end
    end
end

function get_autoset_family_help(family)
    if settings.EnableStringTheorySets == false then
        log('String Theory preset support is disabled in settings.xml.')
        return
    end

    local family_prefix = resolve_family_prefix(family)
    if not family_prefix then
        error('Unknown String Theory family [' .. tostring(family) .. '].')
        return
    end

    local help_key = get_help_key_for_family(family_prefix)
    local help = string_theory_family_help[help_key]

    if not help then
        log('No extra help is available for family [' .. family_prefix .. '].')
        return
    end

    log('Family help for [' .. family_prefix .. ']:')
    log('  Title: ' .. help.title)
    log('  Purpose: ' .. help.purpose)
    log('  Common maneuvers: ' .. help.maneuvers)
    log('  Recommended variants: ' .. help.variants)
    log('  Tip: Use //acon variants ' .. family .. ' to inspect all available names.')
end

windower.register_event('addon command', function(comm, ...)
    if windower.ffxi.get_player().main_job_id ~= 18 then
        error('You are not on Puppetmaster.')
        return
    end

    local args = L{...}
    comm = comm or 'help'
        
    if comm == 'saveset' then
        if args[1] then
            save_set(args[1])
        end
    elseif comm == 'add' then
        if args[2] then
            local slot = table.remove(args,1)
            local attach = args:sconcat()
            add_attachment(attach,slot)
        end
    elseif comm == 'equipset' then
        if args[1] then
            attach_set(args[1])
        end
    elseif comm == 'equip_noactivate' or comm == 'equipnoactivate' then
        if args[1] then
            attach_set(args[1], false)
        else
            log('Usage: //acon equip_noactivate <setname>')
        end
    elseif comm == 'setlist' then
        get_autoset_list()
    elseif comm == 'attlist' then
        if args[1] then
            get_autoset_content(args[1])
        end
    elseif comm == 'variants' or comm == 'variantlist' then
        if args[1] then
            get_autoset_variants(args[1])
        else
            log('Usage: //acon variants <family>')
            log('Examples: //acon variants od | //acon variants blm | //acon variants turtle')
        end
    elseif comm == 'familyhelp' or comm == 'fhelp' then
        if args[1] then
            get_autoset_family_help(args[1])
        else
            log('Usage: //acon familyhelp <family>')
            log('Examples: //acon familyhelp od | //acon familyhelp blm | //acon familyhelp turtle')
        end
    elseif comm == 'families' or comm == 'familylist' then
        if args[1] then
            get_autoset_families_by_group(args[1])
        else
            get_autoset_families()
        end
    elseif comm == 'list' then
        get_current_autoset():vprint()
    elseif comm == "maneuvertimers" or comm == "mt" then
        maneuvertimers = not maneuvertimers
    elseif S{'fonttype','fontsize','pos','bgcolor','txtcolor'}:contains(comm) then
            if comm == 'fonttype' then burden_hud:font(args[1])
        elseif comm == 'fontsize' then burden_hud:size(args[1])
        elseif comm == 'pos' then burden_hud:pos(args[1], args[2])
        elseif comm == 'bgcolor' then burden_hud:bgcolor(args[1], args[2], args[3])
        elseif comm == 'txtcolor' then burden_hud:color(args[1], args[2], args[3])
        end
        config.save(settings, 'all')
    elseif comm == 'show' then burden_hud:show()
    elseif comm == 'hide' then burden_hud:hide()
    elseif comm == 'settings' then 
        log('BG: R: '..settings.bg.red..' G: '..settings.bg.green..' B: '..settings.bg.blue)
        log('Font: '..settings.text.font..' Size: '..settings.text.size)
        log('Text: R: '..settings.text.red..' G: '..settings.text.green..' B: '..settings.text.blue)
        log('Position: X: '..settings.pos.x..' Y: '..settings.pos.y)
    else
        log('Autosets command list:')
        log('  1. help - Brings up this menu.')
        log('  2. setlist - list all saved automaton sets.')
        log('  3. saveset <setname> - saves <setname> to your settings.')
        log('  4. equipset <setname> - equips <setname> to your automaton.')
        log('  5. equip_noactivate <setname> - equips <setname> without auto-activating the automaton.')
        log('  6. attlist <setname> - gets the attachment list for <setname>')
        log('  7. families [group] - lists available String Theory families, optionally filtered by group.')
        log('  8. variants <family> - lists aliases and explicit variants for a String Theory family.')
        log('  9. familyhelp <family> - shows purpose, maneuvers, and recommended variants for a family.')
        log(' 10. list - gets the list of currently equipped attachments.')
        log(' 11. maneuvertimers - Toggles showing maneuver timers on/off.')
        log('Family groups: tank | dd | mage | overdrive | utility')
        log('The following all correspond to the burden tracker:')
        log('  fonttype <name> | fontsize <size> | pos <x> <y>')
        log('  bgcolor <r> <g> <b> | txtcolor <r> <g> <b>')
        log('  settings - shows current settings')
        log('  show/hide - toggles visibility of the tracker so you can make changes.')
    end
end)

windower.register_event("job change", function(main_job_id)
    if main_job_id == 18 and settings.burdentracker then
        burden_hud:show()
    else
        burden_hud:hide()
    end
end)

windower.register_event('ipc message', function(message)
    if message == 'pup_ac_req:current' then
        local current_set_name = get_current_equipped_set_name()
        if current_set_name then
            notify_xivparty_set(current_set_name)
        end
    end
end)

windower.register_event('load', function()
    local current_set_name = get_current_equipped_set_name()
    if current_set_name then
        notify_xivparty_set(current_set_name)
    end
end)
