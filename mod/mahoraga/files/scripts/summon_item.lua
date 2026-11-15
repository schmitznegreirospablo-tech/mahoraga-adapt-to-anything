dofile_once("mods/mahoraga/files/scripts/common.lua")

-- The summoning treasure (2.0). Throw it: once it has flown for a moment (and nobody picked it up again),
-- Mahoraga is summoned where it is. "world" = the arena it came from, for the parallel worlds' extra strength.

function item_pickup( entity_item, entity_pickupper, item_name )
	if mh_get( entity_item, "told", 0 ) == 1 then return end
	mh_set( entity_item, "told", 1 )
	GamePrintImportant( "Mahoraga's treasure", "Throw it where you want to face him." )
end

function throw_item( from_x, from_y, to_x, to_y )
	mh_set( GetUpdatedEntityID(), "thrown_at", GameGetFrameNum() )
end

-- every 10 frames
local me = GetUpdatedEntityID()
local thrown = mh_get( me, "thrown_at", 0 )
if thrown > 0 then
	if EntityGetParent( me ) ~= 0 then
		mh_set( me, "thrown_at", 0 )   -- caught again before it landed
	elseif GameGetFrameNum() - thrown >= 45 then
		local x, y = EntityGetTransform( me )
		mahoraga_spawn_boss_at( x, y - 10, mh_get( me, "world", 0 ) )
		EntityLoad( "data/entities/particles/poof_white_appear.xml", x, y - 10 )
		EntityKill( me )
	end
end
