-- Adaptive mode (2.0, staged in 2.1): noticing a problem starts the wheel. It turns once every v2_spin_seconds, as
-- many times as the row's spins: each turn but the last heals Mahoraga a share of his health (mh2_spin), and the last
-- applies the row's pieces (v2/pieces.lua), shows its message and heals him fully (mh_wheel_turn). Works for the
-- boss, the summon and the player (whose turns don't heal).
-- Entity vars: v2_pending = "key=frame,left" lines (frame of the next turn, turns left), v2_done = ";key;key;".
dofile_once("mods/mahoraga/files/scripts/v2/keys.lua")
dofile_once("mods/mahoraga/files/scripts/v2/pieces.lua")

function mh2_pending_encode( t )
	local lines = {}
	for k, p in pairs( t ) do table.insert( lines, k .. "=" .. tostring( p.at ) .. "," .. tostring( p.left ) ) end
	return table.concat( lines, "\n" )
end

-- a line from 2.0 ("key=frame") is its last turn
function mh2_pending_decode( s )
	local t = {}
	for k, v in string.gmatch( s or "", "([^\n=]+)=([^\n]+)" ) do
		local at, left = string.match( v, "^([^,]+),?(.*)$" )
		t[ k ] = { at = tonumber( at ), left = tonumber( left ) or 1 }
	end
	return t
end

function mh2_spin_frames( e )
	return math.floor( MAHORAGA_WORLD.v2_spin_seconds * 60 * mh_adapt_time_factor( e ) )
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
	-- one wheel: while it turns for one problem, others are ignored (a problem that keeps happening is noticed again)
	if next( pending ) ~= nil then return false end
	local now = GameGetFrameNum()
	pending[ key ] = { at = now + mh2_spin_frames( e ), left = row.spins }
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
	local count = mh_wheel_turn( e )
	local who_name = ( who == "summon" ) and "Your Mahoraga" or "Mahoraga"
	local grown = string.format( " Health, damage and blasts up (x%.1f).", MAHORAGA_BOSS.mahoraga.v2_hp_mult ^ count )
	GamePrint( row.message .. grown .. ( who == "summon" and " (your Mahoraga)" or "" ) )
	for _, p in ipairs( pieces ) do
		local a = p.id == "attack" and MAHORAGA_ATTACKS[ p.arg ]
		if a then GamePrintImportant( who_name .. " learns " .. a.name, "Adapted to " .. row.name .. ", the wheel grants a new technique." ) end
	end
end

-- One turn of the wheel before the last (n of total): its sound, and Mahoraga heals v2_spin_heal of his max HP.
function mh2_spin( e, key, who, n, total )
	local x, y = EntityGetTransform( e )
	GamePlaySound( "data/audio/Desktop/animals.bank", "animals/statue/appear", x, y )
	mh_set( e, "wheel_spin", GameGetFrameNum() )
	local _, row = mh2_resolve( { key } )
	GamePrint( owner( who ) .. " wheel turns (" .. n .. "/" .. total .. "): " .. ( row and row.name or key ) .. "..." )
	if who == "player" then return end
	local dmc = EntityGetFirstComponent( e, "DamageModelComponent" )
	if dmc == nil then return end
	local max_hp = ComponentGetValue2( dmc, "max_hp" )
	ComponentSetValue2( dmc, "hp", math.min( max_hp, ComponentGetValue2( dmc, "hp" ) + max_hp * MAHORAGA_WORLD.v2_spin_heal ) )
end

-- Turns the wheel for every adaptation whose next turn is due; the last turn adapts.
function mh2_tick( e, who )
	local s = mh_get_str( e, "v2_pending", "" )
	if s == "" then return end
	local pending, now, due = mh2_pending_decode( s ), GameGetFrameNum(), {}
	for k, p in pairs( pending ) do if now >= p.at then table.insert( due, k ) end end
	if #due == 0 then return end
	local spins, finished = {}, {}
	for _, k in ipairs( due ) do
		local p = pending[ k ]
		if p.left > 1 then
			p.left, p.at = p.left - 1, p.at + mh2_spin_frames( e )
			table.insert( spins, { k, p.left } )
		else
			pending[ k ] = nil
			table.insert( finished, k )
		end
	end
	mh_set_str( e, "v2_pending", mh2_pending_encode( pending ) )
	for _, s_ in ipairs( spins ) do
		local _, row = mh2_resolve( { s_[1] } )
		local total = row and row.spins or s_[2] + 1
		mh2_spin( e, s_[1], who, total - s_[2], total )
	end
	for _, k in ipairs( finished ) do mh2_apply( e, k, who ) end
end

function mh2_pending_count( e )
	local n = 0
	for _ in pairs( mh2_pending_decode( mh_get_str( e, "v2_pending", "" ) ) ) do n = n + 1 end
	return n
end
