dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
T.use_table_storage()

-- test_count_event_window: "3 times in N seconds" situations (teleport, healing), 2.1
T.eq( mh2_count_event( 4, "v", 0, 600, 3 ), false, "1st" )
T.eq( mh2_count_event( 4, "v", 100, 600, 3 ), false, "2nd" )
T.eq( mh2_count_event( 4, "v", 650, 600, 3 ), false, "the 1st fell out of the window (650 - 0 > 600)" )
T.eq( mh2_count_event( 4, "v", 660, 600, 3 ), true, "100, 650, 660: 3 within the window" )
T.eq( mh2_count_event( 4, "v", 670, 600, 3 ), false, "cleared after firing" )
