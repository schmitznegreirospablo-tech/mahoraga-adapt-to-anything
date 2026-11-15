dofile("data/scripts/lib/mod_settings.lua")

-- Mod settings (Options > Mod settings). Settings can't load this mod's other files, so the key list lives here too
-- (same codes as data/scripts/debug/keycodes.lua and MAHORAGA_KEY_NAMES in files/scripts/common.lua).

local mod_id = "mahoraga"
local KEYS = {
	{4,"A"},{5,"B"},{6,"C"},{7,"D"},{8,"E"},{9,"F"},{10,"G"},{11,"H"},{12,"I"},{13,"J"},{14,"K"},{15,"L"},{16,"M"},
	{17,"N"},{18,"O"},{19,"P"},{20,"Q"},{21,"R"},{22,"S"},{23,"T"},{24,"U"},{25,"V"},{26,"W"},{27,"X"},{28,"Y"},{29,"Z"},
	{30,"1"},{31,"2"},{32,"3"},{33,"4"},{34,"5"},{35,"6"},{36,"7"},{37,"8"},{38,"9"},{39,"0"},
	{58,"F1"},{59,"F2"},{60,"F3"},{61,"F4"},{62,"F5"},{63,"F6"},{64,"F7"},{65,"F8"},{66,"F9"},{67,"F10"},{68,"F11"},{69,"F12"},
}
local KEY_ESCAPE = 41

local function key_name( code )
	for _, k in ipairs( KEYS ) do if k[1] == code then return k[2] end end
	return "key " .. tostring( code )
end

-- A keybind widget: click it, then press the key you want (Esc cancels). listening = the setting waiting for a key.
local listening = nil
function mahoraga_setting_key( mod_id, gui, in_main_menu, im_id, setting )
	local id = mod_setting_get_id( mod_id, setting )
	local value = math.floor( tonumber( ModSettingGetNextValue( id ) ) or setting.value_default )
	if listening == id then
		GuiText( gui, mod_setting_group_x_offset, 0, setting.ui_name .. ": press a key... (Esc to cancel)" )
		if InputIsKeyJustDown( KEY_ESCAPE ) then
			listening = nil
		else
			for _, k in ipairs( KEYS ) do
				if InputIsKeyJustDown( k[1] ) then
					ModSettingSetNextValue( id, k[1], false )
					listening = nil
					break
				end
			end
		end
	elseif GuiButton( gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name .. ": [" .. key_name( value ) .. "]  (click to change)" ) then
		listening = id
	end
	mod_setting_tooltip( mod_id, gui, in_main_menu, setting )
end

-- A percent slider in steps of 5 (the balance sliders): 0 = unchanged, -80 = x0.2, +200 = x3.
function mahoraga_setting_percent( mod_id, gui, in_main_menu, im_id, setting )
	local id = mod_setting_get_id( mod_id, setting )
	local value = tonumber( ModSettingGetNextValue( id ) ) or setting.value_default
	local value_new = GuiSlider( gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name, value, setting.value_min, setting.value_max, setting.value_default, 1, " $0%", 80 )
	value_new = math.floor( value_new / 5 + 0.5 ) * 5
	if value_new ~= value then ModSettingSetNextValue( id, value_new, false ) end
	mod_setting_tooltip( mod_id, gui, in_main_menu, setting )
end

local function balance_slider( id, name, description, min )
	return { id = id, ui_name = name, ui_description = description, value_default = 0, value_min = min, value_max = 200,
		scope = MOD_SETTING_SCOPE_RUNTIME, ui_fn = mahoraga_setting_percent }
end

mod_settings_version = 1
mod_settings =
{
	{
		id = "summon_key",
		ui_name = "Summon Mahoraga key",
		ui_description = "With the Summon Mahoraga perk, press this key to call your Mahoraga, and again to dismiss him.",
		value_default = 10,
		scope = MOD_SETTING_SCOPE_RUNTIME,
		ui_fn = mahoraga_setting_key,
	},
	{
		id = "dog_key",
		ui_name = "Divine Dogs key",
		ui_description = "With the Divine Dogs perk, press this key to call the dogs, and again to send them back.",
		value_default = 11,
		scope = MOD_SETTING_SCOPE_RUNTIME,
		ui_fn = mahoraga_setting_key,
	},
	{
		id = "escape_mode",
		ui_name = "Escape from Mahoraga (new games)",
		ui_description = "Mahoraga leaves his arena as your run begins and digs straight toward you. Kill him to end the chase and take the Wheel of Mahoraga wand; then he waits in his arena with his perks.",
		value_default = false,
		scope = MOD_SETTING_SCOPE_NEW_GAME,
	},
	{
		id = "starting_reward",
		ui_name = "Starting reward (new games)",
		ui_description = "A small shrine at the start of every run offers one of: a wand (tier 3 never shuffled, or tier 4), one of the most useful perks or the Divine Dogs perk.",
		value_default = true,
		scope = MOD_SETTING_SCOPE_NEW_GAME,
	},
	{
		id = "adaptation_style",
		ui_name = "Adaptation style (new games)",
		ui_description = "Adaptive (2.0): Mahoraga reads whatever troubles him (any damage, spell, material, status effect,\nescape or trap) and grows a specific answer to it. No health or damage growth: his answers are the danger.\nClassic (1.x): 15 kinds of harm and 5 defenses, each adaptation heals him and makes him 50% stronger.",
		value_default = "adaptive",
		values = { { "adaptive", "Adaptive (2.0)" }, { "classic", "Classic (1.x)" } },
		scope = MOD_SETTING_SCOPE_NEW_GAME,
	},
	{
		category_id = "balance",
		ui_name = "Balance (applies right away, even mid-fight)",
		ui_description = "Make Mahoraga stronger or weaker. 0% = the mod's normal values.",
		settings = {
			balance_slider( "arena_hp", "Arena Mahoraga health", "Health of the Mahoraga in his arena (and in the parallel worlds' arenas).", -80 ),
			balance_slider( "arena_damage", "Arena Mahoraga damage", "Damage of every attack of the Mahoraga in his arena.", -80 ),
			balance_slider( "escape_hp", "Escape Mahoraga health", "Health of the Mahoraga that chases you in Escape mode.", -80 ),
			balance_slider( "escape_damage", "Escape Mahoraga damage", "Damage of every attack of the Mahoraga that chases you in Escape mode.", -80 ),
			balance_slider( "adapt_time", "Mahoraga adaptation time", "How long every Mahoraga (arena, escape and your summon) takes to adapt to a kind of harm or to your defenses. Your Adapt to Anything perk keeps its own times.", -90 ),
		},
	},
}

function ModSettingsUpdate( init_scope )
	local old_version = mod_settings_get_version( mod_id )
	mod_settings_update( mod_id, mod_settings, init_scope )
end

function ModSettingsGuiCount()
	return mod_settings_gui_count( mod_id, mod_settings )
end

function ModSettingsGui( gui, in_main_menu )
	mod_settings_gui( mod_id, mod_settings, gui, in_main_menu )
end
