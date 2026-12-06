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

-- test_new_pieces_stack_to_their_caps (2.1)
for _ = 1, 4 do MH2_PIECES.grow( 5, "1.2", "boss", "x" ) end
T.eq( mh_get( 5, "v2_grow", 1 ), 1.6, "grow capped" )
MH2_PIECES.thorns( 5, "0.3", "boss", "x" ); MH2_PIECES.thorns( 5, "0.3", "boss", "x" )
T.eq( mh_get( 5, "v2_thorns", 0 ), 0.5, "thorns capped" )
MH2_PIECES.cooldown( 5, "0.6", "boss", "x" ); MH2_PIECES.cooldown( 5, "0.6", "boss", "x" )
T.eq( mh_get( 5, "v2_cooldown", 1 ), 0.5, "cooldown floor" )
for _ = 1, 3 do MH2_PIECES.extra_shots( 5, "2", "boss", "x" ) end
T.eq( mh_get( 5, "v2_extra_shots", 0 ), 4, "extra shots capped" )
MH2_PIECES.regen( 5, "0.005", "boss", "x" ); MH2_PIECES.regen( 5, "0.005", "boss", "x" )
T.eq( math.abs( mh_get( 5, "v2_regen", 0 ) - 0.01 ) < 1e-9, true, "regen adds up" )
MH2_PIECES.aura( 5, "fire", "boss", "x" ); MH2_PIECES.aura( 5, "fire", "boss", "x" ); MH2_PIECES.aura( 5, "freeze", "boss", "x" )
T.eq( mh_get_str( 5, "v2_aura", "" ), ";fire;freeze;", "aura once per kind" )
MH2_PIECES.trail( 9, "fire", "summon", "x" )
T.eq( mh_get_str( 9, "v2_trail", "" ), "", "summon leaves no trail" )
MH2_PIECES.trail( 5, "fire", "boss", "x" )
T.eq( mh_get_str( 5, "v2_trail", "" ), "fire", "boss trail" )
MH2_PIECES.homing( 5, "", "boss", "x" )
T.eq( mh_get( 5, "v2_homing", 0 ), 1, "homing" )
MH2_PIECES.hit_effect( 5, "WET", "boss", "x" )
T.eq( mh_get_str( 5, "v2_hit_effect", "" ), "WET", "hit effect" )
