dofile_once("mods/mahoraga/files/scripts/common.lua")

local me = GetUpdatedEntityID()
local now = GameGetFrameNum()
local x, y = EntityGetTransform( me )
local B = MAHORAGA_BOSS.mahoraga
local summon = mh_is_summon( me )   -- the Summon Mahoraga perk's ally: fights everything but the player

-- Wheel turning animation after an adaptation (boss_damage.lua sets wheel_spin).
do
	local spin = mh_get( me, "wheel_spin", -1000 )
	local t = now - spin
	local sprites = EntityGetComponent( me, "SpriteComponent", "mahoraga_wheel" )
	if sprites ~= nil and t >= 0 and t <= 40 then
		local img = B.wheel_sprite
		if t < 36 then img = "mods/mahoraga/files/gfx/wheel_" .. tostring( math.floor( t / 6 ) ) .. ".png" end
		ComponentSetValue2( sprites[1], "image_file", img )
		EntityRefreshSprite( me, sprites[1] )
	end
end

-- Adapting takes time (boss_damage.lua starts the countdowns): adapt to every kind whose countdown is over,
-- and keep the wheel turning while any is still running.
local v2 = mh_v2()   -- adaptive mode (2.0, Mod settings): v2/adapt.lua and v2/perceive.lua instead of the fixed list
if v2 then
	mh2_tick( me, summon and "summon" or "boss" )
else
	mh_tick_adapt_timers( me, function( e, t ) mh_apply_adaptation( e, t, summon and "summon" or "boss" ) end )
end
local turning = v2 and mh2_pending_count( me ) or mh_get( me, "adapt_pending", 0 )
if turning > 0 and now - mh_get( me, "wheel_spin", -1000 ) > 40 then mh_set( me, "wheel_spin", now ) end

local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )

-- Balance sliders (Mod settings) take effect right away: his health is rescaled whenever its slider moves,
-- and his contact damage follows the damage slider (every other attack reads mh_power when it fires).
if not summon and now % 10 == 0 then
	local want, applied = mh_balance( me, "hp" ), mh_get( me, "hp_factor", 1 )
	if math.abs( want - applied ) > 0.001 then
		local r = want / applied
		ComponentSetValue2( dmc, "max_hp", ComponentGetValue2( dmc, "max_hp" ) * r )
		ComponentSetValue2( dmc, "hp", ComponentGetValue2( dmc, "hp" ) * r )
		mh_set( me, "hp_factor", want )
	end
	local dmg = mh_balance( me, "damage" )
	if math.abs( dmg - mh_get( me, "damage_factor", 1 ) ) > 0.001 then
		mh_set( me, "damage_factor", dmg )
		local ai = EntityGetFirstComponentIncludingDisabled( me, "AnimalAIComponent" )
		if ai ~= nil then
			ComponentSetValue2( ai, "attack_melee_damage_min", B.contact_damage * mh_power( me ) )
			ComponentSetValue2( ai, "attack_melee_damage_max", B.contact_damage * mh_power( me ) )
		end
	end
end

local hp, max_hp = ComponentGetValue2( dmc, "hp" ), ComponentGetValue2( dmc, "max_hp" )
local phase = 1
if hp < max_hp * B.phase2_hp_frac then phase = 2 end
if phase == 2 and not summon and mh_get( me, "phase2_announced", 0 ) == 0 then
	mh_set( me, "phase2_announced", 1 )
	GamePrintImportant( "$animal_mahoraga", "The wheel spins faster..." )
	GamePlaySound( "data/audio/Desktop/event_cues.bank", "event_cues/angered_the_gods/create", x, y )
end

local player = mh_player()
if player == nil then return end
local px, py = EntityGetTransform( player )
py = py - 6

-- Your Mahoraga aims at the nearest enemy instead, keeps up with you and takes your adaptations.
local tgt = player   -- who he is fighting (adaptive mode watches it)
if summon then
	if EntityHasTag( me, "enemy" ) then mh_make_ally( me ) end
	if now % 30 == 0 then mh_summon_sync( me, player, "summon" ) end
	local target = mh_summon_target( me, x, y, 450 )
	tgt = target
	if target ~= nil then
		px, py = EntityGetTransform( target )
		py = py - 6
	elseif mh_get( me, "attack", 0 ) ~= 0 then
		px, py = mh_get( me, "aim_x", px ), mh_get( me, "aim_y", py )
	else
		if ( px - x ) ^ 2 + ( py - y ) ^ 2 > 260 * 260 then
			EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 20 )
			EntitySetTransform( me, px - 30, py )
			EntityLoad( "data/entities/particles/poof_white_appear.xml", px - 30, py - 20 )
		end
		return
	end
end

local ai = EntityGetFirstComponentIncludingDisabled( me, "AnimalAIComponent" )
local cdc = EntityGetFirstComponent( me, "CharacterDataComponent" )

