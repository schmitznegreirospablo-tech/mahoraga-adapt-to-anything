dofile( "tests/lib.lua" )
T.eq( 1 + 1, 2 )
dofile_once( "mods/mahoraga/files/generated/boss_data.lua" )
T.eq( MAHORAGA_BOSS.mahoraga.hp, 320, "boss hp" )
