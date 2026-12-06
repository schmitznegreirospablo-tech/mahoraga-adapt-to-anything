-- Aseprite batch script (2.1): sprites for Mahoraga's six new attacks, drawn from simple shapes.
-- aseprite.exe -b --script-param out=<folder> --script gerar_ataques.lua
--   -> ray, sky_trail, spin_cut, chain, chain_hook, ice_lance, seal (.aseprite + .png)
local out = app.params.out or "."

local function sprite( w, h, paint )
	local spr = Sprite( w, h, ColorMode.RGB )
	local img = spr.cels[1].image
	local function px( x, y, c )
		x, y = math.floor( x + 0.5 ), math.floor( y + 0.5 )
		if x >= 0 and y >= 0 and x < w and y < h and c then img:drawPixel( x, y, Color( c[1], c[2], c[3], c[4] or 255 ) ) end
	end
	paint( px, w, h )
	return spr
end

local function save( spr, name )
	spr:saveAs( out .. "/" .. name .. ".aseprite" )
	spr:saveCopyAs( out .. "/" .. name .. ".png" )
	spr:close()
end

local WHITE, GOLD, PALE = { 255, 252, 235 }, { 255, 214, 110 }, { 255, 240, 190 }

-- Wheel Ray: a beam segment, white core, gold edges, fading rims
save( sprite( 16, 6, function( px, w )
	for x = 0, w - 1 do
		px( x, 0, { 255, 214, 110, 90 } ); px( x, 5, { 255, 214, 110, 90 } )
		px( x, 1, GOLD ); px( x, 4, GOLD )
		px( x, 2, WHITE ); px( x, 3, WHITE )
	end
end ), "ray" )

-- Sky Fall: a vertical streak of light, bright at the bottom, fading upwards
save( sprite( 8, 24, function( px, w, h )
	for y = 0, h - 1 do
		local a = math.floor( 40 + 215 * y / ( h - 1 ) )
		local half = 1 + math.floor( 2.5 * y / ( h - 1 ) )
		for x = 4 - half, 3 + half do
			local edge = ( x == 4 - half or x == 3 + half )
			px( x, y, edge and { 255, 214, 110, math.floor( a * 0.7 ) } or { 255, 252, 235, a } )
		end
	end
end ), "sky_trail" )

-- Spinning Cut: a crescent blade (an arc of a ring), white with a gold back edge
save( sprite( 24, 24, function( px )
	local cx, cy = 11.5, 11.5
	for y = 0, 23 do
		for x = 0, 23 do
			local dx, dy = x - cx, y - cy
			local r = math.sqrt( dx * dx + dy * dy )
			local ang = math.deg( math.atan( dy, dx ) )
			if ang > -150 and ang < 30 then
				local t = ( ang + 150 ) / 180            -- 0 at the tail, 1 at the tip
				local thick = 1 + 3 * math.sin( t * math.pi )
				if r >= 10.5 - thick and r <= 10.5 then px( x, y, ( r > 10.5 - 1.2 ) and GOLD or WHITE )
				elseif r > 10.5 and r <= 11.5 then px( x, y, { 255, 214, 110, 110 } ) end
			end
		end
	end
end ), "spin_cut" )

-- Wheel Chain: one golden link (an outlined oval)
local LINK_D, LINK_M = { 120, 84, 24 }, { 214, 160, 40 }
save( sprite( 8, 8, function( px )
	for y = 0, 7 do
		for x = 0, 7 do
			local dx, dy = ( x - 3.5 ) / 3.5, ( y - 3.5 ) / 2.6
			local d = dx * dx + dy * dy
			if d <= 1.05 and d >= 0.35 then px( x, y, ( d > 0.8 ) and LINK_D or LINK_M ) end
		end
	end
	px( 2, 2, PALE ); px( 3, 1, PALE )
end ), "chain" )

-- Wheel Chain: the hook head, a golden barb pointing right
save( sprite( 10, 10, function( px )
	for x = 0, 9 do
		local half = math.floor( ( 9 - x ) / 2.2 )
		for y = 5 - half, 4 + half do px( x, y, ( y == 5 - half or y == 4 + half or x == 9 ) and LINK_D or LINK_M ) end
	end
	for i = 0, 2 do px( 1 + i, 1 + i, LINK_D ); px( 1 + i, 8 - i, LINK_D ) end
	px( 6, 4, PALE ); px( 5, 4, PALE )
end ), "chain_hook" )

-- Ice Lances: a spike of ice pointing right (projectiles turn with their flight: shot upwards it points up),
-- pale edges and a dark blue core line
save( sprite( 28, 8, function( px, w, h )
	for x = 0, w - 1 do
		local half = 0.5 + 3.5 * ( w - 1 - x ) / ( w - 1 )
		for y = 0, h - 1 do
			local d = math.abs( y - 3.5 )
			if d <= half then
				local c = { 170, 220, 255 }
				if d > half - 1 then c = { 235, 248, 255 } elseif d < 0.6 then c = { 90, 150, 220 } end
				px( x, y, c )
			end
		end
	end
end ), "ice_lance" )

-- Sealed Wound: a dark purple eight-spoked seal (the wheel, turned into a curse mark)
save( sprite( 16, 16, function( px )
	local cx, cy = 7.5, 7.5
	local DARK, MID, GLOW = { 60, 16, 80 }, { 130, 50, 170 }, { 210, 140, 255 }
	for y = 0, 15 do
		for x = 0, 15 do
			local dx, dy = x - cx, y - cy
			local r = math.sqrt( dx * dx + dy * dy )
			if r >= 6.2 and r <= 7.6 then px( x, y, ( r > 7 ) and DARK or MID )
			elseif r <= 2 then px( x, y, ( r <= 1 ) and GLOW or MID ) end
		end
	end
	for i = 0, 7 do
		local a = i * math.pi / 4
		for s = 2, 6 do px( cx + math.cos( a ) * s, cy + math.sin( a ) * s, ( s == 6 ) and GLOW or MID ) end
	end
end ), "seal" )
