-- Adaptive mode (2.0): the pieces every adaptation is built from (sheets/adaptations_v2.json, pieces columns).
-- piece( e, arg, who, key ): who = "boss" | "summon" | "player". Pieces that change behaviour only set a var that
-- boss_ai.lua / v2/perceive.lua read (v2_dig, v2_blink_chase, v2_strip, defense_<id>, unlocked_<attack>, v2_copies).

local function add_to_list( e, var, name )
	local list = mh_get_str( e, var, "" )
	if string.find( list, ";" .. name .. ";", 1, true ) then return end
	mh_set_str( e, var, ( list ~= "" and list or ";" ) .. name .. ";" )
end

-- A status effect that lasts forever, marked as his own so v2/perceive.lua doesn't adapt to it.
local function permanent_effect( e, name )
	local comp = GetGameEffectLoadTo( e, name, true )
	if comp ~= nil then ComponentSetValue2( comp, "frames", -1 ) end
	add_to_list( e, "v2_own_effects", name )
end

local function set_flag( var ) return function( e ) mh_set( e, var, 1 ) end end

-- 2.1: a piece that several adaptations give adds up, up to a cap (world sheet v2_cap_*).
-- how: "add" sums up to cap, "mul_up" multiplies up to cap, "mul_down" multiplies down to cap. Returns the new value.
function mh2_stack( e, var, value, how, cap )
	local v
	if how == "add" then v = math.min( cap, mh_get( e, var, 0 ) + value )
	elseif how == "mul_up" then v = math.min( cap, mh_get( e, var, 1 ) * value )
	else v = math.max( cap, mh_get( e, var, 1 ) * value ) end
	mh_set( e, var, v )
	return v
end

-- grow: his sprites (not the health bar) and his hitbox scale with v2_grow.
-- shortcut: special_scale is set at runtime; if the game ignores it mid-life only the hitbox grows (check in game).
local function apply_grow( e, old, new )
	for _, s in ipairs( EntityGetComponentIncludingDisabled( e, "SpriteComponent" ) or {} ) do
		if not ComponentHasTag( s, "ui" ) then
			ComponentSetValue2( s, "has_special_scale", true )
			ComponentSetValue2( s, "special_scale_x", new )
			ComponentSetValue2( s, "special_scale_y", new )
			EntityRefreshSprite( e, s )
		end
	end
	local hb = EntityGetFirstComponentIncludingDisabled( e, "HitboxComponent" )
	if hb ~= nil then
		for _, f in ipairs( { "aabb_min_x", "aabb_max_x", "aabb_min_y", "aabb_max_y" } ) do
			ComponentSetValue2( hb, f, ComponentGetValue2( hb, f ) * new / old )
		end
	end
end
local COUNTER_VAR = { untag = "defense_fields", break_shield = "defense_shield", pierce = "defense_protections", haste = "defense_evasion" }