local function set_ai( on ) if ai ~= nil then EntitySetComponentIsEnabled( me, ai, on ) end end
local function face( tx ) local _, _, _, sx = EntityGetTransform( me ); EntitySetTransform( me, x, y, 0, ( tx < x ) and -1 or 1, 1 ) end
local function sound( a ) GamePlaySound( a.sound_bank, a.sound_event, x, y ) end
-- Escape mode: the chaser runs straight at the player through everything (a dig component carves the way)
-- until he is within escape_fight_distance, then fights as usual.
if mh_get( me, "chaser", 0 ) == 1 then
	local dig = EntityGetFirstComponentIncludingDisabled( me, "CellEaterComponent", "mahoraga_dig" )
	local tx, ty = px, py + 6
	local d = math.sqrt( ( tx - x ) ^ 2 + ( ty - y ) ^ 2 ) + 0.01
	local traveling = mh_get( me, "traveling", 0 ) == 1
	local far = MAHORAGA_WORLD.escape_fight_distance
	if mh_get( me, "attack", 0 ) == 0 and ( d > far or ( traveling and d > far * 0.6 ) ) then
		if not traveling then
			mh_set( me, "traveling", 1 )
			set_ai( false )
		end
		if dig ~= nil then EntitySetComponentIsEnabled( me, dig, true ) end
		local sp = MAHORAGA_WORLD.escape_run_speed
		EntitySetTransform( me, x + ( tx - x ) / d * sp, y + ( ty - y ) / d * sp, 0, ( tx < x ) and -1 or 1, 1 )
		if cdc ~= nil then ComponentSetValue2( cdc, "mVelocity", 0, 0 ) end
		if now % 30 == 0 then GamePlayAnimation( me, "run", 10 ) end
		return
	elseif traveling then
		mh_set( me, "traveling", 0 )
		set_ai( true )
		if dig ~= nil then EntitySetComponentIsEnabled( me, dig, false ) end
	end
end

-- Adapted to drowning: in water he swims straight at his target instead of floundering.
if cdc ~= nil and mh_get( me, "adapted_drowning", 0 ) == 1 and mh_get( me, "attack", 0 ) == 0 then
	local cpc = EntityGetFirstComponent( me, "CharacterPlatformingComponent" )
	if cpc ~= nil and ComponentGetValue2( cpc, "mFramesSwimming" ) > 0 then
		local d = math.sqrt( ( px - x ) ^ 2 + ( py - y ) ^ 2 ) + 0.01
		ComponentSetValue2( cdc, "mVelocity", ( px - x ) / d * 140, ( py - y ) / d * 140 )
	end
end

