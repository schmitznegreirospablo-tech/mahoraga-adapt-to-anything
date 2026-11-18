dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/generated/adapt_v2_data.lua" )

-- test_core_effect_rows_exist: charm and polymorph would turn the boss into an ally or a sheep; the others are
-- the status effects the user named (Flummoxium = CONFUSION) and the common ones
for _, name in ipairs( { "CONFUSION", "CHARM", "POLYMORPH", "POLYMORPH_RANDOM", "POLYMORPH_UNSTABLE", "TELEPORTATION",
		"FROZEN", "MOVEMENT_SLOWER", "BLINDNESS", "ELECTROCUTION" } ) do
	T.eq( MAHORAGA_V2[ "effect:" .. name ] ~= nil, true, "row for effect " .. name )
end

-- test_row_count: the first list is 60 to 100 adaptations
local n, materials, spells, effects = 0, 0, 0, 0
for key in pairs( MAHORAGA_V2 ) do
	n = n + 1
	if key:find( "^damage:material:" ) then materials = materials + 1 end
	if key:find( "^damage:projectile:" ) then spells = spells + 1 end
	if key:find( "^effect:" ) then effects = effects + 1 end
end
T.eq( n >= 60 and n <= 100, true, "row count " .. n )
T.eq( materials >= 8, true, "materials " .. materials )
T.eq( spells >= 20, true, "spells " .. spells )
T.eq( effects >= 15, true, "effects " .. effects )

-- test_new_attacks_exist (2.1): taught by attack pieces, never by the classic unlock column
dofile_once( "mods/mahoraga/files/generated/attack_data.lua" )
for _, id in ipairs( { "wheel_ray", "sky_fall", "spinning_cut", "wheel_chain", "ice_lances", "sealed_wound" } ) do
	T.eq( MAHORAGA_ATTACKS[ id ] ~= nil, true, "attack " .. id )
	T.eq( MAHORAGA_ATTACKS[ id ].unlock, "piece", id .. " is unlocked by a piece only" )
end
