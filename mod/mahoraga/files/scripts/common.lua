dofile_once("data/scripts/lib/utilities.lua")
dofile_once("mods/mahoraga/files/generated/boss_data.lua")
dofile_once("mods/mahoraga/files/generated/attack_data.lua")
dofile_once("mods/mahoraga/files/generated/projectile_data.lua")
dofile_once("mods/mahoraga/files/generated/adaptation_data.lua")
dofile_once("mods/mahoraga/files/generated/world_data.lua")
dofile_once("mods/mahoraga/files/generated/defense_data.lua")
dofile_once("mods/mahoraga/files/generated/shrine_data.lua")

-- Per-entity values kept in VariableStorageComponents so they survive save/load.
function mh_get( entity_id, name, default )
	local comps = EntityGetComponentIncludingDisabled( entity_id, "VariableStorageComponent" ) or {}
	for _, c in ipairs( comps ) do
		if ComponentGetValue2( c, "name" ) == name then
			return ComponentGetValue2( c, "value_float" )
		end
	end
	return default
end

function mh_set( entity_id, name, value )
	local comps = EntityGetComponentIncludingDisabled( entity_id, "VariableStorageComponent" ) or {}
	for _, c in ipairs( comps ) do
		if ComponentGetValue2( c, "name" ) == name then
			ComponentSetValue2( c, "value_float", value )
			return
		end
	end
	EntityAddComponent2( entity_id, "VariableStorageComponent", { name = name, value_float = value } )
end

-- Text values (lists of adaptation keys), same lookup as mh_get/mh_set.
function mh_get_str( entity_id, name, default )
	for _, c in ipairs( EntityGetComponentIncludingDisabled( entity_id, "VariableStorageComponent" ) or {} ) do
		if ComponentGetValue2( c, "name" ) == name then return ComponentGetValue2( c, "value_string" ) end
	end
	return default
end

function mh_set_str( entity_id, name, value )
	for _, c in ipairs( EntityGetComponentIncludingDisabled( entity_id, "VariableStorageComponent" ) or {} ) do
		if ComponentGetValue2( c, "name" ) == name then
			ComponentSetValue2( c, "value_string", value )
			return
		end
	end
	EntityAddComponent2( entity_id, "VariableStorageComponent", { name = name, value_string = value } )
end

-- Fields that are not damage_by_type entries of a projectile (they work another way).
MH_NOT_PROJECTILE_FIELD = { projectile = true, drowning = true, material = true }

-- Which adaptation row a hit belongs to: from Noita's damage message (or one of its aliases: most curse sources
-- name themselves, like "$damage_sun"), then from the strongest damage type of the projectile that caused it,
-- then from the frame the game last dealt material (lava, acid...) or physics damage to the victim.
local by_message, translated = nil, nil
function mh_damage_type( message, projectile_id, victim )
	if message ~= nil and message ~= "" then
		if by_message == nil then
			by_message = {}
			for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
				local row = MAHORAGA_ADAPT[t]
				by_message[ row.message_key ] = t
				for alias in string.gmatch( row.aliases, "[^,]+" ) do by_message[ alias ] = t end
			end
		end
		if by_message[ message ] then return by_message[ message ] end
		if string.sub( message, 1, 5 ) == "$mat_" then return "material" end
		if translated == nil then
			translated = {}
			for key, t in pairs( by_message ) do translated[ GameTextGetTranslatedOrNot( key ) ] = t end
		end
		if translated[ message ] then return translated[ message ] end
	end
	if projectile_id ~= nil and projectile_id ~= 0 and EntityGetIsAlive( projectile_id ) then
		local pc = EntityGetFirstComponentIncludingDisabled( projectile_id, "ProjectileComponent" )
		if pc ~= nil then
			local best, best_v = nil, 0
			local base = ComponentGetValue2( pc, "damage" ) or 0
			if base > best_v then best, best_v = "projectile", base end
			for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
				local f = MAHORAGA_ADAPT[t].field
				if not MH_NOT_PROJECTILE_FIELD[ f ] then
					local v = ComponentObjectGetValue2( pc, "damage_by_type", f ) or 0
					if v > best_v then best, best_v = t, v end
				end
			end
			if best ~= nil then return best end
		end
	end
	if victim ~= nil then
		local dmc = EntityGetFirstComponent( victim, "DamageModelComponent" )
		if dmc ~= nil then
			local now = GameGetFrameNum()
			if ComponentGetValue2( dmc, "mLastMaterialDamageFrame" ) >= now - 1 then return "material" end
			if ComponentGetValue2( dmc, "mPhysicsDamageLastFrame" ) >= now - 1 then return "physics_hit" end
		end
	end
	return nil
