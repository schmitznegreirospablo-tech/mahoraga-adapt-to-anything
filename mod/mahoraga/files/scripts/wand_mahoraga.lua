dofile_once("data/scripts/gun/procedural/gun_action_utils.lua")

-- Wheel of Mahoraga: not shuffled, -0.1 s cast delay, 0.1 s recharge, 500 mana (200/s), 8 slots,
-- holding Formation - trifurcated and three Mahoraga's Slash.
local wand = GetUpdatedEntityID()
local ability = EntityGetFirstComponentIncludingDisabled( wand, "AbilityComponent" )
if ability ~= nil then
	ComponentSetValue2( ability, "mana", 500 )
	ComponentObjectSetValue2( ability, "gun_config", "shuffle_deck_when_empty", false )
	ComponentObjectSetValue2( ability, "gun_config", "reload_time", 6 )
	ComponentObjectSetValue2( ability, "gun_config", "deck_capacity", 8 )
	ComponentObjectSetValue2( ability, "gunaction_config", "fire_rate_wait", -6 )
end
for _, action in ipairs( { "W_SHAPE", "MAHORAGA_SLASH", "MAHORAGA_SLASH", "MAHORAGA_SLASH" } ) do
	AddGunAction( wand, action )
end