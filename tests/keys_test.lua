dofile( "tests/lib.lua" )
dofile_once( "mods/mahoraga/files/scripts/common.lua" )
dofile_once( "mods/mahoraga/files/scripts/v2/keys.lua" )

local fireball = "data/entities/projectiles/deck/fireball.xml"

-- test_keys_projectile_specific_first
T.list_eq( mh2_damage_keys( "$damage_fire", fireball, "fire" ), { "damage:projectile:" .. fireball, "damage:fire" }, "projectile keys" )

-- test_keys_material
T.list_eq( mh2_damage_keys( "$mat_acid", nil, "material" ), { "damage:material:acid", "damage:material" }, "material keys" )

-- drowning, plain type and nothing known
T.list_eq( mh2_damage_keys( "$damage_drowning", nil, "drowning" ), { "damage:drowning" }, "drowning keys" )
T.list_eq( mh2_damage_keys( "$damage_holy", nil, "holy" ), { "damage:holy" }, "plain keys" )
T.list_eq( mh2_damage_keys( "$weird", nil, nil ), {}, "unknown keys" )

-- test_resolve_falls_back_to_type_row: a spell without its own row resolves to its damage type
local key, row = mh2_resolve( mh2_damage_keys( "$damage_fire", "data/some_mod/strange_fire.xml", "fire" ) )
T.eq( key, "damage:fire", "resolved key" )
T.eq( row.pieces[1].id, "immune", "resolved row" )
-- a spell with its own row wins over its damage type
key = mh2_resolve( mh2_damage_keys( "$damage_fire", fireball, "fire" ) )
T.eq( key, "damage:projectile:" .. fireball, "specific row first" )

-- test_fallback_unknown_effect
key, row = mh2_resolve( { "effect:SOME_MOD_EFFECT" } )
T.eq( key, "effect:SOME_MOD_EFFECT", "effect key" )
T.eq( row.pieces[1].id, "immune_effect", "effect piece" )
T.eq( row.pieces[1].arg, "SOME_MOD_EFFECT", "effect arg" )
T.eq( row.adapt_seconds, MAHORAGA_WORLD.v2_effect_seconds, "effect time" )

-- a damage type without a row of its own gets an immunity (fallback by type)
MAHORAGA_V2[ "damage:drill" ] = nil
key, row = mh2_resolve( { "damage:drill" } )
T.eq( row.pieces[1].arg, "drill", "fallback field" )
T.eq( #row.player_pieces, 1, "fallback for the player too" )
T.eq( mh2_resolve( { "situation:nothing" } ), nil, "no fallback for unknown situations" )

-- test_own_effects_ignored
T.eq( mh2_effect_is_problem( "PROTECTION_FIRE", ";PROTECTION_FIRE;" ), false, "own effect" )
T.eq( mh2_effect_is_problem( "CONFUSION", "" ), true, "confusion is a problem" )
T.eq( mh2_effect_is_problem( "REGENERATION", "" ), false, "ignored effect" )

-- test_copy_rules
T.eq( mh2_copy_allowed( "mods/mahoraga/files/entities/proj_slash.xml", "" ), false, "own projectile" )
T.eq( mh2_copy_allowed( MAHORAGA_WORLD.v2_copy_never[1], "" ), false, "never list" )
T.eq( mh2_copy_allowed( fireball, "" ), true, "fresh spell" )
T.eq( mh2_copy_allowed( fireball, fireball ), false, "already copied" )
T.eq( mh2_copy_allowed( nil, "" ), false, "no file" )
T.eq( mh2_copy_allowed( fireball, "a\nb\nc\nd\ne\nf" ), false, "copy limit" )
