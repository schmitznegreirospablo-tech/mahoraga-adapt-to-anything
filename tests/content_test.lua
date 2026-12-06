dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/generated/adapt_v2_data.lua" )

-- test_core_effect_rows_exist: charm and polymorph would turn the boss into an ally or a sheep; the others are
-- the status effects the user named (Flummoxium = CONFUSION) and the common ones
for _, name in ipairs( { "CONFUSION", "CHARM", "POLYMORPH", "POLYMORPH_RANDOM", "POLYMORPH_UNSTABLE", "TELEPORTATION",
		"FROZEN", "MOVEMENT_SLOWER", "BLINDNESS", "ELECTROCUTION" } ) do
	T.eq( MAHORAGA_V2[ "effect:" .. name ] ~= nil, true, "row for effect " .. name )
end

-- test_row_count: 2.0 had 83 adaptations, 2.1 adds 40
local n, materials, spells, effects = 0, 0, 0, 0
for key in pairs( MAHORAGA_V2 ) do
	n = n + 1
	if key:find( "^damage:material:" ) then materials = materials + 1 end
	if key:find( "^damage:projectile:" ) then spells = spells + 1 end
	if key:find( "^effect:" ) then effects = effects + 1 end
end
T.eq( n >= 120 and n <= 160, true, "row count " .. n )
T.eq( materials >= 8, true, "materials " .. materials )
T.eq( spells >= 20, true, "spells " .. spells )
T.eq( effects >= 15, true, "effects " .. effects )

-- test_new_attacks_exist (2.1): taught by attack pieces, never by the classic unlock column
dofile_once( "mods/mahoraga/files/generated/attack_data.lua" )
for _, id in ipairs( { "wheel_ray", "sky_fall", "spinning_cut", "wheel_chain", "ice_lances", "sealed_wound" } ) do
	T.eq( MAHORAGA_ATTACKS[ id ] ~= nil, true, "attack " .. id )
	T.eq( MAHORAGA_ATTACKS[ id ].unlock, "piece", id .. " is unlocked by a piece only" )
end

-- test_2_1_rows (2.1): the new situations, effects and materials, the attacks they teach, every new piece in use
for _, k in ipairs( { "situation:above", "situation:allies", "situation:teleport", "situation:healing",
		"effect:ON_FIRE", "effect:BERSERK", "damage:material:magic_gas_hp_regeneration" } ) do
	T.eq( MAHORAGA_V2[ k ] ~= nil, true, "row " .. k )
end
local function has_piece( key, id, arg )
	for _, p in ipairs( MAHORAGA_V2[ key ].pieces ) do if p.id == id and p.arg == arg then return true end end
	return false
end
T.eq( has_piece( "damage:ice", "attack", "ice_lances" ), true, "ice teaches Ice Lances" )
T.eq( has_piece( "damage:projectile:data/entities/projectiles/deck/laser.xml", "attack", "wheel_ray" ), true, "laser teaches Wheel Ray" )
T.eq( has_piece( "situation:above", "attack", "sky_fall" ), true, "staying above teaches Sky Fall" )
local used = {}
for _, r in pairs( MAHORAGA_V2 ) do for _, p in ipairs( r.pieces ) do used[ p.id ] = true end end
for _, id in ipairs( { "regen", "thorns", "aura", "cooldown", "extra_shots", "grow", "trail", "reflect", "homing", "hit_effect" } ) do
	T.eq( used[ id ], true, "some row uses " .. id )
end
