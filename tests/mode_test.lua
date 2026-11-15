dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
T.use_table_storage()

-- test_mode_nil_is_classic: a save from before 2.0 has no value and must stay classic
T.eq( mh_v2(), false, "nil setting" )

-- test_mode_adaptive
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"
T.eq( mh_v2(), true, "adaptive" )
T.settings[ "mahoraga.adaptation_style" ] = "classic"
T.eq( mh_v2(), false, "classic" )

-- test_power_no_growth_adaptive
mh_balance = function() return 1 end
mh_set( 7, "adapt_count", 3 )
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"
T.eq( mh_power( 7 ), 5, "adaptive power" )
T.settings[ "mahoraga.adaptation_style" ] = "classic"
T.eq( mh_power( 7 ), 5 * 1.5 ^ 3, "classic power" )