-- attack animations (attacks sheet, animation column) go back to "stand" when they end, so the AI's walk/jump take over again
local function anim( name ) GamePlayAnimation( me, name, 10, "stand", 0 ) end
local power = mh_power( me )
local W = MAHORAGA_WORLD
local beat_fields = mh_get( me, "defense_fields", 0 ) == 1        -- untag
local beat_protections = mh_get( me, "defense_protections", 0 ) == 1   -- pierce
local beat_evasion = mh_get( me, "defense_evasion", 0 ) == 1      -- haste
local attack_mult = 1   -- the running attack's damage_mult (set once the attack is known, below)
local radius_mult = mh_radius_mult( me )
-- adaptive mode pieces (2.1): more projectiles in fans and rings, homing shots, a status effect on his hits
local extra = v2 and mh_get( me, "v2_extra_shots", 0 ) or 0
local function many( n ) return n > 1 and n + extra or n end
local homing = v2 and mh_get( me, "v2_homing", 0 ) == 1
local NO_HOMING = { hold_above = true, sweep_beam = true, spin_ring = true, ground_line = true }
local shot_homes = true   -- false while an attack whose shape homing would break is running (set below)
local hit_file = v2 and mh2_hit_effect_file( me ) or ""
-- any projectile file: his own (shoot) or a spell he copied from the player (adaptive mode)
local function shoot_file( file, sx, sy, vx, vy )
	if beat_evasion then vx, vy = vx * W.haste_speed_mult, vy * W.haste_speed_mult end
	local e = shoot_projectile( me, file, sx, sy, vx, vy )
	mh_scale_projectile( e, power * attack_mult )
	if e ~= nil and radius_mult ~= 1 then   -- adaptive mode: his blasts grow with each adaptation
		local pc = EntityGetFirstComponentIncludingDisabled( e, "ProjectileComponent" )
		local r = pc ~= nil and ComponentObjectGetValue2( pc, "config_explosion", "explosion_radius" ) or 0
		if r > 0 then ComponentObjectSetValue2( pc, "config_explosion", "explosion_radius", r * radius_mult ) end
	end
	-- only shots that fly: blasts, the still black hole and the beam, ring and ice line keep their shape
	if e ~= nil and homing and shot_homes and vx * vx + vy * vy > 100 * 100 then
		EntityAddComponent2( e, "HomingComponent", { target_tag = summon and "enemy" or "player_unit", homing_targeting_coeff = 30, detect_distance = 350, homing_velocity_multiplier = 1 } )
	end
	if e ~= nil and hit_file ~= "" then
		local pc = EntityGetFirstComponentIncludingDisabled( e, "ProjectileComponent" )
		if pc ~= nil then ComponentSetValue2( pc, "damage_game_effect_entities", ( ComponentGetValue2( pc, "damage_game_effect_entities" ) or "" ) .. hit_file .. "," ) end
	end
	if e ~= nil and beat_fields then EntityRemoveTag( e, "projectile" ) end   -- repulsion and slowing fields look for this tag
	if e ~= nil and beat_protections then
		-- part of the hit also lands as curse damage, which no protection perk covers
		local pc = EntityGetFirstComponentIncludingDisabled( e, "ProjectileComponent" )
		if pc ~= nil then
			local total = ( ComponentGetValue2( pc, "damage" ) or 0 ) + ( ComponentObjectGetValue2( pc, "config_explosion", "damage" ) or 0 )
			for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
				local fld = MAHORAGA_ADAPT[t].field
				if not MH_NOT_PROJECTILE_FIELD[ fld ] and fld ~= "curse" then total = total + ( ComponentObjectGetValue2( pc, "damage_by_type", fld ) or 0 ) end
			end
			local curse = ComponentObjectGetValue2( pc, "damage_by_type", "curse" ) or 0
			ComponentObjectSetValue2( pc, "damage_by_type", "curse", curse + total * W.pierce_curse_frac )
		end
	end
	if summon and e ~= nil then
		local pc = EntityGetFirstComponentIncludingDisabled( e, "ProjectileComponent" )
		if pc ~= nil then
			ComponentSetValue2( pc, "never_hit_player", true )
			-- explosions ignore herds and would hurt the player: the blast keeps its look and digging,
			-- and summon_blast.lua deals its damage to everyone else when the projectile ends
			local dmg = ComponentObjectGetValue2( pc, "config_explosion", "damage" ) or 0
			if dmg > 0 then
				ComponentObjectSetValue2( pc, "config_explosion", "damage", 0 )
				mh_set( e, "blast_damage", dmg )
				mh_set( e, "blast_radius", ComponentObjectGetValue2( pc, "config_explosion", "explosion_radius" ) or 0 )
				mh_set( e, "blast_owner", me )
				EntityAddComponent2( e, "LuaComponent", {
					script_source_file = "mods/mahoraga/files/scripts/summon_blast.lua",
					execute_every_n_frame = -1,
					execute_on_removed = true,
				} )
			end
		end
	end
	return e
end
local function shoot( pid, sx, sy, vx, vy ) return shoot_file( MAHORAGA_PROJECTILES[ pid ].file, sx, sy, vx, vy ) end
-- area damage dealt by script (punch, earthquake): with pierce, part of it also lands as curse damage
local function hurt( e, amount, dtype, msg, ix, iy )
	EntityInflictDamage( e, amount, dtype, msg, "NORMAL", ix, iy, me )
	if hit_file ~= "" and not ( summon and mh_is_ally( e, player ) ) then LoadGameEffectEntityTo( e, hit_file ) end
	if beat_protections then EntityInflictDamage( e, amount * W.pierce_curse_frac, "DAMAGE_CURSE", "$damage_curse", "NONE", 0, 0, me ) end
end
local function unlocked( a )
	if a.behavior == "copied" then return v2 and mh_get_str( me, "v2_copies", "" ) ~= "" end
	if v2 then return a.unlock == "" or mh_get( me, "unlocked_" .. a.id, 0 ) == 1 end   -- attack pieces unlock them
	if a.unlock == "" then return true end
	if string.sub( a.unlock, 1, 8 ) == "defense:" then return mh_get( me, "defense_" .. string.sub( a.unlock, 9 ), 0 ) == 1 end
	return mh_get( me, "adapted_" .. a.unlock, 0 ) == 1
end

-- Adapting to defenses: while he is attacking the player, he watches their health. If the adapt_seconds of the defense he would study next
-- pass from his first attack without the player losing any, he studies how (defenses sheet). Only the boss.
if not summon then
	local pdmc = EntityGetFirstComponent( player, "DamageModelComponent" )
	if pdmc ~= nil then
		local php = ComponentGetValue2( pdmc, "hp" )
		if php < mh_get( me, "seen_player_hp", php ) - 0.0001 then mh_set( me, "futile_since", 0 ) end
		mh_set( me, "seen_player_hp", php )
	end
	if ( px - x ) ^ 2 + ( py - y ) ^ 2 > 450 * 450 then mh_set( me, "futile_since", 0 ) end   -- not fighting
	local since = mh_get( me, "futile_since", 0 )
	local next_def = since > 0 and mh_next_defense( me, player ) or nil
	if next_def ~= nil and now - since >= MAHORAGA_DEFENSES[ next_def ].adapt_seconds * 60 * mh_adapt_time_factor( me ) then
		mh_set( me, "futile_since", 0 )
		if v2 then mh2_notice( me, { "defense:" .. next_def }, "boss" )
		elseif mh_adapt_to_defense( me, player ) ~= nil then return end
	end
