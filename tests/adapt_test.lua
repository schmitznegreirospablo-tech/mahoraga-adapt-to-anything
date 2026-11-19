dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
dofile_once( "mods/mahoraga/files/scripts/v2/adapt.lua" )
T.use_table_storage()
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"

-- every piece records what it was given; the full heal (wheel turn) and the spins are counted
local seen, turns, spins = {}, 0, 0
MH2_PIECES = setmetatable( {}, { __index = function( _, id )
	return function( e, arg, who, key ) table.insert( seen, e .. ":" .. id .. ":" .. tostring( arg ) ) end
end } )
mh_wheel_turn = function( e ) turns = turns + 1; return turns end
local real_spin = mh2_spin
mh2_spin = function( ... ) spins = spins + 1; return real_spin( ... ) end
local function saw( s ) for _, x in ipairs( seen ) do if x == s then return true end end return false end

-- health of each entity in a table: EntityGetFirstComponent( e ) returns e, the component's fields live in hp[ e ]
local hp = {}
EntityGetFirstComponent = function( e, name ) if name == "DamageModelComponent" and hp[ e ] then return e end end
ComponentGetValue2 = function( c, f ) return hp[ c ][ f ] end
ComponentSetValue2 = function( c, f, v ) hp[ c ][ f ] = v end

local BOSS, PLAYER, SUMMON = 1, 2, 3

-- test_pending_roundtrip_with_spins
local k = "damage:projectile:data/entities/projectiles/deck/fireball.xml"
local back = mh2_pending_decode( mh2_pending_encode( { [ k ] = { at = 1200, left = 3 }, [ "situation:stuck" ] = { at = 60, left = 1 } } ) )
T.eq( back[ k ].at, 1200, "path key frame" )
T.eq( back[ k ].left, 3, "spins left" )
T.eq( back[ "situation:stuck" ].at, 60, "second key survives" )

-- test_old_pending_line_is_one_spin: a save from 2.0, in the middle of a fight
local old = mh2_pending_decode( "situation:stuck=60" )
T.eq( old[ "situation:stuck" ].at, 60, "old frame" )
T.eq( old[ "situation:stuck" ].left, 1, "old save = last spin" )

-- test_spins_then_apply: situation:stuck takes 3 spins (5 s in 2.0), one every 2 s
T.eq( MAHORAGA_V2[ "situation:stuck" ].spins, 3, "stuck spins" )
hp[ BOSS ] = { hp = 50, max_hp = 100 }
T.frame = 0
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), true, "first notice" )
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), false, "already pending" )
T.frame = 119
mh2_tick( BOSS, "boss" )
T.eq( spins, 0, "no spin before 2 s" )
T.frame = 120
mh2_tick( BOSS, "boss" )
T.eq( spins, 1, "first spin" )
T.eq( #seen, 0, "not adapted after the first spin" )
T.eq( hp[ BOSS ].hp, 100, "first spin healed half his max HP" )
T.frame = 240
mh2_tick( BOSS, "boss" )
T.eq( spins, 2, "second spin" )
T.frame = 359
mh2_tick( BOSS, "boss" )
T.eq( #seen, 0, "not before the last turn" )
T.frame = 360
mh2_tick( BOSS, "boss" )
T.eq( saw( "1:attack:giant_slash" ), true, "adapted on the last spin" )
T.eq( saw( "1:dig:" ), true, "dig piece" )
T.eq( turns, 1, "full heal once" )
T.eq( spins, 2, "the last turn is the adaptation, not a spin" )
T.eq( mh2_has( BOSS, "situation:stuck" ), true, "done" )
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), false, "done keys are not noticed again" )

-- test_spin_heal_capped
hp[ BOSS ] = { hp = 30, max_hp = 100 }
mh2_spin( BOSS, "situation:flee", "boss", 1, 3 )
T.eq( hp[ BOSS ].hp, 80, "30 + 50" )
mh2_spin( BOSS, "situation:flee", "boss", 2, 3 )
T.eq( hp[ BOSS ].hp, 100, "never above max" )
hp[ SUMMON ] = { hp = 10, max_hp = 100 }
mh2_spin( SUMMON, "situation:flee", "summon", 1, 3 )
T.eq( hp[ SUMMON ].hp, 60, "the summon heals too" )

-- test_player_spin_no_heal
hp[ PLAYER ] = { hp = 1, max_hp = 4 }
mh2_spin( PLAYER, "damage:fire", "player", 1, 3 )
T.eq( hp[ PLAYER ].hp, 1, "the player's spins don't heal" )

-- test_one_wheel_at_a_time: while one adaptation turns, new problems are ignored; once done, the next can start
local B2 = 7
hp[ B2 ] = { hp = 100, max_hp = 100 }
seen, turns, spins = {}, 0, 0
T.frame = 1000
local short, long
for key, r in pairs( MAHORAGA_V2 ) do
	if r.spins == 2 and short == nil then short = key end
	if r.spins >= 4 and long == nil then long = key end
end
T.eq( mh2_notice( B2, { short }, "boss" ), true, "the first problem starts the wheel" )
T.eq( mh2_notice( B2, { long }, "boss" ), false, "a second problem waits while the wheel turns" )
T.eq( mh2_pending_count( B2 ), 1, "only one adaptation turning" )
for i = 1, 2 do T.frame = 1000 + i * 120; mh2_tick( B2, "boss" ) end
T.eq( mh2_has( B2, short ), true, "the first is done on its 2nd turn" )
T.eq( turns, 1, "one full heal" )
T.eq( mh2_notice( B2, { long }, "boss" ), true, "the wheel is free again" )

-- test_player_skips_rows_without_player_pieces
T.eq( mh2_notice( PLAYER, { "situation:flee" }, "player" ), false, "flee is not for the player" )

-- test_player_no_wheel_turn
seen, turns = {}, 0
mh2_apply( PLAYER, "damage:fire", "player" )
T.eq( saw( "2:immune:fire" ), true, "player immunity" )
T.eq( saw( "2:attack:giant_napalm" ), false, "player gets the player pieces only" )
T.eq( turns, 0, "player has no wheel turn" )
T.eq( mh2_has( PLAYER, "damage:fire" ), true, "player done" )
