-- Adaptive mode (2.0): what happened -> adaptation keys (most specific first) -> a row of sheets/adaptations_v2.json,
-- or an automatic answer when nothing in the sheet fits. Pure Lua: no game calls, so tests/keys_test.lua runs it.
dofile_once("mods/mahoraga/files/generated/adapt_v2_data.lua")

local function clean( s ) return ( s:gsub( "[\n=]", "" ) ) end   -- keys live in "key=frame,left" lines (v2/adapt.lua)

function mh2_damage_keys( message, projectile_file, dtype )
	if message == "$damage_drowning" then return { "damage:drowning" } end
	if message ~= nil and string.sub( message, 1, 5 ) == "$mat_" then
		return { "damage:material:" .. clean( string.sub( message, 6 ) ), "damage:material" }
	end
	local keys = {}
	if projectile_file ~= nil and projectile_file ~= "" and dtype ~= nil then table.insert( keys, "damage:projectile:" .. clean( projectile_file ) ) end
	if dtype ~= nil then table.insert( keys, "damage:" .. dtype ) end
	return keys
end

-- The automatic answer for a key without a row: immunity to that kind of damage or to that status effect.
function mh2_fallback( key )
	if key == nil then return nil end
	local t = string.match( key, "^damage:([%w_]+)$" )
	local a = t and MAHORAGA_ADAPT[ t ]
	if a ~= nil then
		local pieces = { { id = "immune", arg = a.field } }
		return key, { name = a.display_name, message = "Mahoraga's body hardens against " .. a.display_name .. ".",
			pieces = pieces, player_pieces = pieces, spins = MAHORAGA_WORLD.v2_fallback_spins }
	end
	local effect = string.match( key, "^effect:(.+)$" )
	if effect ~= nil then
		local pieces = { { id = "immune_effect", arg = effect } }
		local name = string.lower( effect ):gsub( "_", " " )
		return key, { name = name, message = "Mahoraga shakes off " .. name .. ", and it won't take hold again.",
			pieces = pieces, player_pieces = pieces, spins = MAHORAGA_WORLD.v2_fallback_spins }
	end
	return nil
end

function mh2_resolve( keys )
	for _, k in ipairs( keys ) do
		if MAHORAGA_V2[ k ] ~= nil then return k, MAHORAGA_V2[ k ] end
	end
	return mh2_fallback( keys[ #keys ] )
end

local function in_list( list, v ) for _, x in ipairs( list ) do if x == v then return true end end return false end

-- own_list: ";NAME;NAME;" effects Mahoraga gave himself (enemy perks).
function mh2_effect_is_problem( name, own_list )
	if in_list( MAHORAGA_WORLD.v2_ignore_effects, name ) then return false end
	return not string.find( own_list or "", ";" .. name .. ";", 1, true )
end

-- copied_list: files already copied, one per line.
function mh2_copy_allowed( file, copied_list )
	if file == nil or file == "" or string.sub( file, 1, 14 ) == "mods/mahoraga/" then return false end
	if in_list( MAHORAGA_WORLD.v2_copy_never, file ) then return false end
	local n = 0
	for line in string.gmatch( copied_list or "", "[^\n]+" ) do
		if line == file then return false end
		n = n + 1
	end
	return n < MAHORAGA_WORLD.v2_copy_max
end
