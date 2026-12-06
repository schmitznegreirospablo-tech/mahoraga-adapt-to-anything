-- Test helpers for tools/luatest.exe: maps the game's paths to this repo and stubs the bits of the Noita API the
-- mod touches at load time. Each test file runs in a fresh Lua state and starts with dofile("tests/lib.lua").
T = { settings = {}, store = {}, frame = 0, printed = {} }

local loaded = {}
function dofile_once( path )
	if loaded[ path ] then return end
	loaded[ path ] = true
	local real = path:gsub( "^mods/mahoraga/", "mod/mahoraga/" ):gsub( "^data/", "vanilla/data/" )
	dofile( real )
end

function T.eq( a, b, msg )
	if a ~= b then error( ( msg or "values differ" ) .. ": expected " .. tostring( b ) .. ", got " .. tostring( a ), 2 ) end
end

function T.list_eq( a, b, msg )
	T.eq( #a, #b, ( msg or "list" ) .. " length" )
	for i = 1, #b do T.eq( a[ i ], b[ i ], ( msg or "list" ) .. " item " .. i ) end
end

function ModSettingGet( id ) return T.settings[ id ] end
function GameGetFrameNum() return T.frame end
function GamePrint( s ) table.insert( T.printed, s ) end
function GamePrintImportant( a, b ) table.insert( T.printed, tostring( a ) .. " | " .. tostring( b ) ) end
function GamePlaySound() end
function GamePlayAnimation() end
function EntityGetTransform() return 0, 0 end
function EntityLoad() return 0 end
function EntityHasTag() return false end
function EntityGetFirstComponent() return nil end
function EntityGetFirstComponentIncludingDisabled() return nil end
function EntityGetComponent() return nil end
function EntityGetComponentIncludingDisabled() return nil end
function EntityGetAllChildren() return nil end

-- Entity variables in a plain table instead of VariableStorageComponents (call after loading common.lua).
function T.use_table_storage()
	local function slot( e ) T.store[ e ] = T.store[ e ] or {}; return T.store[ e ] end
	function mh_get( e, name, default ) local v = slot( e )[ name ]; if v == nil then return default end; return v end
	function mh_set( e, name, value ) slot( e )[ name ] = value end
	mh_get_str = mh_get
	mh_set_str = mh_set
end