end
-- How hard Mahoraga hits: every damage value in the sheets x damage_scale, doubled (adapt_damage_mult) per adaptation,
-- x his own power_mult (escape mode's chaser: world.escape_power_mult) x the damage balance slider (Mod settings).
-- Adaptive mode grows far less per adaptation (v2_damage_mult, 2.1).
function mh_power( boss )
	local B = MAHORAGA_BOSS.mahoraga
	local growth = ( mh_v2() and B.v2_damage_mult or B.adapt_damage_mult ) ^ mh_get( boss, "adapt_count", 0 )
	return B.damage_scale * growth * mh_get( boss, "power_mult", 1 ) * mh_balance( boss, "damage" )
end

-- Adaptive mode: his blasts grow by v2_radius_mult per adaptation (boss_ai.lua shoot_file); classic: unchanged.
function mh_radius_mult( boss )
	if not mh_v2() then return 1 end
	return MAHORAGA_BOSS.mahoraga.v2_radius_mult ^ mh_get( boss, "adapt_count", 0 )
end

-- Adaptation style (Mod settings, new games). Saves from before 2.0 have no value and stay classic.
function mh_v2()
	return ModSettingGet( "mahoraga.adaptation_style" ) == "adaptive"
end

-- Balance sliders (Mod settings, changeable mid-run): a percent change, -80 = x0.2, +200 = x3.
function mh_setting_factor( id )
	return 1 + ( tonumber( ModSettingGet( "mahoraga." .. id ) ) or 0 ) / 100
end

-- The arena's or the escape chaser's slider for "hp" or "damage"; your summoned Mahoraga has none.
function mh_balance( boss, what )
	if mh_get( boss, "summon", 0 ) == 1 then return 1 end
	return mh_setting_factor( ( mh_get( boss, "chaser", 0 ) == 1 and "escape_" or "arena_" ) .. what )
end

function mh_is_summon( e ) return mh_get( e, "summon", 0 ) == 1 end

-- The wheel turns (any adaptation): fully healed, max HP and all damage up (x1.5 classic, x1.1 adaptive). Returns the new adaptation count.
function mh_wheel_turn( me )
	local B = MAHORAGA_BOSS.mahoraga
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	local count = mh_get( me, "adapt_count", 0 ) + 1
	mh_set( me, "adapt_count", count )
	mh_set( me, "wheel_spin", GameGetFrameNum() )
	GamePlayAnimation( me, "adapt", 20, "stand", 0 )   -- glows for as long as the wheel turns (~36 frames)
	if dmc ~= nil then
		local new_max = ComponentGetValue2( dmc, "max_hp" ) * ( mh_v2() and B.v2_hp_mult or B.adapt_hp_mult )
		ComponentSetValue2( dmc, "max_hp", new_max )
		ComponentSetValue2( dmc, "hp", new_max )
	end
	local ai = EntityGetFirstComponentIncludingDisabled( me, "AnimalAIComponent" )
	if ai ~= nil then
		ComponentSetValue2( ai, "attack_melee_damage_min", B.contact_damage * mh_power( me ) )
		ComponentSetValue2( ai, "attack_melee_damage_max", B.contact_damage * mh_power( me ) )
	end
	return count
end

-- Announce a turn of the wheel and the techniques that unlock with key (an adaptation type or "defense:<id>").
local function mh_announce( me, how, what, key, count )
	local x, y = EntityGetTransform( me )
	GamePlaySound( "data/audio/Desktop/animals.bank", "animals/statue/appear", x, y )
	EntityLoad( "data/entities/particles/heal_effect.xml", x, y - 20 )
	local mult = string.format( "%.1f", MAHORAGA_BOSS.mahoraga.adapt_damage_mult ^ count )
	local who = ( how == "summon" ) and "Your Mahoraga" or "Mahoraga"
	GamePrint( who .. "'s wheel turns: adapted to " .. what .. "! Fully healed, health and damage up (x" .. mult .. ")." )
	for _, id in ipairs( MAHORAGA_ATTACKS_ORDER ) do
		local a = MAHORAGA_ATTACKS[ id ]
		if a.unlock == key then
			GamePrintImportant( who .. " learns " .. a.name, "Adapted to " .. what .. ", the wheel grants a new technique." )
		end
	end
end

-- Adapted to a kind of harm: immune to it from now on, and the wheel turns.
-- how: "boss" (his fight messages), "summon" (your Mahoraga, announced) or "quiet".
function mh_apply_adaptation( me, t, how )
	local row = MAHORAGA_ADAPT[ t ]
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	if dmc == nil or mh_get( me, "adapted_" .. t, 0 ) == 1 then return end
	mh_set( me, "adapted_" .. t, 1 )
	if t == "drowning" then
		ComponentSetValue2( dmc, "air_needed", false )
	elseif t == "material" then
		ComponentSetValue2( dmc, "materials_damage", false )
	else
		ComponentObjectSetValue2( dmc, "damage_multipliers", row.field, row.boss_result_mult )
	end
	mh_adaptation_bonus( me, t )
	local count = mh_wheel_turn( me )
	if how ~= "quiet" then mh_announce( me, how, row.display_name, t, count ) end
end

-- Does the player have this defense (defenses sheet)? Any of its perks, or for "immunity" rows a full
-- Adapt to Anything immunity.
function mh_player_has_defense( player, d )
	for id in string.gmatch( d.perks, "[^,]+" ) do
		if GameHasFlagRun( "PERK_PICKED_" .. id ) then return true end
	end
	if d.immunity then
		for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
			if mh_get( player, "padapt_steps_" .. t, 0 ) >= MAHORAGA_ADAPT[t].player_max_steps then return true end
		end
	end
	return d.perks == "" and not d.immunity   -- evasion: whatever is left
end

-- The first defense of the player he has not beaten yet (what he would study next), or nil.
function mh_next_defense( me, player )
	for _, id in ipairs( MAHORAGA_DEFENSES_ORDER ) do
		if mh_get( me, "defense_" .. id, 0 ) == 0 and mh_player_has_defense( player, MAHORAGA_DEFENSES[ id ] ) then return id end
	end
	return nil
end

-- His attacks keep doing nothing: he adapts to the first defense of the player he has not beaten yet.
function mh_adapt_to_defense( me, player )
	for _, id in ipairs( MAHORAGA_DEFENSES_ORDER ) do
		local d = MAHORAGA_DEFENSES[ id ]
		if mh_get( me, "defense_" .. id, 0 ) == 0 and mh_player_has_defense( player, d ) then
			mh_set( me, "defense_" .. id, 1 )
			local count = mh_wheel_turn( me )
			GamePrintImportant( "Mahoraga adapts to " .. d.display_name, d.message )
			mh_announce( me, "boss", d.display_name, "defense:" .. id, count )
			return id
		end
	end
	return nil
end

-- Your Mahoraga takes every adaptation the player has (Adapt to Anything: each kind of harm with at least
-- one step), with the same doubling and the techniques they unlock. Returns how many it gained.
function mh_summon_sync( summon, player, how )
	local gained = 0
	if mh_v2() then   -- adaptive mode: every adaptation the player finished (v2_done), with Mahoraga's own pieces
		for key in string.gmatch( mh_get_str( player, "v2_done", "" ), "[^;]+" ) do
			if not mh2_has( summon, key ) then
				mh2_apply( summon, key, "summon" )
				gained = gained + 1
			end
		end
		return gained
	end
	for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
		if mh_get( player, "padapt_steps_" .. t, 0 ) >= 1 and mh_get( summon, "adapted_" .. t, 0 ) == 0 then
			mh_apply_adaptation( summon, t, how )
			gained = gained + 1
		end
	end
	return gained
end

-- Nearest living enemy your Mahoraga can reach.
function mh_summon_target( me, x, y, range )
	local best, best_d = nil, range * range
	for _, e in ipairs( EntityGetInRadiusWithTag( x, y, range, "enemy" ) or {} ) do
		if e ~= me and EntityGetIsAlive( e ) and not mh_is_ally( e, mh_player() ) then
			local ex, ey = EntityGetTransform( e )
			local d = ( ex - x ) ^ 2 + ( ey - y ) ^ 2
			if d < best_d then best, best_d = e, d end
		end
	end
	return best
end

-- Scale every kind of damage a freshly shot projectile deals.
function mh_scale_projectile( pid, mult )
	if mult == 1 or pid == nil or pid == 0 then return end
	local pc = EntityGetFirstComponentIncludingDisabled( pid, "ProjectileComponent" )
	if pc == nil then return end
	ComponentSetValue2( pc, "damage", ( ComponentGetValue2( pc, "damage" ) or 0 ) * mult )
	for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
		local f = MAHORAGA_ADAPT[t].field
		if not MH_NOT_PROJECTILE_FIELD[ f ] then
			local v = ComponentObjectGetValue2( pc, "damage_by_type", f ) or 0
			if v > 0 then ComponentObjectSetValue2( pc, "damage_by_type", f, v * mult ) end
		end
	end
	local e = ComponentObjectGetValue2( pc, "config_explosion", "damage" ) or 0
	if e > 0 then ComponentObjectSetValue2( pc, "config_explosion", "damage", e * mult ) end
end

function mh_world_width()
	local w, h = BiomeMapGetSize()
	return w * 512
end

-- Index of the parallel world containing x (0 = main world, 1 = east, -1 = west ...).
function mh_world_index( x )
	local W = mh_world_width()
	return math.floor( ( x + W * 0.5 ) / W )
end

-- Arena rectangle for world index n.
function mh_arena_rect( n )
	local W = mh_world_width()
	local left = n * W + W * 0.5 + MAHORAGA_WORLD.arena_offset_x
	local top = MAHORAGA_WORLD.arena_top_y
	return left, top, left + 352, top + 208
end

-- Mahoraga appears at x, y (the summoning treasure, summon_item.lua). n = the world whose arena the treasure came
-- from: stronger in every parallel world further from the main one.
function mahoraga_spawn_boss_at( x, y, n )
	local boss = EntityLoad( "mods/mahoraga/files/entities/mahoraga.xml", x, y )
	mh_set( boss, "world", n )
	local extra = math.abs( n ) * MAHORAGA_BOSS.mahoraga.hp_per_extra_world
	if extra > 0 then
		local dmc = EntityGetFirstComponent( boss, "DamageModelComponent" )
		local hp = MAHORAGA_BOSS.mahoraga.hp * ( 1 + extra )
		ComponentSetValue2( dmc, "max_hp", hp )
		ComponentSetValue2( dmc, "hp", hp )
	end
	GamePrintImportant( "$animal_mahoraga", MAHORAGA_BOSS.mahoraga.intro_message )
	GamePlaySound( "data/audio/Desktop/event_cues.bank", "event_cues/orb_distant_monster/create", x, y )
	return boss
end

function mh_player()
	local p = EntityGetWithTag( "player_unit" )
	if p ~= nil and #p > 0 then return p[1] end
	return nil
end


-- Summon key, chosen in Options > Mod settings (settings.lua); default G.
MAHORAGA_KEY_NAMES = {
	[4]="A",[5]="B",[6]="C",[7]="D",[8]="E",[9]="F",[10]="G",[11]="H",[12]="I",[13]="J",[14]="K",[15]="L",[16]="M",
	[17]="N",[18]="O",[19]="P",[20]="Q",[21]="R",[22]="S",[23]="T",[24]="U",[25]="V",[26]="W",[27]="X",[28]="Y",[29]="Z",
	[30]="1",[31]="2",[32]="3",[33]="4",[34]="5",[35]="6",[36]="7",[37]="8",[38]="9",[39]="0",
	[58]="F1",[59]="F2",[60]="F3",[61]="F4",[62]="F5",[63]="F6",[64]="F7",[65]="F8",[66]="F9",[67]="F10",[68]="F11",[69]="F12",
}
function mahoraga_summon_key()
	local v = tonumber( ModSettingGet( "mahoraga.summon_key" ) )
	if v == nil then return 10 end
	return math.floor( v )
end
function mahoraga_summon_key_name()
	local k = mahoraga_summon_key()
	return MAHORAGA_KEY_NAMES[ k ] or ( "key " .. tostring( k ) )
end

-- What some adaptations give Mahoraga besides immunity (boss and summon alike).
function mh_adaptation_bonus( me, t )
	if t == "projectile" then
		-- two energy shields, like Skoude's
		local x, y = EntityGetTransform( me )
		for _, n in ipairs( { "outer", "inner" } ) do
			EntityAddChild( me, EntityLoad( "mods/mahoraga/files/entities/mahoraga_shield_" .. n .. ".xml", x, y - 20 ) )
		end
	elseif t == "drowning" then
		-- at home in water: no drag, no currents pushing him (boss_ai.lua also swims him at his target)
		local cpc = EntityGetFirstComponent( me, "CharacterPlatformingComponent" )
		if cpc ~= nil then
			ComponentSetValue2( cpc, "swim_drag", 1 )
			ComponentSetValue2( cpc, "swim_extra_horizontal_drag", 1 )
			ComponentSetValue2( cpc, "swim_idle_buoyancy_coeff", 1 )
			ComponentSetValue2( cpc, "swim_up_buoyancy_coeff", 1.2 )
			ComponentSetValue2( cpc, "swim_down_buoyancy_coeff", 1 )
		end
		local cdc = EntityGetFirstComponent( me, "CharacterDataComponent" )
		if cdc ~= nil then ComponentSetValue2( cdc, "liquid_velocity_coeff", 0 ) end
	end
end

-- Divine Dogs perk ---------------------------------------------------------------------------------
dofile_once("mods/mahoraga/files/generated/dog_data.lua")

function mahoraga_dog_key()
	local v = tonumber( ModSettingGet( "mahoraga.dog_key" ) )
	if v == nil then return 11 end
	return math.floor( v )
end
function mahoraga_dog_key_name()
	local k = mahoraga_dog_key()
	return MAHORAGA_KEY_NAMES[ k ] or ( "key " .. tostring( k ) )
end

function mh_dogs()
	local out = {}
	for _, e in ipairs( EntityGetWithTag( "mahoraga_dog" ) or {} ) do
		if EntityGetIsAlive( e ) and mh_get( e, "dismissed", 0 ) == 0 then table.insert( out, e ) end
	end
	return out
end

-- Phase 1: the white dog. Phase 2: white and black, both stronger. Phase 3: Totality, the two merged.
function mahoraga_spawn_dogs( player )
	local px, py = EntityGetTransform( player )
	local phase = mh_get( player, "dog_phase", 1 )
	local kinds = { "white" }
	if phase == 2 then kinds = { "white", "black" } elseif phase >= 3 then kinds = { "totality" } end
	local mult = ( phase == 2 ) and MAHORAGA_WORLD.dog_phase2_mult or 1
	for i, k in ipairs( kinds ) do
		local x = px + ( ( i == 1 ) and 20 or -20 )
		local e = EntityLoad( "mods/mahoraga/files/entities/dog_" .. k .. ".xml", x, py )
		mh_make_ally( e )
		mh_set( e, "bite_mult", mult )
		local dmc = EntityGetFirstComponent( e, "DamageModelComponent" )
		if dmc ~= nil and mult ~= 1 then
			ComponentSetValue2( dmc, "max_hp", ComponentGetValue2( dmc, "max_hp" ) * mult )
			ComponentSetValue2( dmc, "hp", ComponentGetValue2( dmc, "hp" ) * mult )
		end
		EntityLoad( "data/entities/particles/poof_white_appear.xml", x, py - 10 )
	end
end

function mahoraga_dismiss_dogs()
	for _, e in ipairs( mh_dogs() ) do
		local x, y = EntityGetTransform( e )
		mh_set( e, "dismissed", 1 )   -- dog_death.lua: sent away, not killed
		EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 10 )
		EntityKill( e )
	end
