-- Adaptive mode (2.0): problems that are not damage. Status effects on him (or on the player), the player
-- fleeing, being trapped, a target that can't be hurt. Each becomes a key for mh2_notice (v2/adapt.lua).
-- Also runs the behaviours some pieces switch on: blink_chase (step to a far target) and dig (carve out when trapped).

local function contains( list, name ) return string.find( list, ";" .. name .. ";", 1, true ) ~= nil end

-- Temporary status effects he hasn't adapted to become problems; ones he is immune to are removed at once.
-- Permanent effects (frames -1: perks, his own pieces) are never problems.
local function scan_effects( e, who )
	local immune, own, problems, drop = mh_get_str( e, "v2_immune_effects", "" ), mh_get_str( e, "v2_own_effects", "" ), {}, false
	mh2_each_effect( e, function( name, holder, comp )
		if contains( immune, name ) then drop = true
		elseif ComponentGetValue2( comp, "frames" ) ~= -1 and mh2_effect_is_problem( name, own ) then table.insert( problems, name ) end
	end )
	if drop then mh2_remove_effects( e, function( n ) return contains( immune, n ) end ) end
	for _, name in ipairs( problems ) do mh2_notice( e, { "effect:" .. name }, who ) end
end

function mh2_perceive_effects_player( p )
	if GameGetFrameNum() % 10 == 0 then scan_effects( p, "player" ) end
end

-- A target under a "can't be hurt" effect (Protection from all, the drone and alchemist shields).
function mh2_is_protected( t )
	local found = false
	mh2_each_effect( t, function( name ) if string.sub( name, 1, 14 ) == "PROTECTION_ALL" then found = true end end )
	return found
end

-- Called when he starts an attack: strip_protection removes "can't be hurt" from the target, and a protected target
-- is watched for v2_immune_check_frames to see whether the attack did anything.
function mh2_attack_started( me, target )
	if target == nil or target == 0 or not EntityGetIsAlive( target ) then return end
	if mh_get( me, "v2_strip", 0 ) == 1 then mh2_remove_effects( target, function( n ) return string.sub( n, 1, 14 ) == "PROTECTION_ALL" end ) end
	local dmc = EntityGetFirstComponent( target, "DamageModelComponent" )
	if dmc ~= nil and mh2_is_protected( target ) then
		mh_set( me, "v2_immune_target", target )
		mh_set( me, "v2_immune_hp", ComponentGetValue2( dmc, "hp" ) )
		mh_set( me, "v2_immune_at", GameGetFrameNum() + MAHORAGA_WORLD.v2_immune_check_frames )
	end
end

local function set_dig( me, on )
	local c = EntityGetFirstComponentIncludingDisabled( me, "CellEaterComponent", "mahoraga_v2dig" )
	if c == nil and on then
		c = EntityAddComponent2( me, "CellEaterComponent", { _tags = "mahoraga_v2dig", radius = 20, eat_dynamic_physics_bodies = true, ignored_material_tag = "[indestructible]" } )
	end
	if c ~= nil then EntitySetComponentIsEnabled( me, c, on ) end
end

-- 2.1: records an event (frame now) in the string var; true when this makes `need` events within window_frames
-- (the list then starts over). Frames are kept as "f;f;f".
function mh2_count_event( e, var, now, window_frames, need )
	local kept = {}
	for f in string.gmatch( mh_get_str( e, var, "" ), "[^;]+" ) do
		if now - tonumber( f ) <= window_frames then table.insert( kept, f ) end
	end
	table.insert( kept, tostring( now ) )
	if #kept >= need then
		mh_set_str( e, var, "" )
		return true
	end
	mh_set_str( e, var, table.concat( kept, ";" ) )
	return false
end

-- 2.1: the target staying above him, teleporting again and again, healing again and again.
local function watch_target( me, target, x, y, now, who )
	if target == nil or target == 0 or not EntityGetIsAlive( target ) then return end
	local W = MAHORAGA_WORLD
	local tx, ty = EntityGetTransform( target )
	if ty < y - W.v2_above_px then
		local since = mh_get( me, "v2_above_since", 0 )
		if since == 0 then mh_set( me, "v2_above_since", now )
		elseif now - since >= W.v2_above_seconds * 60 then
			mh2_notice( me, { "situation:above" }, who )
			mh_set( me, "v2_above_since", 0 )
		end
	else
		mh_set( me, "v2_above_since", 0 )
	end
	-- a jump in position between two checks (10 frames) far beyond running speed; a new target is not a jump
	local lx, ly = mh_get( me, "v2_last_tx", tx ), mh_get( me, "v2_last_ty", ty )
	if mh_get( me, "v2_last_target", 0 ) == target and ( tx - lx ) ^ 2 + ( ty - ly ) ^ 2 > W.v2_teleport_px ^ 2 then
		if mh2_count_event( me, "v2_tp_events", now, W.v2_teleport_window * 60, W.v2_teleport_count ) then
			mh2_notice( me, { "situation:teleport" }, who )
		end
	end
	local dmc = EntityGetFirstComponent( target, "DamageModelComponent" )
	if dmc ~= nil then
		local thp, tmax = ComponentGetValue2( dmc, "hp" ), ComponentGetValue2( dmc, "max_hp" )
		local last = mh_get( me, "v2_last_thp", thp )
		if mh_get( me, "v2_last_target", 0 ) == target and thp - last >= tmax * W.v2_heal_frac then
			if mh2_count_event( me, "v2_heal_events", now, W.v2_heal_window * 60, W.v2_heal_count ) then
				mh2_notice( me, { "situation:healing" }, who )
			end
		end
		mh_set( me, "v2_last_thp", thp )
	end
	mh_set( me, "v2_last_tx", tx )
	mh_set( me, "v2_last_ty", ty )
	mh_set( me, "v2_last_target", target )
