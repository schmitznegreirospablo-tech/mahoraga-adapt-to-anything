dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
T.use_table_storage()
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"

local seen = {}
MH2_PIECES = setmetatable( {}, { __index = function( _, id )
	return function( e, arg ) table.insert( seen, e .. ":" .. id .. ":" .. tostring( arg ) ) end
end } )
mh_wheel_turn = function() return 1 end
local function saw( s ) for _, x in ipairs( seen ) do if x == s then return true end end return false end

local PLAYER, SUMMON = 2, 3

-- test_summon_copies_player_done: your Mahoraga takes every adaptation you have, with his own (boss) pieces
mh2_apply( PLAYER, "damage:fire", "player" )
mh2_apply( PLAYER, "effect:CONFUSION", "player" )
seen = {}
mh_summon_sync( SUMMON, PLAYER, "summon" )
T.eq( mh2_has( SUMMON, "damage:fire" ), true, "summon has fire" )
T.eq( saw( "3:attack:giant_napalm" ), true, "summon got the boss pieces" )
T.eq( mh2_has( SUMMON, "effect:CONFUSION" ), true, "fallback rows are copied too" )

-- a second sync adds nothing
seen = {}
mh_summon_sync( SUMMON, PLAYER, "summon" )
T.eq( #seen, 0, "nothing twice" )

-- classic mode keeps the old sync (padapt_steps), untouched
T.settings[ "mahoraga.adaptation_style" ] = "classic"
T.eq( mh_summon_sync( 9, PLAYER, "summon" ), 0, "classic sync ignores v2 adaptations" )
