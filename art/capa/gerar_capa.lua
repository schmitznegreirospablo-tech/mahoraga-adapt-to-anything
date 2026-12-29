-- Draws the Steam Workshop cover (256x256 pixel art, exported x4) as a layered Aseprite file.
-- aseprite -b --script-param out=<folder> --script gerar_capa.lua
-- Mahoraga is a set of rounded shapes (x right, y down, z toward the viewer) lit per pixel and reduced to small
-- colour ramps; the wheel, the wizard, the effects and the title are flat drawing on their own layers.
local W, H, CX = 256, 256, 128
local out = app.params.out
math.randomseed( 21 )

local floor, sqrt, abs, max, min, sin, cos, pi = math.floor, math.sqrt, math.abs, math.max, math.min, math.sin, math.cos, math.pi
local function hex( s ) return app.pixelColor.rgba( tonumber( s:sub( 1, 2 ), 16 ), tonumber( s:sub( 3, 4 ), 16 ), tonumber( s:sub( 5, 6 ), 16 ), 255 ) end
local function ramp( ... ) local t = {} for i, s in ipairs( { ... } ) do t[ i ] = hex( s ) end return t end
local function clamp( v, a, b ) return v < a and a or ( v > b and b or v ) end

local INK    = hex( "120a1c" )
local SKIN   = ramp( "2b2040", "51456a", "83799a", "b7b0bd", "e0dbd3", "fffaea" )
local WRAP   = ramp( "241a30", "43364f", "6f6175", "9d8f96", "c9bdb2", "eee3cd" )
local CLOTH  = ramp( "15101f", "1f1a30", "2d2a45", "40405e", "5a5f7c", "7f86a0" )
local CLAW   = ramp( "1a1226", "2f2440", "4d3f60", "75678a", "a79cb4", "e2dbe6" )
local GOLD   = ramp( "3a1a24", "74381f", "b06a22", "e8a22f", "ffd45e", "fff3b8" )
local STEEL  = ramp( "232a4a", "44598a", "7396c0", "a9cbe4", "dcf1fb", "ffffff" )
local ROBE   = ramp( "1d0f33", "3a1b5c", "5a2b8a", "7f44b5", "a96ddb", "d3a6f5" )
local BG     = ramp( "120b20", "1b1030", "281641", "3a1d52", "54265f", "783461", "a3485a", "d06d4c" )
local RIM, RIM2 = hex( "f7b649" ), hex( "ffe9a0" )
local MAG, MAG2 = hex( "4a9fd6" ), hex( "a5ecff" )
local COLD   = ramp( "252a55", "35528c", "4a86bd", "72b9e0", "b0e8f8", "f0ffff" )