end

function mh2_perceive( me, px, py, target, summon, attacking )
	local now, W = GameGetFrameNum(), MAHORAGA_WORLD
	local who = summon and "summon" or "boss"
	local x, y = EntityGetTransform( me )
	local d = math.sqrt( ( px - x ) ^ 2 + ( py - y ) ^ 2 )

	-- did the attack on a protected target do nothing?
	local check_at = mh_get( me, "v2_immune_at", 0 )
	if check_at > 0 and now >= check_at then
		mh_set( me, "v2_immune_at", 0 )
		local t = mh_get( me, "v2_immune_target", 0 )
		local dmc = t ~= 0 and EntityGetIsAlive( t ) and EntityGetFirstComponent( t, "DamageModelComponent" )
		if dmc and ComponentGetValue2( dmc, "hp" ) >= mh_get( me, "v2_immune_hp", 0 ) - 0.0001 and mh2_is_protected( t ) then
			mh2_notice( me, { "situation:immune_target" }, who )
		end
	end

	-- dig: carving out while trapped, for a moment
	if mh_get( me, "v2_dig_until", 0 ) > 0 and now >= mh_get( me, "v2_dig_until", 0 ) then
		mh_set( me, "v2_dig_until", 0 )
		set_dig( me, false )
	end

	if now % 10 ~= 0 then return end
	scan_effects( me, who )
	watch_target( me, target, x, y, now, who )

	-- fleeing: the player stays beyond v2_flee_distance and keeps getting farther for v2_flee_seconds (boss only)
	if not summon then
		local since = mh_get( me, "v2_flee_since", 0 )
		if d <= W.v2_flee_distance then
			mh_set( me, "v2_flee_since", 0 )
		elseif since == 0 then
			mh_set( me, "v2_flee_since", now )
			mh_set( me, "v2_flee_d", d )
		elseif now - since >= W.v2_flee_seconds * 60 then
			if d > mh_get( me, "v2_flee_d", d ) + 20 then mh2_notice( me, { "situation:flee" }, who ) end
			mh_set( me, "v2_flee_since", 0 )
		end
	end

	-- trapped: trying to reach a target 60-450 px away while barely moving for v2_stuck_seconds
	local sx, sy = mh_get( me, "v2_stuck_x", x ), mh_get( me, "v2_stuck_y", y )
	if attacking or d <= 60 or d > 450 or ( x - sx ) ^ 2 + ( y - sy ) ^ 2 > W.v2_stuck_px ^ 2 then
		mh_set( me, "v2_stuck_x", x )
		mh_set( me, "v2_stuck_y", y )
		mh_set( me, "v2_stuck_since", now )
	else
		local held = now - mh_get( me, "v2_stuck_since", now )
		if held >= W.v2_stuck_seconds * 60 then
			mh2_notice( me, { "situation:stuck" }, who )
			mh_set( me, "v2_stuck_since", now )
		end
		if held >= 60 and mh_get( me, "v2_dig", 0 ) == 1 then
			set_dig( me, true )
			mh_set( me, "v2_dig_until", now + 45 )
		end
	end

	-- blink_chase: a target farther than its distance for a second gets a step through space (every 3 s at most)
	local reach = mh_get( me, "v2_blink_chase", 0 )
	if reach > 0 and not attacking and d > reach then
		local far = mh_get( me, "v2_far_since", 0 )
		if far == 0 then mh_set( me, "v2_far_since", now )
		elseif now - far >= 60 and now >= mh_get( me, "v2_blink_ready", 0 ) then
			local side = ( px >= x ) and 1 or -1
			local nx, ny = px - side * 40, py + 6
			EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 20 )
			EntitySetTransform( me, nx, ny, 0, side, 1 )
			EntityLoad( "data/entities/particles/poof_white_appear.xml", nx, ny - 20 )
			mh_set( me, "v2_blink_ready", now + 180 )
			mh_set( me, "v2_far_since", 0 )
		end
	else
		mh_set( me, "v2_far_since", 0 )
	end
end
