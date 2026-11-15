-- Adaptive mode (2.0): noticing a problem starts its timer; when the timer ends the row's pieces (v2/pieces.lua) are
-- applied, its message is shown and Mahoraga heals fully (mh_wheel_turn). Works for the boss, the summon and the player.
-- Entity vars: v2_pending = "key=frame" lines, v2_done = ";key;key;".
dofile_once("mods/mahoraga/files/scripts/v2/keys.lua")
dofile_once("mods/mahoraga/files/scripts/v2/pieces.lua")

function mh2_pending_encode( t )
	local lines = {}
	for k, f in pairs( t ) do table.insert( lines, k .. "=" .. tostring( f ) ) end
	return table.concat( lines, "\n" )
end

function mh2_pending_decode( s )
	local t = {}
	for k, f in string.gmatch( s or "", "([^\n=]+)=([^\n]+)" ) do t[ k ] = tonumber( f ) end
	return t
end

function mh2_has( e, key )
	return string.find( mh_get_str( e, "v2_done", "" ), ";" .. key .. ";", 1, true ) ~= nil
end

local function owner( who )
	if who == "player" then return "Your" elseif who == "summon" then return "Your Mahoraga's" end
	return "Mahoraga's"
end

-- keys: from mh2_damage_keys or a single situation/effect/defense key. Returns true when a timer started.
function mh2_notice( e, keys, who )
	local key, row = mh2_resolve( keys )
	if key == nil or mh2_has( e, key ) then return false end
	if who == "player" and #row.player_pieces == 0 then return false end
	local pending = mh2_pending_decode( mh_get_str( e, "v2_pending", "" ) )
	if pending[ key ] ~= nil then return false end
	local now = GameGetFrameNum()
	pending[ key ] = now + math.floor( row.adapt_seconds * 60 * mh_adapt_time_factor( e ) )
	mh_set_str( e, "v2_pending", mh2_pending_encode( pending ) )
	mh_set( e, "wheel_spin", now )
	GamePrint( owner( who ) .. " wheel begins to turn: " .. row.name .. "..." )
	return true
end

function mh2_apply( e, key, who )
	local _, row = mh2_resolve( { key } )
	if row == nil or mh2_has( e, key ) then return end
	local pieces = ( who == "player" ) and row.player_pieces or row.pieces
	for _, p in ipairs( pieces ) do
		local fn = MH2_PIECES[ p.id ]
		if fn ~= nil then fn( e, p.arg, who, key ) end
	end
	local done = mh_get_str( e, "v2_done", "" )
	mh_set_str( e, "v2_done", ( done ~= "" and done or ";" ) .. key .. ";" )
	-- a studied defense is beaten, whatever its pieces were (mh_next_defense moves on to the next one)
	local defense = string.match( key, "^defense:(.+)$" )
	if defense ~= nil then mh_set( e, "defense_" .. defense, 1 ) end
	if who == "player" then
		GamePrint( "Your wheel turns: you adapted to " .. row.name .. "." )
		for _, child in ipairs( EntityGetAllChildren( e ) or {} ) do   -- spin the wheel above the player (player_wheel.lua)
			if EntityGetName( child ) == "mahoraga_player_wheel" then mh_set( child, "wheel_spin", GameGetFrameNum() ) end
		end
		return
	end
	MH2_PIECES.copy( e, "", who, key )   -- harm that came from a player's spell: he also learns the spell (v2/pieces.lua)
	mh_wheel_turn( e )
	local who_name = ( who == "summon" ) and "Your Mahoraga" or "Mahoraga"
	GamePrint( row.message .. ( who == "summon" and " (your Mahoraga)" or "" ) )
	for _, p in ipairs( pieces ) do
		local a = p.id == "attack" and MAHORAGA_ATTACKS[ p.arg ]
		if a then GamePrintImportant( who_name .. " learns " .. a.name, "Adapted to " .. row.name .. ", the wheel grants a new technique." ) end
	end
end

-- Applies every adaptation whose timer is over.
function mh2_tick( e, who )
	local s = mh_get_str( e, "v2_pending", "" )
	if s == "" then return end
	local pending, now, due = mh2_pending_decode( s ), GameGetFrameNum(), {}
	for k, f in pairs( pending ) do if now >= f then table.insert( due, k ) end end
	if #due == 0 then return end
	for _, k in ipairs( due ) do pending[ k ] = nil end
	mh_set_str( e, "v2_pending", mh2_pending_encode( pending ) )
	for _, k in ipairs( due ) do mh2_apply( e, k, who ) end
end

function mh2_pending_count( e )
	local n = 0
	for _ in pairs( mh2_pending_decode( mh_get_str( e, "v2_pending", "" ) ) ) do n = n + 1 end
	return n
end