end

-- A dog's bite finished someone: 50 kills (or one boss) grow the dogs to their next phase.
function mahoraga_dog_kill( player, was_boss )
	local phase = mh_get( player, "dog_phase", 1 )
	if phase >= 3 then return end
	local kills = mh_get( player, "dog_kills", 0 ) + 1
	mh_set( player, "dog_kills", kills )
	if not was_boss and kills < MAHORAGA_WORLD.dog_kills_per_phase then return end
	mh_set( player, "dog_phase", phase + 1 )
	mh_set( player, "dog_kills", 0 )
	if #mh_dogs() > 0 then
		mahoraga_dismiss_dogs()
		mahoraga_spawn_dogs( player )
	end
	local x, y = EntityGetTransform( player )
	GamePlaySound( "data/audio/Desktop/event_cues.bank", "event_cues/orb_distant_monster/create", x, y )
	if phase + 1 == 2 then
		GamePrintImportant( "The Black Divine Dog joins", "Both Divine Dogs now fight for you, stronger than before." )
	else
		GamePrintImportant( "Divine Dog: Totality", "The two dogs merge into one great beast." )
	end
end

-- The player's allies (summoned Mahoraga, Divine Dogs) are built on data/entities/base_enemy_basic.xml, which tags
-- them "enemy": take it off, or they bite themselves, bite each other and draw every "enemy" seeker.
function mh_make_ally( e )
	if EntityHasTag( e, "enemy" ) then EntityRemoveTag( e, "enemy" ) end
	local ai = EntityGetFirstComponentIncludingDisabled( e, "AnimalAIComponent" )
	if ai ~= nil then ComponentSetValue2( ai, "dont_counter_attack_own_herd", true ) end