local BAYER = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
local function dither( x, y ) return ( BAYER[ y % 4 + 1 ][ x % 4 + 1 ] + 0.5 ) / 16 - 0.5 end
-- v 0..1 -> a colour of the ramp; d = how much the pattern mixes neighbours
local function shade( r, v, x, y, d ) return r[ clamp( floor( v * #r + dither( x, y ) * ( d or 0.35 ) ) + 1, 1, #r ) ] end

local layers = {}
local function layer( name ) local l = { name = name, px = {} } table.insert( layers, l ) return l end
local function put( l, x, y, c )
	x, y = floor( x + 0.5 ), floor( y + 0.5 )
	if x >= 0 and y >= 0 and x < W and y < H then l.px[ y * W + x ] = c end
end
local function get( l, x, y ) if x >= 0 and y >= 0 and x < W and y < H then return l.px[ y * W + x ] end end
local function outline( l, c )
	local add = {}
	for y = 0, H - 1 do for x = 0, W - 1 do
		if not get( l, x, y ) and ( get( l, x - 1, y ) or get( l, x + 1, y ) or get( l, x, y - 1 ) or get( l, x, y + 1 ) ) then add[ #add + 1 ] = y * W + x end
	end end
	for _, i in ipairs( add ) do l.px[ i ] = c end
end
local function inside( p, x, y )
	local r, j = false, #p
	for i = 1, #p do
		local a, b = p[ i ], p[ j ]
		if ( a[ 2 ] > y ) ~= ( b[ 2 ] > y ) and x < ( b[ 1 ] - a[ 1 ] ) * ( y - a[ 2 ] ) / ( b[ 2 ] - a[ 2 ] ) + a[ 1 ] then r = not r end
		j = i
	end
	return r
end
local function poly( l, p, f )
	local x0, y0, x1, y1 = W, H, 0, 0
	for _, q in ipairs( p ) do x0, y0, x1, y1 = min( x0, q[ 1 ] ), min( y0, q[ 2 ] ), max( x1, q[ 1 ] ), max( y1, q[ 2 ] ) end
	for y = floor( y0 ), floor( y1 ) + 1 do for x = floor( x0 ), floor( x1 ) + 1 do
		if inside( p, x + 0.5, y + 0.5 ) then put( l, x, y, type( f ) == "function" and f( x, y ) or f ) end
	end end
end
local function line( l, x0, y0, x1, y1, c )
	local n = max( abs( x1 - x0 ), abs( y1 - y0 ), 1 )
	for i = 0, n do put( l, x0 + ( x1 - x0 ) * i / n, y0 + ( y1 - y0 ) * i / n, c ) end
end

---------------------------------------------------------------- background: a cave lit by the wheel
local WY = 74
local bg = layer( "fundo" )
for y = 0, H - 1 do for x = 0, W - 1 do
	local dx, dy = x - CX, y - WY
	local d = sqrt( dx * dx + dy * dy )
	local a = math.atan( dy, dx )
	local ray = ( sin( a * 16 + 0.4 ) > 0.25 ) and 0.07 or 0
	local v = 0.92 - d / 150 + ray * clamp( 1.3 - d / 150, 0, 1 )
	put( bg, x, y, shade( BG, clamp( v, 0, 0.99 ), x, y, 0.9 ) )
end end
-- two depths of rock: columns at the sides, teeth from the ceiling
local function rock( name, seed, col, edge, side, tooth )
	local l = layer( name )
	local function n( t ) return sin( t * 0.11 + seed ) * 5 + sin( t * 0.27 + seed * 2.3 ) * 3 + sin( t * 0.61 + seed * 4.1 ) * 1.6 end
	for y = 0, H - 1 do
		local wl = side + n( y ) + abs( y - 130 ) * 0.12
		local wr = side + n( y + 300 ) + abs( y - 130 ) * 0.12
		for x = 0, W - 1 do if x < wl or W - 1 - x < wr then put( l, x, y, col ) end end
	end
	for _, t in ipairs( tooth ) do
		for y = 0, t[ 2 ] do
			local w = t[ 3 ] * ( 1 - y / t[ 2 ] ) ^ 1.3 + 0.4 + n( y * 2 + t[ 1 ] ) * 0.12
			for x = floor( t[ 1 ] - w ), floor( t[ 1 ] + w ) do put( l, x, y, col ) end
		end
	end
	for y = 0, H - 1 do for x = 0, W - 1 do   -- the edge that faces the wheel catches its light
		if get( l, x, y ) == col then
			local sx = x < CX and 1 or -1
			if not get( l, x + sx, y ) and x + sx > 0 and x + sx < W - 1 then put( l, x, y, edge ) end
		end
	end end
end
rock( "rocha longe", 1.7, hex( "2a1743" ), hex( "6d3560" ), 13, { { 30, 58, 12 }, { 58, 30, 9 }, { 196, 34, 9 }, { 214, 24, 12 }, { 84, 16, 9 }, { 170, 13, 8 } } )
rock( "rocha perto", 4.2, hex( "170d28" ), hex( "43224f" ), 4, { { 12, 74, 13 }, { 44, 26, 12 }, { 248, 60, 12 }, { 206, 17, 10 } } )

---------------------------------------------------------------- the wheel: rim, 8 spokes, 8 handles, hub
local wheel = layer( "roda" )
for y = 0, H - 1 do for x = 0, W - 1 do
	local dx, dy = x + 0.5 - CX, y + 0.5 - WY
	local d = sqrt( dx * dx + dy * dy )
	local a = math.atan( dy, dx )
	local v
	local function bevel( off, half )   -- a round bar: off = distance from its middle, lit from above
		local t = off / half
		return 0.56 - t * 0.38
	end
	if d < 75 then
		local s = floor( a / ( pi / 4 ) + 0.5 ) * pi / 4
		local along, across = dx * cos( s ) + dy * sin( s ), -dx * sin( s ) + dy * cos( s )
		local lit = ( cos( s ) >= -0.01 ) and across or -across
		if along > 9 and along < 46 and abs( across ) < 2.6 + ( along > 38 and ( along - 38 ) * 0.35 or 0 ) then v = bevel( lit, 3.4 ) end
		if along > 52 and along < 60 and abs( across ) < 2.4 then v = bevel( lit, 3 ) end
		local kx, ky = dx - cos( s ) * 63, dy - sin( s ) * 63
		local kd = sqrt( kx * kx + ky * ky )
		if kd < 5.6 then v = 0.6 - ( kx * 0.45 + ky ) / 5.6 * 0.42 end
		if d > 43 and d < 54 then
			v = bevel( ( d - 48.5 ) * ( dy < 0 and -1 or 1 ), 5.5 )
			if abs( d - 48.5 ) < 0.7 then v = v - 0.28 end
			if abs( across ) < 1.6 and abs( d - 48.5 ) < 2.4 then v = 0.95 end
		end
		if d < 12 then v = 0.6 - dy / 12 * 0.35 end
	end
	if v then put( wheel, x, y, shade( GOLD, clamp( v, 0, 0.99 ), x, y, 0.25 ) ) end
end end
outline( wheel, hex( "2a1020" ) )

---------------------------------------------------------------- Mahoraga
-- each group is a list of shapes blended together by k; groups never blend with one another
local groups = {}
local function group( mat, k ) local g = { mat = mat, k = k } table.insert( groups, g ) return g end
local function cap( g, a, b, ra, rb ) table.insert( g, { "c", a, b, ra, rb or ra } ) end
local function ell( g, c, r ) table.insert( g, { "e", c, r } ) end
local function both( f ) f( -1 ) f( 1 ) end

local body = group( SKIN, 3 )
ell( body, { CX, 146, -2 }, { 35, 29, 17 } )
ell( body, { CX, 178, -2 }, { 25, 28, 14 } )
cap( body, { CX, 96, 0 }, { CX, 120, 2 }, 11, 13 )
both( function( s )
	ell( body, { CX + s * 15.5, 137, 12 }, { 16.5, 11.5, 9 } )
	cap( body, { CX + s * 7, 108, -3 }, { CX + s * 36, 119, -3 }, 7, 8 )
	cap( body, { CX + s * 32, 140, -5 }, { CX + s * 21, 176, -4 }, 9, 6 )
	cap( body, { CX + s * 9, 104, 8 }, { CX + s * 2, 122, 12 }, 2.6, 2 )
	for i = 0, 2 do ell( body, { CX + s * 6.6, 157 + i * 10, 11.5 - i * 0.4 }, { 6.2, 4.8, 4.5 } ) end
	for i = 0, 2 do cap( body, { CX + s * 28, 154 + i * 8, 5.5 }, { CX + s * 18, 158 + i * 8, 9 }, 3, 2 ) end
end )

both( function( s )   -- arms: raised on both sides
	local arm = group( SKIN, 3 )
	ell( arm, { CX + s * 45, 124, 3 }, { 15.5, 15, 14 } )
	cap( arm, { CX + s * 48, 128, 4 }, { CX + s * 78, 149, 7 }, 11.5, 9 )
	ell( arm, { CX + s * 63, 134, 9 }, { 12, 8.5, 9 } )
	ell( arm, { CX + s * 80, 150, 7 }, { 9, 9, 9 } )
	local fore = group( WRAP, 2 )
	fore.stripe = { CX + s * 80, 150, CX + s * 96, 112 }
	cap( fore, { CX + s * 81, 146, 9 }, { CX + s * 95, 116, 16 }, 11, 7.5 )
end )

local hand = group( SKIN, 2 )   -- the open claw, on the left
ell( hand, { 31, 106, 19 }, { 10.5, 10.5, 6.5 } )
local claws = group( CLAW, 1 )
for _, f in ipairs( {
	{ { 23, 101 }, { 13, 92 }, { 13, 81 }, { 17, 72 } },
	{ { 27, 97 }, { 22, 84 }, { 24, 73 }, { 30, 64 } },
	{ { 33, 97 }, { 34, 83 }, { 38, 73 }, { 45, 66 } },
	{ { 38, 100 }, { 44, 89 }, { 49, 82 }, { 56, 78 } },
	{ { 38, 109 }, { 49, 107 }, { 56, 100 }, { 61, 94 } } } ) do
	cap( hand, { f[ 1 ][ 1 ], f[ 1 ][ 2 ], 21 }, { f[ 2 ][ 1 ], f[ 2 ][ 2 ], 25 }, 3.9, 3.4 )
	cap( hand, { f[ 2 ][ 1 ], f[ 2 ][ 2 ], 25 }, { f[ 3 ][ 1 ], f[ 3 ][ 2 ], 29 }, 3.4, 2.6 )
	cap( claws, { f[ 3 ][ 1 ], f[ 3 ][ 2 ], 30 }, { f[ 4 ][ 1 ], f[ 4 ][ 2 ], 33 }, 2.5, 0.3 )
end
local fist = group( SKIN, 1.5 )   -- the fist behind the blade, on the right
ell( fist, { 218, 107, 17 }, { 9.5, 10, 8 } )
for i = 0, 3 do cap( fist, { 210, 100 + i * 4.6, 22 }, { 220, 99 + i * 4.6, 26 }, 2.7, 2.7 ) end

local head = group( SKIN, 3 )
ell( head, { CX, 80, 10 }, { 15.5, 18, 16 } )
ell( head, { CX, 97, 13 }, { 12, 9.5, 12 } )
cap( head, { CX, 82, 26 }, { CX, 87.5, 29 }, 2, 2.6 )
both( function( s )
	cap( head, { CX + s * 2.5, 80, 26 }, { CX + s * 13, 75.5, 20 }, 3, 3 )
	ell( head, { CX + s * 10, 89, 19 }, { 5, 4, 5 } )
end )
both( function( s )   -- the four wings that grow from his eyes, each a fan of feathers
	for _, w in ipairs( { { 0, 74, { { 60, 27, 4.6 }, { 54, 37, 4.4 }, { 45, 46, 4 } } }, { 1, 80, { { 69, 63, 4.6 }, { 61, 72, 4.4 }, { 50, 80, 4 } } } } ) do
		for i, f in ipairs( w[ 3 ] ) do
			local g = group( SKIN, 1 )
			local rx, ry, z = CX + s * 11, w[ 2 ] + i, 27 - i * 2.2 - w[ 1 ] * 3
			local mx, my = rx + ( s * f[ 1 ] - s * 11 ) * 0.45, ry + ( f[ 2 ] - ry ) * 0.38 + 2
			cap( g, { rx, ry, z }, { mx, my, z - 2 }, 2.6, f[ 3 ] )
			cap( g, { mx, my, z - 2 }, { CX + s * f[ 1 ], f[ 2 ], z - 7 }, f[ 3 ], 0.4 )
		end
	end
end )
local cloth = group( CLOTH, 4 )
ell( cloth, { CX, 208, 0 }, { 38, 24, 19 } )
local belt = group( WRAP, 1 )
cap( belt, { CX - 25, 186, 9 }, { CX, 189, 16 }, 4, 4 )
cap( belt, { CX, 189, 16 }, { CX + 25, 186, 9 }, 4, 4 )

local function dist( p, x, y, z )
	if p[ 1 ] == "c" then
		local a, b = p[ 2 ], p[ 3 ]
		local bx, by, bz = b[ 1 ] - a[ 1 ], b[ 2 ] - a[ 2 ], b[ 3 ] - a[ 3 ]
		local t = clamp( ( ( x - a[ 1 ] ) * bx + ( y - a[ 2 ] ) * by + ( z - a[ 3 ] ) * bz ) / ( bx * bx + by * by + bz * bz ), 0, 1 )
		local dx, dy, dz = x - a[ 1 ] - bx * t, y - a[ 2 ] - by * t, z - a[ 3 ] - bz * t
		return sqrt( dx * dx + dy * dy + dz * dz ) - ( p[ 4 ] + ( p[ 5 ] - p[ 4 ] ) * t )
	end
	local c, r = p[ 2 ], p[ 3 ]
	local dx, dy, dz = ( x - c[ 1 ] ) / r[ 1 ], ( y - c[ 2 ] ) / r[ 2 ], ( z - c[ 3 ] ) / r[ 3 ]
	local k0 = sqrt( dx * dx + dy * dy + dz * dz )
	if k0 < 0.001 then return -min( r[ 1 ], r[ 2 ], r[ 3 ] ) end
	dx, dy, dz = dx / r[ 1 ], dy / r[ 2 ], dz / r[ 3 ]
	return k0 * ( k0 - 1 ) / sqrt( dx * dx + dy * dy + dz * dz )
end
local function map( list, k, x, y, z )
	local d = 1e9
	for i = 1, #list do
		local e = dist( list[ i ], x, y, z )
		local h = max( k - abs( d - e ), 0 ) / k
		d = min( d, e ) - h * h * k * 0.25
	end
	return d
end
local function near( g, x, y )   -- the shapes of g this pixel's ray can touch
	local l = {}
	for _, p in ipairs( g ) do
		local d
		if p[ 1 ] == "c" then
			local a, b = p[ 2 ], p[ 3 ]
			local bx, by = b[ 1 ] - a[ 1 ], b[ 2 ] - a[ 2 ]
			local t = clamp( ( ( x - a[ 1 ] ) * bx + ( y - a[ 2 ] ) * by ) / max( bx * bx + by * by, 0.01 ), 0, 1 )
			d = sqrt( ( x - a[ 1 ] - bx * t ) ^ 2 + ( y - a[ 2 ] - by * t ) ^ 2 ) - max( p[ 4 ], p[ 5 ] )
		else
			local c, r = p[ 2 ], p[ 3 ]
			d = max( abs( x - c[ 1 ] ) - r[ 1 ], abs( y - c[ 2 ] ) - r[ 2 ] )
		end
		if d < g.k + 2 then l[ #l + 1 ] = p end
	end
	return l
end

local depth, gid, light = {}, {}, {}
for y = 0, 215 do for x = 0, W - 1 do
	local bz, best, bl = -60, nil, nil
	for gi, g in ipairs( groups ) do
		local l = near( g, x + 0.5, y + 0.5 )
		if #l > 0 then
			local z = 50
			for _ = 1, 70 do
				local d = map( l, g.k, x + 0.5, y + 0.5, z )
				if d < 0.05 then if z > bz then bz, best, bl = z, gi, l end break end
				z = z - d * 0.9
				if z <= bz then break end
			end
		end
	end
	if best then
		local i, k = y * W + x, groups[ best ].k
		depth[ i ], gid[ i ] = bz, best
		local X, Y, e = x + 0.5, y + 0.5, 0.35
		local nx = map( bl, k, X + e, Y, bz ) - map( bl, k, X - e, Y, bz )
		local ny = map( bl, k, X, Y + e, bz ) - map( bl, k, X, Y - e, bz )
		local nz = map( bl, k, X, Y, bz + e ) - map( bl, k, X, Y, bz - e )
		local m = sqrt( nx * nx + ny * ny + nz * nz ) + 1e-6
		nx, ny, nz = nx / m, ny / m, nz / m
		local ao = clamp( map( bl, k, X + nx * 5, Y + ny * 5, bz + nz * 5 ) / 5, 0, 1 )
		light[ i ] = { nx, ny, nz, ao }
	end
end end

local boss = layer( "mahoraga" )
for y = 0, 215 do for x = 0, W - 1 do
	local i = y * W + x
	local n = light[ i ]
	if n then
		local nx, ny, nz, ao = n[ 1 ], n[ 2 ], n[ 3 ], n[ 4 ]
		local g = groups[ gid[ i ] ]
		local key = max( 0, nx * -0.42 + ny * -0.62 + nz * 0.66 )
		local v = ( 0.1 + key * 0.85 ) * ( 0.35 + 0.65 * ao )
		if g == body then v = v * ( y < 122 and 0.5 or 1 ) * ( y > 160 and 1 - ( y - 160 ) / 90 or 1 ) end   -- the head's shadow; darker below
		if g.stripe then
			local s = g.stripe
			local ax, ay = s[ 3 ] - s[ 1 ], s[ 4 ] - s[ 2 ]
			local L = sqrt( ax * ax + ay * ay )
			local t = ( ( x - s[ 1 ] ) * ax + ( y - s[ 2 ] ) * ay ) / L
			local u = ( ( x - s[ 1 ] ) * ay - ( y - s[ 2 ] ) * ax ) / L
			if ( t + u * 0.45 + 60 ) % 7 < 1.3 then v = v * 0.45 end
		end
		local c = shade( g.mat, clamp( v, 0, 0.99 ), x, y, 0.3 )
		-- the wheel behind him: golden light on the edges that look up and away
		local rim = -ny * 0.75 - nz * 0.55 + ( x < CX and nx or -nx ) * 0.25
		if g ~= cloth and ( g ~= body or y < 128 ) and rim > 0.42 and nz < 0.55 then c = rim > 0.62 and RIM2 or RIM end
		-- the wizard's spell below: cold light on what faces it
		local lx, ly, lz = 111 - x, 168 - y, 42 - depth[ i ]
		local ld = sqrt( lx * lx + ly * ly + lz * lz )
		local mg = max( 0, ( nx * lx + ny * ly + nz * lz ) / ld ) * clamp( 1.1 - ld / 52, 0, 1 )
		if mg + dither( x, y ) * 0.22 > 0.24 then c = shade( COLD, clamp( v * 0.55 + mg * 0.75, 0, 0.99 ), x, y, 0.3 ) end
		-- ink where something nearer covers this
		for _, o in ipairs( { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } ) do
			local j = ( y + o[ 2 ] ) * W + x + o[ 1 ]
			if depth[ j ] and gid[ j ] ~= gid[ i ] and depth[ j ] - depth[ i ] > 1.5 then c = INK end
		end
		put( boss, x, y, c )
	end
end end

-- face: eyes that burn under the brow, and the grin
both( function( s )
	local function at( i ) return CX - 0.5 + s * ( 6.5 + i ), 84 - i * 0.6 end   -- i grows outward: slanted, angry
	for i = -5, 5 do
		local x, y = at( i )
		for d = -2, 2 do if abs( i ) < 5 or d == 0 then put( boss, x, y + d, INK ) end end
	end
	for i = -3, 3 do
		local x, y = at( i )
		put( boss, x, y, abs( i ) < 2 and hex( "fff6c0" ) or hex( "ffb02e" ) )
		if i < 3 then put( boss, x, y + 1, hex( "f0702a" ) ) end
	end
end )
for i = -11, 11 do
	local top, bot = 93 - ( i * i ) * 0.035, 101 - ( i * i ) * 0.058
	for yy = floor( top + 0.5 ), floor( bot + 0.5 ) do put( boss, CX - 0.5 + i, yy, INK ) end
	if abs( i ) < 10 then
		local mid = ( top + bot ) / 2
		for yy = floor( top + 1.5 ), floor( bot - 0.5 ) do
			if ( i + 12 ) % 4 ~= 0 and floor( mid + 0.5 ) ~= yy then put( boss, CX - 0.5 + i, yy, yy < mid and SKIN[ 6 ] or SKIN[ 5 ] ) end
		end
	end
end

-- the Sword of Extermination strapped to the raised forearm
local function blade( x, y )
	local t = ( 128 - y ) / 104
	local mx = 219.5 + t * 20
	if y < 34 then return STEEL[ 6 ] end
	if abs( x - mx ) < 0.9 then return STEEL[ 1 ] end
	if x < mx then return ( x - mx < -4.6 ) and STEEL[ 6 ] or ( ( floor( y + x * 0.6 ) % 23 < 5 ) and STEEL[ 6 ] or STEEL[ 5 ] ) end
	return ( x - mx > 4 ) and STEEL[ 2 ] or ( ( floor( y - x * 0.5 ) % 19 < 3 ) and STEEL[ 4 ] or STEEL[ 3 ] )
end
poly( boss, { { 210, 133 }, { 229, 135 }, { 246, 50 }, { 241, 20 }, { 226, 52 } }, INK )
poly( boss, { { 212, 131 }, { 227, 133 }, { 244.6, 50 }, { 240.6, 24 }, { 227.6, 53 } }, blade )
for _, y0 in ipairs( { 118, 125 } ) do
	for x = 210, 229 do
		local yy = y0 + ( x - 208 ) * 0.12
		put( boss, x, yy - 1, INK ) put( boss, x, yy, WRAP[ 5 ] ) put( boss, x, yy + 1, WRAP[ 3 ] ) put( boss, x, yy + 2, INK )
	end
end
outline( boss, INK )

---------------------------------------------------------------- the ledge
local ledge = layer( "chao" )
for x = 0, W - 1 do
	local y0 = 199 + sin( x * 0.09 ) * 1.6 + sin( x * 0.31 + 1 ) * 1.1 - max( 0, abs( x - CX ) - 55 ) * 0.13
	for y = floor( y0 ), H - 1 do
		local d = y - floor( y0 )
		local c = hex( "150b24" )
		if d == 0 then c = ( abs( x - CX ) < 40 ) and MAG or hex( "7a3f86" )
		elseif d < 4 and ( x * 7 + y * 13 ) % 11 < 4 - d then c = hex( "43224f" ) end
		put( ledge, x, y, c )
	end
end

---------------------------------------------------------------- the wizard, seen from behind
local wiz = layer( "mago" )
local function robe( x, y ) return shade( ROBE, clamp( 0.62 - ( x - 120 ) / 30 - ( y - 164 ) / 110, 0.05, 0.9 ), x, y, 0.3 ) end
poly( wiz, { { 123, 172 }, { 133, 172 }, { 138, 184 }, { 143, 201 }, { 113, 201 }, { 118, 184 } }, robe )
poly( wiz, { { 128, 157 }, { 134, 154 }, { 137, 157 }, { 135, 162 }, { 136, 169 }, { 133, 175 }, { 123, 175 }, { 120, 169 }, { 122, 162 } }, robe )
line( wiz, 122, 174, 134, 174, ROBE[ 1 ] )
line( wiz, 129, 160, 131, 172, ROBE[ 2 ] )
line( wiz, 121, 163, 121, 170, ROBE[ 6 ] )
poly( wiz, { { 125, 173 }, { 122, 180 }, { 112, 175 }, { 114, 171 } }, function( x ) return x < 116 and ROBE[ 6 ] or ROBE[ 5 ] end )
poly( wiz, { { 132, 173 }, { 138, 184 }, { 135, 187 }, { 130, 180 } }, ROBE[ 2 ] )
for _, f in ipairs( { { 126, 178, 124, 200 }, { 131, 180, 134, 200 } } ) do line( wiz, f[ 1 ], f[ 2 ], f[ 3 ], f[ 4 ], ROBE[ 1 ] ) end
line( wiz, 119, 186, 137, 186, hex( "d99a3a" ) )
put( wiz, 112, 173, hex( "f2c79a" ) ) put( wiz, 112, 172, hex( "f2c79a" ) ) put( wiz, 111, 173, hex( "f2c79a" ) )
line( wiz, 113, 176, 109, 166, hex( "8a5a34" ) )
outline( wiz, INK )

---------------------------------------------------------------- spells: the harms flying at him, and embers
local fx = layer( "feiticos" )
for r = 7, 1, -1 do   -- the glow on the wand
	for a = 0, 63 do
		local t = a / 64 * 2 * pi
		local k = r * ( a % 8 == 0 and 1.6 or 0.55 )
		put( fx, 108 + cos( t ) * k, 163 + sin( t ) * k, r > 4 and MAG or ( r > 2 and MAG2 or hex( "ffffff" ) ) )
	end
end
local function comet( x, y, dx, dy, len, r, c )   -- head at x,y; the tail trails toward dx,dy
	for i = len, 0, -1 do
		local t = i / len
		local rr = r * ( 1 - t ) ^ 0.7
		local cx, cy = x + dx * i, y + dy * i + sin( i * 0.5 ) * t * 1.5
		for yy = -4, 4 do for xx = -4, 4 do
			local d = sqrt( xx * xx + yy * yy )
			if d <= rr and ( t < 0.5 or ( floor( cx + xx ) + floor( cy + yy ) ) % 2 == 0 ) then
				put( fx, cx + xx, cy + yy, t < 0.12 and d < rr * 0.55 and c[ 1 ] or ( t < 0.45 and c[ 2 ] or c[ 3 ] ) )
			end
		end end
	end
end
comet( 73, 166, -0.55, 0.8, 34, 4.2, ramp( "fff2b0", "ff9a2e", "c53a2a" ) )
comet( 36, 170, -0.5, 0.75, 24, 3.2, ramp( "f4ffc0", "8fdc3a", "3c7f3a" ) )
comet( 222, 168, 0.5, 0.75, 26, 3.2, ramp( "ffffff", "8fe0f5", "3f7fc0" ) )
do   -- lightning into his side
	local x, y = 208, 197
	for _, q in ipairs( { { 200, 186 }, { 204, 183 }, { 191, 172 }, { 196, 169 }, { 182, 160 }, { 186, 157 }, { 173, 149 } } ) do
		for d = 0, 1 do line( fx, x + 1, y + d, q[ 1 ] + 1, q[ 2 ] + d, hex( "6a5cf0" ) ) end
		x, y = q[ 1 ], q[ 2 ]
	end
	x, y = 208, 197
	for _, q in ipairs( { { 200, 186 }, { 204, 183 }, { 191, 172 }, { 196, 169 }, { 182, 160 }, { 186, 157 }, { 173, 149 } } ) do
		line( fx, x, y, q[ 1 ], q[ 2 ], hex( "f4f2ff" ) )
		x, y = q[ 1 ], q[ 2 ]
	end
end
for _ = 1, 90 do   -- embers off the wheel
	local a, r = math.random() * 2 * pi, 58 + math.random() ^ 0.7 * 70
	local x, y = floor( CX + cos( a ) * r ), floor( WY + sin( a ) * r )
	if y < 196 and not get( boss, x, y ) then put( fx, x, y, ( { RIM, RIM2, hex( "e0663a" ) } )[ math.random( 3 ) ] ) end
end

---------------------------------------------------------------- title
local title = layer( "titulo" )
local OCT = { { 7, 0 }, { 20, 0 }, { 27, 7 }, { 27, 23 }, { 20, 30 }, { 7, 30 }, { 0, 23 }, { 0, 7 } }
local HOLE = { { 9, 6.5 }, { 18, 6.5 }, { 20, 9 }, { 20, 21 }, { 18, 23.5 }, { 9, 23.5 }, { 7, 21 }, { 7, 9 } }
local function box( a, b, c, d ) return { { a, b }, { c, b }, { c, d }, { a, d } } end
-- each letter: polygons in a 27x30 cell, "+" adds and "-" cuts, in order
local LET = {
	M = { { "+", box( 0, 0, 7, 30 ) }, { "+", box( 20, 0, 27, 30 ) }, { "+", { { 3, 0 }, { 8, 0 }, { 13.5, 11 }, { 19, 0 }, { 24, 0 }, { 24, 6 }, { 13.5, 24 }, { 3, 6 } } } },
	A = { { "+", { { 9, 0 }, { 18, 0 }, { 27, 30 }, { 19.5, 30 }, { 17.6, 23.5 }, { 9.4, 23.5 }, { 7.5, 30 }, { 0, 30 } } }, { "-", { { 13.5, 6 }, { 16.4, 17.5 }, { 10.6, 17.5 } } } },
	H = { { "+", box( 0, 0, 7, 30 ) }, { "+", box( 20, 0, 27, 30 ) }, { "+", box( 0, 12, 27, 18.5 ) } },
	O = { { "+", OCT }, { "-", HOLE } },
	R = { { "+", box( 0, 0, 7, 30 ) }, { "+", { { 0, 0 }, { 20, 0 }, { 27, 6 }, { 27, 13 }, { 21, 19 }, { 0, 19 } } }, { "-", { { 7, 6 }, { 18, 6 }, { 20, 8 }, { 20, 11 }, { 18, 13 }, { 7, 13 } } }, { "+", { { 9, 18 }, { 18, 18 }, { 27, 30 }, { 18.5, 30 } } } },
	G = { { "+", OCT }, { "-", HOLE }, { "-", box( 14, 10, 28, 15 ) }, { "+", box( 14, 15, 27, 20.5 ) } },
}
local mask, TY = {}, 204
for i = 1, 8 do
	local x0 = 9 + ( i - 1 ) * 30
	for y = 0, 29 do for x = 0, 26 do
		local on = false
		for _, p in ipairs( LET[ ( "MAHORAGA" ):sub( i, i ) ] ) do if inside( p[ 2 ], x + 0.5, y + 0.5 ) then on = p[ 1 ] == "+" end end
		if on then mask[ ( TY + y ) * W + x0 + x ] = y end
	end end
end
for i in pairs( mask ) do   -- ink and depth under the letters
	local x, y = i % W, i // W
	for dy = -2, 4 do for dx = -2, 2 do if abs( dx ) + abs( dy ) < 5 then put( title, x + dx, y + dy, INK ) end end end
end
for i in pairs( mask ) do for d = 1, 2 do put( title, i % W, i // W + d, hex( "7a1f2b" ) ) end end
local FIRE = ramp( "fff6c4", "ffe07a", "ffbe45", "f78a34", "e2562f", "c0332f" )
for i, y in pairs( mask ) do
	local c = shade( FIRE, y / 30, i % W, i // W, 0.8 )
	if not mask[ i - W ] then c = hex( "ffffff" ) end
	put( title, i % W, i // W, c )
end
local F = {   -- 5x5 letters for the line below
	A = { ".###.", "#...#", "#####", "#...#", "#...#" }, D = { "####.", "#...#", "#...#", "#...#", "####." },
	P = { "####.", "#...#", "####.", "#....", "#...." }, T = { "#####", "..#..", "..#..", "..#..", "..#.." },
	O = { ".###.", "#...#", "#...#", "#...#", ".###." }, N = { "#...#", "##..#", "#.#.#", "#..##", "#...#" },
	Y = { "#...#", ".#.#.", "..#..", "..#..", "..#.." }, H = { "#...#", "#...#", "#####", "#...#", "#...#" },
	I = { "###", ".#.", ".#.", ".#.", "###" }, G = { ".####", "#....", "#..##", "#...#", ".####" }, [ " " ] = { "..", "..", "..", "..", ".." },
}
local text, w = "ADAPT TO ANYTHING", 0
for ch in text:gmatch( "." ) do w = w + ( #F[ ch ][ 1 ] + 1 ) * 2 end
local tx = floor( ( W - w ) / 2 ) + 1
for ch in text:gmatch( "." ) do
	for r, row in ipairs( F[ ch ] ) do for c = 1, #row do
		if row:sub( c, c ) == "#" then
			for a = 0, 1 do for b = 0, 1 do put( title, tx + ( c - 1 ) * 2 + a, 241 + ( r - 1 ) * 2 + b, r < 4 and hex( "f1ead8" ) or hex( "bfb3c4" ) ) end end
		end
	end end
	tx = tx + ( #F[ ch ][ 1 ] + 1 ) * 2
end

---------------------------------------------------------------- to Aseprite
local spr = Sprite( W, H, ColorMode.RGB )
for n, l in ipairs( layers ) do
	local lay = n == 1 and spr.layers[ 1 ] or spr:newLayer()
	lay.name = l.name
	local img = Image( W, H, ColorMode.RGB )
	for i, c in pairs( l.px ) do img:drawPixel( i % W, i // W, c ) end
	spr:newCel( lay, 1, img, Point( 0, 0 ) )
end
spr:saveAs( out .. "/capa.aseprite" )
spr:resize( W * 4, H * 4 )
spr:saveCopyAs( out .. "/capa.png" )
print( "ok" )
