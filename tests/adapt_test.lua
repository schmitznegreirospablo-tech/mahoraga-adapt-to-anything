dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
dofile_once( "mods/mahoraga/files/scripts/v2/adapt.lua" )
T.use_table_storage()
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"

-- every piece records what it was given; the wheel turn (heal) is counted
local seen, turns = {}, 0
MH2_PIECES = setmetatable( {}, { __index = function( _, id )
	return function( e, arg, who, key ) table.insert( seen, e .. ":" .. id .. ":" .. tostring( arg ) ) end
end } )
mh_wheel_turn = function( e ) turns = turns + 1; return turns end
local function saw( s ) for _, x in ipairs( seen ) do if x == s then return true end end return false end

local BOSS, PLAYER, SUMMON = 1, 2, 3

-- test_pending_roundtrip_paths
local k = "damage:projectile:data/entities/projectiles/deck/fireball.xml"
local back = mh2_pending_decode( mh2_pending_encode( { [ k ] = 1200, [ "situation:stuck" ] = 60 } ) )
T.eq( back[ k ], 1200, "path key survives" )
T.eq( back[ "situation:stuck" ], 60, "second key survives" )

-- test_notice_then_apply_after_time
T.frame = 0
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), true, "first notice" )
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), false, "already pending" )
T.frame = 5 * 60 - 1
mh2_tick( BOSS, "boss" )
T.eq( #seen, 0, "nothing before the time" )
T.frame = 5 * 60
mh2_tick( BOSS, "boss" )
T.eq( saw( "1:attack:giant_slash" ), true, "attack piece" )
T.eq( saw( "1:dig:" ), true, "dig piece" )
T.eq( saw( "1:heavy:" ), true, "heavy piece" )
T.eq( turns, 1, "healed once" )
T.eq( mh2_has( BOSS, "situation:stuck" ), true, "done" )
T.eq( mh2_notice( BOSS, { "situation:stuck" }, "boss" ), false, "done keys are not noticed again" )

-- test_player_skips_rows_without_player_pieces
T.eq( mh2_notice( PLAYER, { "situation:flee" }, "player" ), false, "flee is not for the player" )

-- test_player_no_wheel_turn
seen, turns = {}, 0
mh2_apply( PLAYER, "damage:fire", "player" )
T.eq( saw( "2:immune:fire" ), true, "player immunity" )
T.eq( saw( "2:attack:giant_napalm" ), false, "player gets the player pieces only" )
T.eq( turns, 0, "player has no wheel turn" )
T.eq( mh2_has( PLAYER, "damage:fire" ), true, "player done" )

