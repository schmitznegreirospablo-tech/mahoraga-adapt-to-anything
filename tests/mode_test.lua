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

-- test_growth_per_adaptation: x1.1 damage and blast radius per adaptation in adaptive mode (2.1)
mh_balance = function() return 1 end
mh_set( 7, "adapt_count", 3 )
T.settings[ "mahoraga.adaptation_style" ] = "adaptive"
T.eq( math.abs( mh_power( 7 ) - 5 * 1.1 ^ 3 ) < 1e-9, true, "adaptive power x1.1 per adaptation" )
T.eq( math.abs( mh_radius_mult( 7 ) - 1.1 ^ 3 ) < 1e-9, true, "adaptive radius" )
T.settings[ "mahoraga.adaptation_style" ] = "classic"
T.eq( mh_power( 7 ), 5 * 1.5 ^ 3, "classic power" )
T.eq( mh_radius_mult( 7 ), 1, "classic radius unchanged" )
