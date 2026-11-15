dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
dofile_once( "mods/mahoraga/files/scripts/v2/adapt.lua" )

-- test_every_piece_implemented: every piece the generator accepts has code behind it
for _, id in ipairs( MAHORAGA_V2_PIECE_IDS ) do
	T.eq( type( MH2_PIECES[ id ] ), "function", "piece " .. id )
end

-- the attack and counter pieces set the vars boss_ai.lua reads
T.use_table_storage()
MH2_PIECES.attack( 5, "giant_slash", "boss", "situation:stuck" )
T.eq( mh_get( 5, "unlocked_giant_slash", 0 ), 1, "attack unlocks" )
MH2_PIECES.counter( 5, "haste", "boss", "defense:evasion" )
T.eq( mh_get( 5, "defense_evasion", 0 ), 1, "haste is the evasion counter" )

-- copy keeps the spell boss_damage.lua stored for that key, once
local f = "data/entities/projectiles/deck/fireball.xml"
mh_set_str( 5, "v2_copy_from_damage:fire", f )
MH2_PIECES.copy( 5, "", "boss", "damage:fire" )
MH2_PIECES.copy( 5, "", "boss", "damage:fire" )
T.eq( mh_get_str( 5, "v2_copies", "" ), f, "one copy" )
