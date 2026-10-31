dofile_once("mods/mahoraga/files/scripts/common.lua")

-- Adapt to Anything: a hit of a kind the player has not fully adapted to starts its countdown
-- (world.adapt_seconds); when it ends, the player takes one step (mh_player_adapt_step, run from init.lua).
function damage_received( damage, message, entity_thats_responsible, is_fatal, projectile_thats_responsible )
	if damage <= 0 then return end
	local me = GetUpdatedEntityID()
	local t = mh_damage_type( message, projectile_thats_responsible, me )
	if t == nil then return end
	if mh_get( me, "padapt_steps_" .. t, 0 ) >= MAHORAGA_ADAPT[ t ].player_max_steps then return end
	if mh_start_adapt_timer( me, t ) then
		GamePrint( "Your wheel begins to turn: " .. MAHORAGA_ADAPT[ t ].display_name .. "..." )
	end
end
