-- Adaptive mode (2.1): what some pieces (v2/pieces.lua) changed in his body, run every frame from boss_ai.lua:
-- regen (heals over time), aura (hurts what stands close), trail (leaves a material where he walks) and reflect
-- (sends projectiles back). Your summoned Mahoraga never turns these on the player.

function mh2_is_mahoraga( e )
	return e ~= nil and e ~= 0 and ( EntityHasTag( e, "mahoraga" ) or EntityHasTag( e, "mahoraga_summon" ) )
end

-- aura kind -> status effect it puts on what stands close, and the particles that show it
local AURA = {
	fire = { effect = "ON_FIRE", particle = "fire" },
	freeze = { effect = "MOVEMENT_SLOWER", particle = "blood_cold" },
	electric = { effect = "ELECTROCUTION", particle = "spark_electric" },
	poison = { effect = "POISON", particle = "poison" },
}

local function aura_tick( me, x, y, summon, player )
	local kinds = mh_get_str( me, "v2_aura", "" )
	if kinds == "" then return end
	local W = MAHORAGA_WORLD
	local power = mh_power( me )
	for kind in string.gmatch( kinds, "[^;]+" ) do
		local a = AURA[ kind ]
		if a ~= nil then
			for _ = 1, 3 do
				local ang = Random( 0, 359 ) * math.pi / 180
				GameCreateParticle( a.particle, x + math.cos( ang ) * W.v2_aura_radius * 0.6, y - 20 + math.sin( ang ) * W.v2_aura_radius * 0.6, 2, 0, -10, true )
			end
			for _, e in ipairs( EntityGetInRadiusWithTag( x, y - 20, W.v2_aura_radius, "mortal" ) or {} ) do
				if e ~= me and not mh2_is_mahoraga( e ) and not ( summon and mh_is_ally( e, player ) ) then
					local comp = GetGameEffectLoadTo( e, a.effect, false )
					if comp ~= nil then ComponentSetValue2( comp, "frames", 60 ) end
					if kind == "freeze" then EntityInflictDamage( e, 0.04 * power, "DAMAGE_ICE", "$damage_ice", "NONE", 0, 0, me ) end
				end
			end
		end
	end
end

local function reflect_tick( me, x, y, summon )
	local chance = mh_get( me, "v2_reflect", 0 )
	if chance <= 0 then return end
	for _, p in ipairs( EntityGetInRadiusWithTag( x, y - 20, MAHORAGA_WORLD.v2_reflect_radius, "projectile" ) or {} ) do
		local pc = EntityGetFirstComponentIncludingDisabled( p, "ProjectileComponent" )
		if pc ~= nil and mh_get( p, "mh_reflect_rolled", 0 ) == 0 and not mh2_is_mahoraga( ComponentGetValue2( pc, "mWhoShot" ) ) then
			mh_set( p, "mh_reflect_rolled", 1 )   -- one roll per projectile
			SetRandomSeed( GameGetFrameNum() + p, x + me )
			if Random( 1, 1000 ) <= chance * 1000 then
				local vc = EntityGetFirstComponentIncludingDisabled( p, "VelocityComponent" )
				if vc ~= nil then
					local vx, vy = ComponentGetValue2( vc, "mVelocity" )
					ComponentSetValue2( vc, "mVelocity", -vx, -vy )
				end
				ComponentSetValue2( pc, "mWhoShot", me )
				local g = EntityGetFirstComponent( me, "GenomeDataComponent" )
				if g ~= nil then ComponentSetValue2( pc, "mShooterHerdId", ComponentGetValue2( g, "herd_id" ) ) end
				if summon then ComponentSetValue2( pc, "never_hit_player", true ) end
				GameCreateParticle( "spark_white", x, y - 20, 6, 0, 0, true )
			end
		end
	end
end

function mh2_body_tick( me, summon, player )
	local now = GameGetFrameNum()
	local x, y = EntityGetTransform( me )
	if now % 60 == 0 then
		local regen = mh_get( me, "v2_regen", 0 )
		local dmc = regen > 0 and EntityGetFirstComponent( me, "DamageModelComponent" )
		if dmc then
			local max_hp = ComponentGetValue2( dmc, "max_hp" )
			ComponentSetValue2( dmc, "hp", math.min( max_hp, ComponentGetValue2( dmc, "hp" ) + max_hp * regen ) )
		end
	end
	if now % 30 == 0 then
		SetRandomSeed( now + me, x - y )
		aura_tick( me, x, y, summon, player )
	end
	if now % 10 == 0 then
		local trail = mh_get_str( me, "v2_trail", "" )
		local tx = mh_get( me, "v2_trail_x", x + 100 )
		if trail ~= "" and not summon and math.abs( x - tx ) > 3 then
			GameCreateParticle( trail, x, y - 2, 6, 0, 0, false )
			mh_set( me, "v2_trail_x", x )
		end
	end
	if now % 5 == 0 then reflect_tick( me, x, y, summon ) end
end

-- hit_effect: the status effect file his hits load on what they hit ("" = none)
function mh2_hit_effect_file( me )
	local name = mh_get_str( me, "v2_hit_effect", "" )
	if name == "" then return "" end
	return "data/entities/misc/effect_" .. string.lower( name ) .. ".xml"
end