MH2_PIECES = {
	immune = function( e, field )
		local dmc = EntityGetFirstComponent( e, "DamageModelComponent" )
		if dmc == nil then return end
		if field == "drowning" then ComponentSetValue2( dmc, "air_needed", false )
		elseif field == "material" then ComponentSetValue2( dmc, "materials_damage", false )
		else ComponentObjectSetValue2( dmc, "damage_multipliers", field, 0 ) end
	end,

	immune_material = function( e, material )
		local dmc = EntityGetFirstComponent( e, "DamageModelComponent" )
		if dmc == nil then return end
		local names, amounts, i = {}, {}, 0
		for m in string.gmatch( ComponentGetValue2( dmc, "materials_that_damage" ) or "", "[^,]+" ) do table.insert( names, m ) end
		for v in string.gmatch( ComponentGetValue2( dmc, "materials_how_much_damage" ) or "", "[^,]+" ) do
			i = i + 1
			table.insert( amounts, names[ i ] == material and "0" or v )
		end
		ComponentSetValue2( dmc, "materials_how_much_damage", table.concat( amounts, "," ) )
	end,

	immune_effect = function( e, name )
		add_to_list( e, "v2_immune_effects", name )
		mh2_remove_effects( e, function( n ) return n == name end )
	end,

	enemy_perk = function( e, id )
		dofile_once( "data/scripts/perks/perk_list.lua" )
		dofile_once( "data/scripts/game_helpers.lua" )
		local perk = get_perk_with_id( perk_list, id )
		if perk == nil then return end
		for _, g in ipairs( { perk.game_effect, perk.game_effect2 } ) do add_to_list( e, "v2_own_effects", g ) end
		local x, y = EntityGetTransform( e )
		local item = EntityCreateNew()   -- some perk functions read the picked-up item's position
		EntitySetTransform( item, x, y )
		give_perk_to_enemy( perk, e, item )
		EntityKill( item )
	end,

	player_perk = function( e, id )
		dofile_once( "data/scripts/perks/perk.lua" )
		local x, y = EntityGetTransform( e )
		local item = perk_spawn( x, y, id, true )
		if item ~= nil then perk_pickup( item, e, "", false, false ) end
	end,

	speed = function( e, mult )
		local cpc = EntityGetFirstComponent( e, "CharacterPlatformingComponent" )
		if cpc == nil then return end
		for _, f in ipairs( { "run_velocity", "velocity_max_x" } ) do ComponentSetValue2( cpc, f, ComponentGetValue2( cpc, f ) * tonumber( mult ) ) end
	end,

	jump = function( e, mult )
		local cpc = EntityGetFirstComponent( e, "CharacterPlatformingComponent" )
		if cpc ~= nil then ComponentSetValue2( cpc, "jump_velocity_y", ComponentGetValue2( cpc, "jump_velocity_y" ) * tonumber( mult ) ) end
	end,

	fly = function( e )
		local ai = EntityGetFirstComponentIncludingDisabled( e, "AnimalAIComponent" )
		if ai ~= nil then ComponentSetValue2( ai, "can_fly", true ) end
		local pf = EntityGetFirstComponentIncludingDisabled( e, "PathFindingComponent" )
		if pf ~= nil then ComponentSetValue2( pf, "can_fly", true ) end
	end,

	-- shortcut: knockback immunity only (no vanilla component blocks attractor/gravity pulls); the trapped answer
	-- also gets dig, which carves him out of walls and fields. Upgrade if gravity spells still hold him in tests.
	heavy = function( e ) permanent_effect( e, "KNOCKBACK_IMMUNITY" ); mh_set( e, "v2_heavy", 1 ) end,

	dig = set_flag( "v2_dig" ),
	strip_protection = set_flag( "v2_strip" ),
	blink_chase = function( e, px ) mh_set( e, "v2_blink_chase", tonumber( px ) ) end,

	gills = function( e, _, who )
		local dmc = EntityGetFirstComponent( e, "DamageModelComponent" )
		if dmc ~= nil then ComponentSetValue2( dmc, "air_needed", false ) end
		if who ~= "player" then mh_adaptation_bonus( e, "drowning" ) end   -- swims straight at his target
	end,

	shields = function( e ) mh_adaptation_bonus( e, "projectile" ) end,

	counter = function( e, which ) mh_set( e, COUNTER_VAR[ which ], 1 ) end,

	attack = function( e, id ) mh_set( e, "unlocked_" .. id, 1 ) end,

	-- 2.1: changes to his body and fighting (v2/body.lua, boss_ai.lua and boss_damage.lua read the vars)
	regen = function( e, frac ) mh2_stack( e, "v2_regen", tonumber( frac ), "add", MAHORAGA_WORLD.v2_cap_regen ) end,
	thorns = function( e, frac ) mh2_stack( e, "v2_thorns", tonumber( frac ), "add", MAHORAGA_WORLD.v2_cap_thorns ) end,
	cooldown = function( e, mult ) mh2_stack( e, "v2_cooldown", tonumber( mult ), "mul_down", MAHORAGA_WORLD.v2_cap_cooldown ) end,
	extra_shots = function( e, n ) mh2_stack( e, "v2_extra_shots", tonumber( n ), "add", MAHORAGA_WORLD.v2_cap_extra_shots ) end,
	reflect = function( e, chance ) mh2_stack( e, "v2_reflect", tonumber( chance ), "add", MAHORAGA_WORLD.v2_cap_reflect ) end,
	grow = function( e, scale )
		local old = mh_get( e, "v2_grow", 1 )
		local new = mh2_stack( e, "v2_grow", tonumber( scale ), "mul_up", MAHORAGA_WORLD.v2_cap_grow )
		if new ~= old then apply_grow( e, old, new ) end
	end,
	homing = set_flag( "v2_homing" ),
	hit_effect = function( e, name ) mh_set_str( e, "v2_hit_effect", name ) end,
	trail = function( e, material, who ) if who ~= "summon" then mh_set_str( e, "v2_trail", material ) end end,   -- would hurt the player
	aura = function( e, kind ) add_to_list( e, "v2_aura", kind ) end,

	copy = function( e, _, _, key )
		local file = mh_get_str( e, "v2_copy_from_" .. key, "" )
		local copies = mh_get_str( e, "v2_copies", "" )
		if not mh2_copy_allowed( file, copies ) then return end
		mh_set_str( e, "v2_copies", copies ~= "" and ( copies .. "\n" .. file ) or file )
		local spell = string.match( file, "([^/]+)%.xml$" ) or "spell"
		GamePrintImportant( "Mahoraga learns your " .. spell:gsub( "_", " " ), "He will remake it his own way." )
	end,
}

-- Status effects sit on child entities (stains, potions, spells) or straight on the creature (auras).
-- fn( name, holder, comp ) for each one; holder is the child entity, or e itself.
function mh2_each_effect( e, fn )
	for _, g in ipairs( EntityGetComponentIncludingDisabled( e, "GameEffectComponent" ) or {} ) do fn( ComponentGetValue2( g, "effect" ), e, g ) end
	for _, child in ipairs( EntityGetAllChildren( e ) or {} ) do
		for _, g in ipairs( EntityGetComponentIncludingDisabled( child, "GameEffectComponent" ) or {} ) do fn( ComponentGetValue2( g, "effect" ), child, g ) end
	end
end

-- Removes every status effect whose name matches match( name ).
function mh2_remove_effects( e, match )
	mh2_each_effect( e, function( name, holder, comp )
		if not match( name ) then return end
		if holder == e then EntityRemoveComponent( e, comp ) else EntityKill( holder ) end
	end )
end