end

-- Who the summoned Mahoraga must never hurt: the player, other summons and the Divine Dogs.
function mh_is_ally( e, player )
	return e == player or EntityHasTag( e, "player_unit" ) or EntityHasTag( e, "mahoraga_summon" ) or EntityHasTag( e, "mahoraga_dog" )
end

-- Mahoraga's adaptation times x the adaptation time slider (Mod settings); the player's perk keeps its own times.
function mh_adapt_time_factor( e )
	if EntityHasTag( e, "player_unit" ) then return 1 end
	return mh_setting_factor( "adapt_time" )
end

-- Adapting takes time: once a kind of harm is noticed, its wheel turns for its adapt_seconds and then the
-- adaptation happens, even if the harm stopped. Several kinds can be turning at once.
-- Returns true when this call started a new countdown.
function mh_start_adapt_timer( e, t )
	if mh_get( e, "adapt_at_" .. t, 0 ) > 0 then return false end
	mh_set( e, "adapt_at_" .. t, GameGetFrameNum() + MAHORAGA_ADAPT[ t ].adapt_seconds * 60 * mh_adapt_time_factor( e ) )
	mh_set( e, "adapt_pending", mh_get( e, "adapt_pending", 0 ) + 1 )
	mh_set( e, "wheel_spin", GameGetFrameNum() )
	return true
