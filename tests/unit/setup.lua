-- What the fake game doesn't have: marshal as text, lfs and the save folder list, all on w.files.
local world = require("world")
local S = { drawn = 0, line = {} }   -- drawn: windows on the HUD, line: the message in the middle

local function ser(v)
	if type(v) == "table" then
		local t = {}
		for k, x in pairs(v) do t[#t + 1] = "[" .. ser(k) .. "]=" .. ser(x) end
		return "{" .. table.concat(t, ",") .. "}"
	end
	return type(v) == "string" and string.format("%q", v) or type(v) == "number" and string.format("%.17g", v) or tostring(v)
end
S.make, S.encode = nil, ser
function S.decode(s) return (assert(loadstring("return " .. s)))() end

local current
local function files() return current and current.files or {} end
local function make(o)
	o = o or {}
	local g = {
		marshal = { encode = ser, decode = S.decode },
		lfs = {
			mkdir = function() end,                           -- no lfs.dir: it kills the 64-bit game (docs\game-facts.md)
		},
		-- GAMMA's "174- Save Name Change": the character's name, and an error while there is no player yet. The log keeps the Windows name.
		user_name = function() return current.G.db.actor:character_name() end,
		actor_menu = { set_msg = function(_, m) S.said = m end, is_hud_free = function() return true end },
		get_hud = function()
			return {
				GetCustomStatic = function() return S.line end,
				AddDialogToRender = function() S.drawn = S.drawn + 1 end, RemoveDialogToRender = function() S.drawn = S.drawn - 1 end,
			}
		end,
		FS = { FS_ListFiles = 1, FS_RootOnly = 2, FS_sort_by_modif_down = 3 },
		bit_or = function(a, b) return a + b end,
		getFS = function()
			return {
				file_delete = function(_, _, file) files()["$game_saves$/" .. file] = nil end,
				update_path = function(_, root, file) return root .. "/" .. file end,
				exist = function(_, _, file) return files()["$game_saves$/" .. file] and 1 end,
				file_list_open_ex = function(_, root)
					local names = {}
					if root == "$logs$" then
						for path in pairs(files()) do names[#names + 1] = path:match("^%$logs%$/(xray_.*%.bkp)$") end
						table.sort(names)                                 -- xray_old first; only sorting by date puts xray_tester first
						return { Sort = function(_, how) if how == 3 then table.sort(names, function(a, b) return a > b end) end end, Size = function() return #names end, GetAt = function(_, i) return { NameFull = function() return names[i + 1] end } end }
					end
					for path in pairs(files()) do local n = path:match("^%$game_saves%$/(.*)%.scoc$") if n then names[#names + 1] = n .. ".scop" end end
					table.sort(names, function(a, b) return a > b end)
					return { Sort = function() end, Size = function() return #names end, GetAt = function(_, i) return { NameFull = function() return names[i + 1] end } end }
				end,
			}
		end,
	}
	for k, v in pairs(o.globals or {}) do g[k] = v end
	return {
		scripts = { "ironman_expanded", "ironman_expanded_guard", "ironman_expanded_mcm", "ironman_expanded_record", "ironman_expanded_ui" },
		start = { "gamemode_ironman", "alife_storage_manager" }, mcm = o.mcm or {}, globals = g, dirs = { "mods/ironman-expanded/tests/unit/stubs" },
	}
end

function S.ironman(o)
	local im = { uuid = "1.5.3_12345", death_limit = 3, death_count = 0, granted_lives = 0, life_feature = true, life_cycle = 24, sleep_hrs = 0 }
	for k, v in pairs(o or {}) do im[k] = v end
	return im
end

local function begin(opts, state, how)
	opts.globals.test_state, opts.globals.test_decode = function() return state end, S.decode
	local w = how(opts)
	current = w
	local device = w.G.device
	w.G.device = function() local d = device() d.pause = function() end d.frame = math.floor(w.now / 10) return d end
	return w
end

S.make = make

-- a game with an Ironman state; o.ironman changes it, o.mcm = options without the prefix
function S.game(o)
	o = o or {}
	local mcm = {}
	for k, v in pairs(o.mcm or {}) do mcm["ironman_expanded/" .. k] = v end
	local opts = make{ mcm = mcm, globals = o.globals }
	current = { files = {} }
	return begin(opts, { ironman = S.ironman(o.ironman) }, world.new)
end

function S.save(w, name)
	current = w
	w.G.SendScriptCallback("save_state", w.G.alife_storage_manager.get_state())
	w.files["$game_saves$/" .. name .. ".scoc"] = ser(w.G.alife_storage_manager.get_state())
end

-- ending: nil = quit; "crash" = an error at the end of the log; "kill" = the log just stops
function S.load(w, name, ending)
	current = w
	if ending then
		w.files["$logs$/xray_old.bkp"] = "another user's log"
		w.files["$logs$/xray_tester.bkp"] = (w:saw("[Ironman Expanded] session") or "") .. "\nbla\n" .. (ending == "crash" and "xrDebugNew.cpp (787): UnhandledFilter\n" or "")
	else
		w.G.SendScriptCallback("actor_on_net_destroy", w.binder)
	end
	local data = S.decode(w.files["$game_saves$/" .. name .. ".scoc"])
	return begin(w.opts, data, function() return w:reload(data) end)
end

function S.im(w) return w.G.alife_storage_manager.get_state().ironman end
function S.lives(w) return S.im(w).death_limit - S.im(w).death_count end
function S.rec(w) return (w.G.ironman_expanded.live()) end
function S.preview(w, name) return w.G.ironman_expanded.preview(name) end
-- vanilla's handler counts the death in every file, then the player really dies
function S.die(w)
	w.G.SendScriptCallback("actor_on_before_death", 65535, {})
	w:e(0).alive = false
	w.G.SendScriptCallback("actor_on_death")
end
return S
