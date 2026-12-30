-- Random orders of play, danger, saves, loads, crashes, deaths: docs\rules.md as checks.
package.path = package.path .. ";" .. (debug.getinfo(1, "S").source:match("^@(.*[\\/])") or "./") .. "?.lua"
local S = require("setup")
local opts = S.make{ globals = {
	test_decode = S.decode,
	test_state = function() return { ironman = S.ironman() } end,
} }

local function load(ending)
	return function(w, rnd)
		local names = {}
		for path in pairs(w.files) do names[#names + 1] = path:match("^%$game_saves%$/(.*)%.scoc$") end
		table.sort(names)
		if not names[1] or not S.rec(w) then return end
		local new = S.load(w, names[rnd(#names)], ending)
		new.notes.fresh = true
		return new
	end
end
local function save(name) return function(w) if S.rec(w) then S.save(w, name) end end end

return {
	opts = opts,
	actions = {
		["play 30 s"] = function(w) w:advance(30000, 1000) end,
		["play 5 min"] = function(w) w:advance(300000, 5000) end,
		["danger"] = function(w) w.G.ironman_expanded.in_danger = function() return true end w:advance(3000, 1000) end,
		["save a"] = save("a"), ["save b"] = save("b"),
		["load"] = load(), ["crash, load"] = load("crash"), ["kill, load"] = load("kill"),
		["die, load"] = function(w, rnd)
			if not S.rec(w) then return end
			S.die(w)
			local new = load()(w, rnd)
			if not new then w:e(0).alive = true return end
			new:e(0).alive = true
			return new
		end,
		["sleep 8 h"] = function(w) w.G.SendScriptCallback("actor_on_sleep", 8) end,
	},
	rules = {
		["taken lives never come back"] = function(w)
			local r = S.rec(w)
			if not r then return true end
			local before = w.notes.taken or 0
			w.notes.taken = r.taken
			return r.taken >= before, r.taken .. " after " .. before
		end,
		["the living have a life left"] = function(w)
			return not S.rec(w) or S.lives(w) >= 1, "lives " .. S.lives(w)
		end,
		["the same save again at once is free"] = function(w)
			local r = S.rec(w)
			if not r or r.cur_lost > 2 then return true end
			local v = w.G.ironman_expanded.judge(r, S.im(w))
			return not (S.im(w).ie and S.im(w).ie.n == r.cur) or not v.cost, v.why
		end,
	},
	without = { ["save and load"] = true },
}