end

-- Calls done( e, t ) for every countdown that has ended.
function mh_tick_adapt_timers( e, done )
	if mh_get( e, "adapt_pending", 0 ) <= 0 then return end
	local now = GameGetFrameNum()
	for _, t in ipairs( MAHORAGA_ADAPT_ORDER ) do
		local at = mh_get( e, "adapt_at_" .. t, 0 )
		if at > 0 and now >= at then
			mh_set( e, "adapt_at_" .. t, 0 )
			mh_set( e, "adapt_pending", math.max( 0, mh_get( e, "adapt_pending", 0 ) - 1 ) )
			done( e, t )
		end
	end
end

-- Adapt to Anything: +50% max HP (healing the added part) and +50% damage on every shot, compounding (x1.5, x2.25...).
function mahoraga_player_power_up( me )
	local mult = MAHORAGA_BOSS.mahoraga.player_adapt_power_mult
	local power = mh_get( me, "padapt_power", 1 ) * mult
	mh_set( me, "padapt_power", power )
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	if dmc ~= nil then
		local max_hp, hp = ComponentGetValue2( dmc, "max_hp" ), ComponentGetValue2( dmc, "hp" )
		ComponentSetValue2( dmc, "max_hp", max_hp * mult )
		ComponentSetValue2( dmc, "hp", hp + max_hp * ( mult - 1 ) )
	end
	-- player_shot.lua scales every projectile the player fires (removed with the perk)
	if EntityGetFirstComponentIncludingDisabled( me, "LuaComponent", "mahoraga_power" ) == nil then
		EntityAddComponent2( me, "LuaComponent", {
			_tags = "mahoraga_adaptation,mahoraga_power,perk_component",
			script_shot = "mods/mahoraga/files/scripts/player_shot.lua",
			execute_every_n_frame = -1,
		} )
	end
	GamePrint( string.format( "Your power grows: x%.2f health and damage.", power ) )