end-- Your Mahoraga's blasts can't hurt the player (summon_blast.lua), but fire burns anyone:
-- he holds back Giant Napalm while the player is inside its fire circle.
local function safe_for_player( a )
	if not summon then return true end
	local p = MAHORAGA_PROJECTILES[ a.projectile ]
	if not string.find( p.load_entities, "circle_fire", 1, true ) then return true end
	local ppx, ppy = EntityGetTransform( player )
	return ( ppx - px ) ^ 2 + ( ppy - py ) ^ 2 > 160 * 160
end

-- Adaptive mode: situations and status effects (v2/perceive.lua), and the blink/dig behaviours his pieces switched on.
if v2 then
	mh2_perceive( me, px, py, tgt, summon, mh_get( me, "attack", 0 ) ~= 0 )
	mh2_body_tick( me, summon, player )   -- regen, aura, trail, reflect (v2/body.lua)
end

-- Holy Shower keeps falling for its whole duration, alongside his other attacks.
do
	local until_f = mh_get( me, "rain_until", 0 )
	if now < until_f then
		local a = MAHORAGA_ATTACKS[ MAHORAGA_ATTACKS_ORDER[ mh_get( me, "rain_attack", 1 ) ] ]
		if ( until_f - now ) % a.repeat_gap_frames == 0 then
			local p = MAHORAGA_PROJECTILES[ a.projectile ]
			SetRandomSeed( now, x + me )
			for i = 1, a.count do
				local lx = px + Random( -a.area, a.area )
				-- start just under the ceiling so the lance falls through open air
				local hit, hx, hy = RaytracePlatforms( lx, py, lx, py - 240 )
				local ly = hit and ( hy + 8 ) or ( py - 240 )
				shoot( a.projectile, lx, ly, Random( -10, 10 ), p.speed )
			end
		end
	end
end

-- Current attack state
local cur = mh_get( me, "attack", 0 )          -- index into MAHORAGA_ATTACKS_ORDER, 0 = none
local started = mh_get( me, "attack_start", 0 )

local function start_attack( pick )
	local a = MAHORAGA_ATTACKS[ MAHORAGA_ATTACKS_ORDER[ pick ] ]
	local cd = a.cooldown_frames
	if phase == 2 then cd = cd * B.phase2_cooldown_mult end
	if beat_evasion then cd = cd * W.haste_cooldown_mult end
	if v2 then cd = cd * mh_get( me, "v2_cooldown", 1 ) end   -- cooldown pieces (2.1)
	if not summon then
		-- the futility clock starts with his first attack since he last hurt the player; adapted to shields, every attack drains them
		if mh_get( me, "futile_since", 0 ) == 0 then mh_set( me, "futile_since", now ) end
		if mh_get( me, "defense_shield", 0 ) == 1 then
			for _, child in ipairs( EntityGetAllChildren( player ) or {} ) do
				for _, sc in ipairs( EntityGetComponentIncludingDisabled( child, "EnergyShieldComponent" ) or {} ) do
					ComponentSetValue2( sc, "energy", 0 )
				end
			end
		end
	end
	if v2 then mh2_attack_started( me, tgt ) end
	mh_set( me, "ready_" .. a.id, now + cd )
	mh_set( me, "attack", pick )
	mh_set( me, "attack_start", now )
	mh_set( me, "aim_x", px )
	mh_set( me, "aim_y", py )
	set_ai( false )
	face( px )
	GamePlayAnimation( me, "windup", 10 )   -- holds the sword pulled back until the attack goes off
	if a.warning ~= "" and not summon then GamePrint( a.warning ) end
end

