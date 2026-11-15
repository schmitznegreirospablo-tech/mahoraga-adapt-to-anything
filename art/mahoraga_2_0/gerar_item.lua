-- Aseprite batch script (2.0): the summoning treasure (a small golden eight-spoked wheel) and its stone pedestal.
-- aseprite.exe -b --script-param out=<folder> --script gerar_item.lua   -> summon_item.png, pedestal.png
local out = app.params.out or "."

local function draw( map, palette, path )
	local h, w = #map, #map[1]
	local spr = Sprite( w, h, ColorMode.RGB )
	local img = spr.cels[1].image
	for y = 1, h do
		for x = 1, w do
			local c = palette[ map[y]:sub( x, x ) ]
			if c then img:drawPixel( x - 1, y - 1, Color( c[1], c[2], c[3], 255 ) ) end
		end
	end
	spr:saveAs( out .. "/" .. path .. ".aseprite" )
	spr:saveCopyAs( out .. "/" .. path .. ".png" )
	spr:close()
end

-- o outline, g gold, l light gold, d dark gold, w white core
local gold = { o = { 40, 24, 8 }, g = { 214, 160, 40 }, l = { 255, 226, 120 }, d = { 140, 92, 20 }, w = { 255, 250, 225 } }
draw( {
	"....o..o....",
	"...olo.olo..",
	".oo.ogggo.o.",
	"olloglldgold",
	".ogglwwlggo.",
	"..gdlwwldg..",
	"..gdlwwldg..",
	".ogglwwlggo.",
	"oddogddggold",
	".oo.ogddo.o.",
	"...odo.odo..",
	"....o..o....",
}, gold, "summon_item" )

-- o outline, s stone, l light stone, d dark stone, g gold inlay
local stone = { o = { 24, 20, 28 }, s = { 110, 104, 118 }, l = { 160, 154, 168 }, d = { 70, 64, 78 }, g = { 214, 160, 40 } }
draw( {
	"..oooooooooooooooooooo..",
	".ollllllllllllllllllllo.",
	".osssssssssssssssssssdo.",
	"..oooooooooooooooooooo..",
	"....olssssssssssssdo....",
	"....olsssgggggsssddo....",
	"....olssgsssssgssddo....",
	"....olssgsssssgssddo....",
	"....olsssgggggsssddo....",
	"....olssssssssssssdo....",
	"....olssssssssssssdo....",
	"....olssssssssssssdo....",
	"...oooooooooooooooooo...",
	"..ollllllllllllllllllo..",
	".osssssssssssssssssssdo.",
	".oooooooooooooooooooooo.",
}, stone, "pedestal" )