end

-- Adapt to Anything: one step against kind t (50%, then 75%, then immunity at player_max_steps).
function mh_player_adapt_step( me, t )
	local row = MAHORAGA_ADAPT[ t ]
	local steps = mh_get( me, "padapt_steps_" .. t, 0 )
	if steps >= row.player_max_steps then return end
	mh_set( me, "padapt_steps_" .. t, steps + 1 )
	if steps == 0 then mahoraga_player_power_up( me ) end
	local full = ( steps + 1 ) >= row.player_max_steps
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	if dmc ~= nil then
		if full and t == "drowning" then
			ComponentSetValue2( dmc, "air_needed", false )
		elseif full and t == "material" then
			ComponentSetValue2( dmc, "materials_damage", false )
		elseif t == "material" then
			-- every harmful material hurts less (materials_how_much_damage is a comma list)
			local amounts = {}
			for v in string.gmatch( ComponentGetValue2( dmc, "materials_how_much_damage" ) or "", "[^,]+" ) do
				table.insert( amounts, tostring( ( tonumber( v ) or 0 ) * row.player_step_mult ) )
			end
			ComponentSetValue2( dmc, "materials_how_much_damage", table.concat( amounts, "," ) )
		elseif full then
			ComponentObjectSetValue2( dmc, "damage_multipliers", row.field, 0 )
		elseif t == "drowning" then
			-- less harm when out of air, and the lungs hold more of it
			ComponentSetValue2( dmc, "air_lack_of_damage", ComponentGetValue2( dmc, "air_lack_of_damage" ) * row.player_step_mult )
			local lungs = ComponentGetValue2( dmc, "air_in_lungs_max" ) / row.player_step_mult
			ComponentSetValue2( dmc, "air_in_lungs_max", lungs )
			ComponentSetValue2( dmc, "air_in_lungs", lungs )
		else
			local cur = ComponentObjectGetValue2( dmc, "damage_multipliers", row.field ) or 1
			ComponentObjectSetValue2( dmc, "damage_multipliers", row.field, cur * row.player_step_mult )
		end
	end
	-- spin the player's wheel (player_wheel.lua reads this)
	for _, child in ipairs( EntityGetAllChildren( me ) or {} ) do
		if EntityGetName( child ) == "mahoraga_player_wheel" then mh_set( child, "wheel_spin", GameGetFrameNum() ) end
	end
	local x, y = EntityGetTransform( me )
	GamePlaySound( "data/audio/Desktop/animals.bank", "animals/statue/appear", x, y )
	if full then
		GamePrintImportant( "The wheel turns", "You have fully adapted to " .. row.display_name .. ": it can no longer harm you." )
	else
		local pct = math.floor( 100 * ( 1 - row.player_step_mult ^ ( steps + 1 ) ) + 0.5 )
		GamePrint( "The wheel turns: you have adapted to " .. row.display_name .. " (" .. pct .. "% less harm)" )
	end
end

-- Adaptive mode (2.0): timers and pieces (v2/adapt.lua), situations and status effects (v2/perceive.lua).
dofile_once("mods/mahoraga/files/scripts/v2/adapt.lua")
dofile_once("mods/mahoraga/files/scripts/v2/perceive.lua")
dofile_once("mods/mahoraga/files/scripts/v2/body.lua")   -- 2.1: regen, aura, trail, reflect