if cur == 0 then
	if now < mh_get( me, "next_think", 0 ) then return end
	mh_set( me, "next_think", now + B.attack_think_frames )
	local dist = math.sqrt( ( px - x ) ^ 2 + ( py - y ) ^ 2 )
	if dist > 450 then return end
	local choices = {}
	for i, id in ipairs( MAHORAGA_ATTACKS_ORDER ) do
		local a = MAHORAGA_ATTACKS[ id ]
		if a.phase <= phase and unlocked( a ) and safe_for_player( a ) and dist >= a.range_min and dist <= a.range_max and now >= mh_get( me, "ready_" .. id, 0 ) then
			table.insert( choices, i )
		end
	end
	if #choices == 0 then return end
	SetRandomSeed( now + x, y + me )
	start_attack( choices[ Random( 1, #choices ) ] )
	return
end

local a = MAHORAGA_ATTACKS[ MAHORAGA_ATTACKS_ORDER[ cur ] ]
attack_mult = a.damage_mult
shot_homes = not NO_HOMING[ a.behavior ]
local t = now - started
local ax, ay = mh_get( me, "aim_x", px ), mh_get( me, "aim_y", py )
local sx, sy = x, y - 26

local function finish()
	mh_set( me, "attack", 0 )
	set_ai( true )
end

if t < a.windup_frames then
	-- telegraph: stand still and glow
	if cdc ~= nil then local vx, vy = ComponentGetValue2( cdc, "mVelocity" ); ComponentSetValue2( cdc, "mVelocity", vx * 0.8, vy ) end
	return
end
local at = t - a.windup_frames

if a.behavior == "fan_at_target" then
	if at == 0 then
		sound( a )
		anim( a.animation )
		local base = math.atan2( ay - sy, ax - sx )
		local spd = MAHORAGA_PROJECTILES[ a.projectile ].speed
		local n = many( a.count )
		for i = 1, n do
			local off = 0
			if n > 1 then off = ( ( i - 1 ) / ( n - 1 ) - 0.5 ) * math.rad( a.spread_deg ) end
			shoot( a.projectile, sx, sy, math.cos( base + off ) * spd, math.sin( base + off ) * spd )
		end
	end
	if at > 12 then finish() end

elseif a.behavior == "leap_then_blast" then
	if at == 0 and cdc ~= nil then
		local dx = math.max( -220, math.min( 220, ( ax - x ) * 1.6 ) )
		ComponentSetValue2( cdc, "mVelocity", dx, -260 )
		GamePlayAnimation( me, "jump_up", 10 )
	end
	local grounded = cdc ~= nil and ComponentGetValue2( cdc, "is_on_ground" )
	if ( at > 8 and grounded ) or at > 100 then
		sound( a )
		anim( a.animation )
		shoot( "slam_blast", x, y - 2, 0, 0 )
		local spd = MAHORAGA_PROJECTILES[ a.projectile ].speed
		for i = 1, a.count do
			local ang = -math.pi * 0.5 + ( ( i - 1 ) / ( a.count - 1 ) - 0.5 ) * math.rad( a.spread_deg )
			shoot( a.projectile, x, y - 8, math.cos( ang ) * spd, math.sin( ang ) * spd )
		end
		GameScreenshake( 40, x, y )
		finish()
	end

elseif a.behavior == "dash_digging" then
	local dir = mh_get( me, "dash_dir", 0 )
	if at == 0 then
		dir = math.atan2( ay - sy, ax - x )
		mh_set( me, "dash_dir", dir )
		sound( a )
	end
	if at % 16 == 0 then anim( a.animation ) end   -- the 4-frame charge loop lasts ~17 frames
	if cdc ~= nil then ComponentSetValue2( cdc, "mVelocity", math.cos( dir ) * 320, math.sin( dir ) * 320 - 20 ) end
	if at % a.repeat_gap_frames == 0 then
		shoot( a.projectile, x + math.cos( dir ) * 14, y - 16 + math.sin( dir ) * 14, 0, 0 )
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end

elseif a.behavior == "ring" then
	if at % a.repeat_gap_frames == 0 and at < a.repeats * a.repeat_gap_frames then
		sound( a )
		anim( a.animation )
		local spd = MAHORAGA_PROJECTILES[ a.projectile ].speed
		local n = many( a.count )
		local rot = ( at / a.repeat_gap_frames ) * math.pi / n
		for i = 1, n do
			local ang = rot + ( i - 1 ) * math.rad( a.spread_deg ) / n
			shoot( a.projectile, x, y - 26, math.cos( ang ) * spd, math.sin( ang ) * spd )
		end
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end
elseif a.behavior == "lob_at_target" then
	-- thrown in an arc that lands on where the player stood
	if at == 0 then
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		local T = 0.9
		for i = 1, a.count do
			local tx = ax + ( i - ( a.count + 1 ) * 0.5 ) * a.spread_deg   -- spread_deg is px apart for throws
			local vx = ( tx - sx ) / T
			local vy = ( ay - sy ) / T - 0.5 * p.gravity_y * T
			shoot( a.projectile, sx, sy, vx, vy )
		end
	end
	if at > 12 then finish() end

elseif a.behavior == "blast_at_self" then
	-- one blast at Mahoraga (or offset_x in front of him); damage types other than
	-- explosion are dealt to everything caught in the blast
	if at == 0 then
		sound( a )
		anim( a.animation )
		local dir = ( ax < x ) and -1 or 1
		local bx, by = x + dir * a.offset_x, y - 20
		shoot( a.projectile, bx, by, 0, 0 )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		if p.damage_type ~= "explosion" and p.damage > 0 then
			local dtype = "DAMAGE_" .. string.upper( p.damage_type )
			for _, e in ipairs( EntityGetInRadiusWithTag( bx, by, p.explosion_radius * radius_mult, "mortal" ) or {} ) do
				if e ~= me and not ( summon and mh_is_ally( e, player ) ) then
					hurt( e, p.damage * power, dtype, MAHORAGA_ADAPT[ p.damage_type ].message_key, dir * 40, -30 )
					if p.damage_type == "electricity" then LoadGameEffectEntityTo( e, "data/entities/misc/effect_electricity.xml" ) end
				end
			end
		end
		GameScreenshake( math.min( 100, p.explosion_radius ), bx, by )
	end
	if at > 20 then finish() end

elseif a.behavior == "cut_storm" then
	-- World Cutting Slash: waves of huge white cuts crossing the area around the target at random angles
	if at % a.repeat_gap_frames == 0 and at < a.repeats * a.repeat_gap_frames then
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		local reach = p.speed * p.lifetime / 60
		SetRandomSeed( now + me, x - at )
		for i = 1, a.count do
			local cx, cy = ax + Random( -a.area, a.area ), ay + Random( -a.area, a.area ) * 0.6
			local ang = Random( 0, 359 ) * math.pi / 180
			local dx, dy = math.cos( ang ), math.sin( ang )
			shoot( a.projectile, cx - dx * reach * 0.5, cy - dy * reach * 0.5, dx * p.speed, dy * p.speed )
		end
		GameScreenshake( 25, ax, ay )
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end

elseif a.behavior == "hold_above" then
	-- Omega Black Hole: a giant black hole hangs still above his head for its lifetime
	if at == 0 then
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		local e = shoot( a.projectile, x, y - a.offset_x, 0, 0 )
		if e ~= nil then
			local pc = EntityGetFirstComponentIncludingDisabled( e, "ProjectileComponent" )
			if pc ~= nil then ComponentSetValue2( pc, "lifetime", p.lifetime ) end
			local vc = EntityGetFirstComponentIncludingDisabled( e, "VelocityComponent" )
			if vc ~= nil then
				ComponentSetValue2( vc, "mVelocity", 0, 0 )
				ComponentSetValue2( vc, "gravity_y", 0 )
				ComponentSetValue2( vc, "air_friction", 20 )
			end
			for _, ad in ipairs( EntityGetComponent( e, "AreaDamageComponent" ) or {} ) do
				ComponentSetValue2( ad, "damage_per_frame", p.damage * power )
				if summon then ComponentSetValue2( ad, "entities_with_tag", "enemy" ) end
			end
		end
	end
	if at > 20 then finish() end

elseif a.behavior == "earthquake" then
	-- Earthquake: waves that shake the screen, crack the ground and hit everything standing in the area
	if at % a.repeat_gap_frames == 0 and at < a.repeats * a.repeat_gap_frames then
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		GameScreenshake( 80, x, y )
		if at == 0 then EntityLoad( "data/entities/projectiles/deck/crumbling_earth_effect.xml", x, y - 60 ) end
		SetRandomSeed( now + me, y + at )
		for i = 1, a.count do
			local cx = x + Random( -a.area, a.area )
			local hit, hx, hy = RaytracePlatforms( cx, y - 30, cx, y + 120 )
			if hit then EntityLoad( "mods/mahoraga/files/entities/crack.xml", cx, hy ) end
		end
		for _, e in ipairs( EntityGetInRadiusWithTag( x, y, a.area, "mortal" ) or {} ) do
			if e ~= me and not ( summon and mh_is_ally( e, player ) ) then
				local ex, ey = EntityGetTransform( e )
				if math.abs( ey - y ) < 60 then
					hurt( e, p.damage * power, "DAMAGE_PHYSICS_HIT", MAHORAGA_ADAPT.physics_hit.message_key, 0, -60 )
				end
			end
		end
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end

elseif a.behavior == "blink_strike" then
	if at == 0 then
		local side = ( ax >= x ) and 1 or -1            -- he comes out on the far side of the target
		local nx, ny = ax + side * a.offset_x, ay + 6
		EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 20 )
		EntitySetTransform( me, nx, ny, 0, -side, 1 )
		EntityLoad( "data/entities/particles/poof_white_appear.xml", nx, ny - 20 )
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		local bx, by = nx, ny - 26
		local base = math.atan2( ay - by, ax - bx )
		local n = many( a.count )
		for i = 1, n do
			local off = ( n > 1 ) and ( ( ( i - 1 ) / ( n - 1 ) - 0.5 ) * math.rad( a.spread_deg ) ) or 0
			shoot( a.projectile, bx, by, math.cos( base + off ) * p.speed, math.sin( base + off ) * p.speed )
		end
	end
	if at > 14 then finish() end

elseif a.behavior == "copied" then
	-- a spell copied from the player, never fired back as it came: in a fan, a ring, a rain or after a blink
	if at == 0 then
		local files = {}
		for f in string.gmatch( mh_get_str( me, "v2_copies", "" ), "[^\n]+" ) do table.insert( files, f ) end
		SetRandomSeed( now + me, x - y )
		local file, pattern, spd = files[ Random( 1, #files ) ], Random( 1, 4 ), 260
		sound( a )
		anim( a.animation )
		local function fan( bx, by, n, deg )
			local base = math.atan2( ay - by, ax - bx )
			for i = 1, n do
				local off = ( ( i - 1 ) / ( n - 1 ) - 0.5 ) * math.rad( deg )
				shoot_file( file, bx, by, math.cos( base + off ) * spd, math.sin( base + off ) * spd )
			end
		end
		if pattern == 1 then
			fan( sx, sy, many( 5 ), 40 )
		elseif pattern == 2 then
			local m = many( 12 ); for i = 1, m do local ang = i * 2 * math.pi / m; shoot_file( file, sx, sy, math.cos( ang ) * spd, math.sin( ang ) * spd ) end
		elseif pattern == 3 then
			for i = 1, 8 do shoot_file( file, ax + Random( -120, 120 ), ay - 160, Random( -10, 10 ), spd ) end
		else
			local side = ( ax >= x ) and 1 or -1
			local nx, ny = ax + side * 34, ay + 6
			EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 20 )
			EntitySetTransform( me, nx, ny, 0, -side, 1 )
			EntityLoad( "data/entities/particles/poof_white_appear.xml", nx, ny - 20 )
			fan( nx, ny - 26, many( 3 ), 30 )
		end
	end
	if at > 20 then finish() end

elseif a.behavior == "rain" then
	if at == 0 then
		sound( a )
		anim( a.animation )
		mh_set( me, "rain_attack", cur )
		mh_set( me, "rain_until", now + a.repeats * a.repeat_gap_frames )
	end
	if at > 10 then finish() end

-- 2.1 attacks (adaptive mode, learned through attack pieces)
elseif a.behavior == "sweep_beam" then
	-- Wheel Ray: a beam of light from his hand sweeping 90 degrees across where the target stood
	if at % a.repeat_gap_frames == 0 and at < a.repeats * a.repeat_gap_frames then
		if at == 0 then sound( a ) end
		anim( a.animation )
		local step = at / a.repeat_gap_frames
		local ang = math.atan2( ay - sy, ax - sx ) + math.rad( -45 + 90 * step / math.max( 1, a.repeats - 1 ) )
		local dx, dy = math.cos( ang ), math.sin( ang )
		for i = 1, many( a.count ) do shoot( a.projectile, sx + dx * 14 * i, sy + dy * 14 * i, dx, dy ) end
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end

elseif a.behavior == "sky_drop" then
	-- Sky Fall: up into the sky, then down on the target in a streak of light, bursting where he lands
	local falling = mh_get( me, "sky_fall_at", 0 )
	if at == 0 then
		mh_set( me, "sky_fall_at", 0 )
		if cdc ~= nil then ComponentSetValue2( cdc, "mVelocity", 0, -420 ) end
		GamePlayAnimation( me, "jump_up", 10 )
	elseif falling == 0 then
		local vy = 0
		if cdc ~= nil then vy = select( 2, ComponentGetValue2( cdc, "mVelocity" ) ) end
		if ( at >= 8 and vy >= 0 ) or at >= 40 then
			mh_set( me, "sky_fall_at", at )
			local fx = x
			if RaytracePlatforms( x, y - 46, x, y - 106 ) then   -- a low ceiling: he steps through space above the target
				EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 20 )
				EntitySetTransform( me, ax, ay - 200 )
				EntityLoad( "data/entities/particles/poof_white_appear.xml", ax, ay - 220 )
				fx = ax
			end
			if cdc ~= nil then ComponentSetValue2( cdc, "mVelocity", math.max( -300, math.min( 300, ( ax - fx ) * 2 ) ), 520 ) end
		end
	else
		if at % 3 == 0 then EntityLoad( "mods/mahoraga/files/entities/fx_sky_trail.xml", x, y - 10 ) end
		local grounded = cdc ~= nil and ComponentGetValue2( cdc, "is_on_ground" )
		if ( grounded and at > falling + 4 ) or at > 120 then
			sound( a )
			anim( a.animation )
			shoot( a.projectile, x, y - 2, 0, 0 )
			GameScreenshake( 60, x, y )
			mh_set( me, "sky_fall_at", 0 )
			finish()
		end
	end

elseif a.behavior == "spin_ring" then
	-- Spinning Cut: blades whirl around him on two rings, hitting everything close
	if at % a.repeat_gap_frames == 0 and at < a.repeats * a.repeat_gap_frames then
		sound( a )
		anim( a.animation )
		local n = many( a.count )
		local spd = MAHORAGA_PROJECTILES[ a.projectile ].speed
		for i = 1, n do
			local ang = at * 0.15 + ( i - 1 ) * 2 * math.pi / n
			local r = ( i % 2 == 0 ) and 55 or 30
			shoot( a.projectile, x + math.cos( ang ) * r, y - 20 + math.sin( ang ) * r, -math.sin( ang ) * spd, math.cos( ang ) * spd )
		end
	end
	if at >= a.repeats * a.repeat_gap_frames then finish() end

elseif a.behavior == "chain_pull" then
	-- Wheel Chain: a hook flies at the target on a golden chain; if it reaches the target, the chain drags it to him
	local hook = mh_get( me, "chain_hook", 0 )
	if at == 0 then
		sound( a )
		anim( a.animation )
		local p = MAHORAGA_PROJECTILES[ a.projectile ]
		local ang = math.atan2( ay - sy, ax - sx )
		hook = shoot( a.projectile, sx, sy, math.cos( ang ) * p.speed, math.sin( ang ) * p.speed ) or 0
		mh_set( me, "chain_hook", hook )
		mh_set( me, "chain_hx", sx )
		mh_set( me, "chain_hy", sy )
	end
	local hx, hy = mh_get( me, "chain_hx", sx ), mh_get( me, "chain_hy", sy )
	local alive = hook ~= 0 and EntityGetIsAlive( hook )
	if alive then
		hx, hy = EntityGetTransform( hook )
		mh_set( me, "chain_hx", hx )
		mh_set( me, "chain_hy", hy )
		local d = math.sqrt( ( hx - sx ) ^ 2 + ( hy - sy ) ^ 2 ) + 0.01
		for s = 10, d, 10 do EntityLoad( "mods/mahoraga/files/entities/fx_chain_link.xml", sx + ( hx - sx ) * s / d, sy + ( hy - sy ) * s / d ) end
	end
	-- the hook dies on whatever it hits: if that was the target (or it is right there), pull
	local victim = tgt
	local caught = false
	if victim ~= nil and victim ~= 0 and EntityGetIsAlive( victim ) and not ( summon and mh_is_ally( victim, player ) ) then
		local vx, vy = EntityGetTransform( victim )
		caught = ( vx - hx ) ^ 2 + ( vy - 6 - hy ) ^ 2 < ( alive and 14 or 24 ) ^ 2
		if caught then
			local vd = math.sqrt( ( x - vx ) ^ 2 + ( y - vy ) ^ 2 ) + 0.01
			local vcd = EntityGetFirstComponent( victim, "CharacterDataComponent" )
			if vcd ~= nil then ComponentSetValue2( vcd, "mVelocity", ( x - vx ) / vd * 380, ( y - vy ) / vd * 380 - 60 ) end
		end
	end
	if caught or not alive or at >= 40 then
		if alive then EntityKill( hook ) end
		mh_set( me, "chain_hook", 0 )
		finish()
	end

elseif a.behavior == "ground_line" then
	-- Ice Lances: spikes of ice burst from the floor one after another, from him to the target
	local n = many( a.count )
	if at % a.repeat_gap_frames == 0 and at < n * a.repeat_gap_frames then
		local i = at / a.repeat_gap_frames + 1
		if i == 1 then sound( a ); anim( a.animation ) end
		local dir = ( ax < x ) and -1 or 1
		local dist = math.min( a.range_max, math.abs( ax - x ) + 30 )
		local lx = x + dir * i * dist / n
		local hit, _, hy = RaytracePlatforms( lx, y - 20, lx, y + 60 )
		local fy = hit and hy or y
		shoot( a.projectile, lx, fy + 4, 0, -MAHORAGA_PROJECTILES[ a.projectile ].speed )
		for _, e in ipairs( EntityGetInRadiusWithTag( lx, fy - 16, 14, "mortal" ) or {} ) do
			if e ~= me and not mh2_is_mahoraga( e ) and not ( summon and mh_is_ally( e, player ) ) then
				local c = GetGameEffectLoadTo( e, "FROZEN", false )
				if c ~= nil then ComponentSetValue2( c, "frames", 30 ) end
			end
		end
	end
	if at >= n * a.repeat_gap_frames then finish() end

elseif a.behavior == "seal_strike" then
	-- Sealed Wound: a close blow that leaves a curse mark; what bears it can't heal for a while
	if at == 0 then
		sound( a )
		anim( a.animation )
		local dir = ( ax < x ) and -1 or 1
		for _, e in ipairs( EntityGetInRadiusWithTag( x + dir * 25, y - 20, 35, "mortal" ) or {} ) do
			if e ~= me and not mh2_is_mahoraga( e ) and not ( summon and mh_is_ally( e, player ) ) then
				hurt( e, 1.2 * power, "DAMAGE_CURSE", "$damage_curse", dir * 30, -20 )
				local c = GetGameEffectLoadTo( e, "NO_HEAL", false )
				if c ~= nil then ComponentSetValue2( c, "frames", 480 ) end
				local ex, ey = EntityGetTransform( e )
				EntityLoad( "mods/mahoraga/files/entities/fx_seal.xml", ex, ey - 12 )
			end
		end
	end
	if at > 14 then finish() end
else
	finish()
end
