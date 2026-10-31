-- Mahoraga's Slash: a spell (appended to data/scripts/gun/gun_actions.lua); in the Wheel of Mahoraga wand,
-- and rarely in shops and chests.
table.insert( actions, {
	id          = "MAHORAGA_SLASH",
	name        = "$action_mahoraga_slash",
	description = "$actiondesc_mahoraga_slash",
	sprite      = "mods/mahoraga/files/gfx/spell_mahoraga_slash.png",
	related_projectiles = { "mods/mahoraga/files/entities/spell_mahoraga_slash.xml" },
	type        = ACTION_TYPE_PROJECTILE,
	spawn_level       = "2,3,4,5,6",
	spawn_probability = "0.3,0.4,0.5,0.5,0.5",
	price = 220,
	mana = 30,
	action = function()
		add_projectile( "mods/mahoraga/files/entities/spell_mahoraga_slash.xml" )
		c.fire_rate_wait = c.fire_rate_wait + 12
		shot_effects.recoil_knockback = 10.0
	end,
} )