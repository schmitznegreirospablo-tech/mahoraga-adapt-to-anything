dofile_once("data/scripts/gun/procedural/gun_procedural.lua")

-- Starting-reward wand: a tier 3 wand that is never shuffled, or (half the time) a tier 4 wand that shuffles.
local x, y = EntityGetTransform( GetUpdatedEntityID() )
SetRandomSeed( x + 13, y + 7 )
if Random( 1, 100 ) <= 50 then
	generate_gun( 80, 4, false )
else
	generate_gun( 60, 3, true )
end