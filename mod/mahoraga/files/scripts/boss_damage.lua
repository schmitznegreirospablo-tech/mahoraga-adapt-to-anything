dofile_once("mods/mahoraga/files/scripts/common.lua")

-- Mahoraga's adaptation: enough harm of one kind turns the wheel and he stops taking it.
-- Each turn of the wheel heals him fully and raises his max HP and all his damage,
-- and some adaptations teach him a new technique (attacks sheet, unlock column).
-- Your summoned Mahoraga adapts the same way.
-- Adaptive mode (2.0): the most specific answer for this harm (the spell's own row, else its kind). He notices it
-- at the same share of his max HP as in classic; a player's spell behind it is kept so he can copy it.
function mh2_damage_received( me, damage, message, t, projectile )
	local file = ( projectile ~= nil and projectile ~= 0 and EntityGetIsAlive( projectile ) ) and EntityGetFilename( projectile ) or nil
	local keys = mh2_damage_keys( message, file, t )
	local key = mh2_resolve( keys )
	if key == nil or mh2_has( me, key ) then return end
	local row = MAHORAGA_ADAPT[ t ]
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	local progress = mh_get( me, "progress_" .. key, 0 ) + damage / ComponentGetValue2( dmc, "max_hp" ) * row.boss_progress_mult
	mh_set( me, "progress_" .. key, progress )
	if progress < row.boss_trigger_frac then return end
	if file ~= nil and mh2_copy_allowed( file, mh_get_str( me, "v2_copies", "" ) ) then mh_set_str( me, "v2_copy_from_" .. key, file ) end
	mh2_notice( me, keys, mh_is_summon( me ) and "summon" or "boss" )
end

function damage_received( damage, message, entity_thats_responsible, is_fatal, projectile_thats_responsible )
	local me = GetUpdatedEntityID()
	if damage <= 0 or is_fatal then return end
	if entity_thats_responsible == me and message ~= "$damage_drowning" then return end
	-- flinch, but never over an attack's own animation (boss_ai.lua plays those)
	local now = GameGetFrameNum()
	if mh_get( me, "attack", 0 ) == 0 and now >= mh_get( me, "hurt_anim_ready", 0 ) then
		mh_set( me, "hurt_anim_ready", now + 30 )
		GamePlayAnimation( me, "hurt", 5, "stand", 0 )
	end
	-- thorns (adaptive mode, 2.1): part of the harm goes back to whoever caused it (your Mahoraga never hurts you)
	local thorns = mh_v2() and mh_get( me, "v2_thorns", 0 ) or 0
	local r = entity_thats_responsible
	if thorns > 0 and r ~= nil and r ~= 0 and r ~= me and EntityGetIsAlive( r ) and not mh2_is_mahoraga( r )
			and not ( mh_is_summon( me ) and mh_is_ally( r, mh_player() ) ) then
		EntityInflictDamage( r, damage * thorns, "DAMAGE_CURSE", "$damage_curse", "NONE", 0, 0, me )
	end
	local t = mh_damage_type( message, projectile_thats_responsible, me )
	if t == nil then
		print( "[mahoraga] unknown damage message: " .. tostring( message ) )
		return
	end
	-- allies (adaptive mode, 2.1): something other than the player hurting him (a charmed enemy, a summon, a companion)
	if mh_v2() and not mh_is_summon( me ) and r ~= nil and r ~= 0 and r ~= me and EntityGetIsAlive( r ) and r ~= mh_player()
			and not EntityHasTag( r, "player_unit" ) and not mh2_is_mahoraga( r ) then
		mh2_notice( me, { "situation:allies" }, "boss" )
	end
	if mh_v2() then return mh2_damage_received( me, damage, message, t, projectile_thats_responsible ) end
	if mh_get( me, "adapted_" .. t, 0 ) == 1 or mh_get( me, "adapt_at_" .. t, 0 ) > 0 then return end

	-- he notices a source once boss_trigger_frac of his max HP of it has hit him (fire's rapid ticks count less);
	-- then his wheel turns for that kind's adapt_seconds and boss_ai.lua adapts him when it is done
	local row = MAHORAGA_ADAPT[ t ]
	local dmc = EntityGetFirstComponent( me, "DamageModelComponent" )
	local max_hp = ComponentGetValue2( dmc, "max_hp" )
	local progress = mh_get( me, "progress_" .. t, 0 ) + damage / max_hp * row.boss_progress_mult
	mh_set( me, "progress_" .. t, progress )
	if progress < row.boss_trigger_frac then return end
	mh_set( me, "progress_" .. t, 0 )
	if mh_start_adapt_timer( me, t ) then
		local who = mh_is_summon( me ) and "Your Mahoraga's" or "Mahoraga's"
		GamePrint( who .. " wheel begins to turn: " .. row.display_name .. "..." )
	end
end
