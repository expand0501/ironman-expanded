package.path = package.path .. ";" .. (debug.getinfo(1, "S").source:match("^@(.*[\\/])") or "./") .. "?.lua"
local T, S = require("harness"), require("setup")


T.test("save, quit, load: free", function()
	local w = S.game()
	w:advance(5000) S.save(w, "a")
	w = S.load(w, "a")
	T.eq(S.lives(w), 3) T.eq(S.rec(w).reload_count, 0)
end)

T.test("twenty minutes thrown away cost a life, once", function()
	local w = S.game()
	S.save(w, "a") w:advance(1200000, 1000)
	T.eq(S.preview(w, "a").why, "life")
	w = S.load(w, "a")
	T.eq(S.lives(w), 2)
	w = S.load(w, "a")
	T.eq(S.lives(w), 2) T.eq(S.rec(w).taken, 1)
end)

T.test("under a minute is free, but not after danger", function()
	local w = S.game()
	S.save(w, "a") w:advance(30000, 1000)
	w = S.load(w, "a")
	T.eq(S.lives(w), 3)
	w:advance(5000)
	w.G.ironman_expanded.in_danger = function() return true end
	w:advance(5000)
	w = S.load(w, "a")
	T.eq(S.lives(w), 2)
end)

T.test("a death costs one life and the load after it nothing more", function()
	local w = S.game()
	S.save(w, "a") w:advance(1200000, 1000) S.die(w)
	w = S.load(w, "a")
	T.eq(S.lives(w), 2) T.eq(S.rec(w).deaths, 1) T.eq(S.rec(w).reload_count, 0)
end)

T.test("a copied save does not bring the life back", function()
	local w = S.game()
	S.save(w, "a")
	local copy = w.files["$game_saves$/a.scoc"]
	w:advance(100000, 1000) S.die(w)
	w.files["$game_saves$/a.scoc"] = copy
	w = S.load(w, "a")
	T.eq(S.lives(w), 2)
end)

T.test("the last death ends the run, a copy is refused", function()
	local w = S.game{ ironman = { death_limit = 1 } }
	S.save(w, "a")
	local copy = w.files["$game_saves$/a.scoc"]
	w:advance(100000, 1000)
	S.drawn = 0
	S.die(w)
	T.eq(S.drawn, 0)                                      -- Revival System's black screen would cover it
	w:advance(3000)
	T.eq(S.drawn, 1)
	w.files["$game_saves$/a.scoc"] = copy
	T.eq(S.preview(w, "a").refuse, "ended")
	w = S.load(w, "a")
	T.eq(S.rec(w), nil)
	w:advance(7000)
	T.ok(w:saw("console: disconnect"))
end)

T.test("last life: the next earned life is cancelled", function()
	local w = S.game{ ironman = { death_limit = 1 } }
	S.save(w, "a") w:advance(1200000, 1000)
	w = S.load(w, "a")
	T.eq(S.lives(w), 1) T.eq(w.G.ironman_expanded.debt(S.im(w)), 1)
	w:advance(5 * 3600 * 1000, 10000)                    -- 30 game hours
	T.eq(S.lives(w), 1) T.eq(w.G.ironman_expanded.debt(S.im(w)), 0)
	w:advance(4 * 3600 * 1000, 10000)
	T.eq(S.lives(w), 2)
end)

T.test("last life without earned lives: only the newest save", function()
	local w = S.game{ ironman = { death_limit = 1, life_feature = false } }
	S.save(w, "a") w:advance(200000, 1000) S.save(w, "b") w:advance(200000, 1000)
	T.eq(S.preview(w, "a").refuse, "last")
	T.eq(S.preview(w, "b").why, "newest")
	w = S.load(w, "b")
	T.eq(S.lives(w), 1) T.eq(S.rec(w).reload_count, 1)
	w:advance(5000)
	w.files["$game_saves$/b.scoc"] = nil
	T.eq(S.preview(w, "a").why, "newest")
end)

T.test("crash with an error is free, also in danger; an older save is not", function()
	for _, name in ipairs{ "a", "b" } do
		local w = S.game()
		S.save(w, "a") w:advance(200000, 1000) S.save(w, "b")
		w.G.ironman_expanded.in_danger = function() return true end
		w:advance(200000, 1000)
		w = S.load(w, name, "crash")
		T.eq(S.lives(w), name == "b" and 3 or 2) T.eq(S.rec(w).pardon_at, nil)
	end
end)

T.test("a crash seen by the main menu stays a crash when later starts push its log out", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	w.G.ironman_expanded.in_danger = function() return true end
	w:advance(200000, 1000)
	w.files["$logs$/xray_tester.bkp"] = w:saw("[Ironman Expanded] session") .. "\nxrDebugNew.cpp (787): UnhandledFilter\n"
	w.G.ironman_expanded_record.classify_last()
	w = S.load(w, "a", "kill")
	T.eq(S.lives(w), 3) T.eq(S.rec(w).pardon_at, nil)
end)

T.test("a kill in danger: pardoned once, then a life; safe: free", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	w = S.load(w, "a", "kill")
	T.eq(S.lives(w), 3) T.eq(S.rec(w).pardon_at, nil)
	for want = 3, 2, -1 do
		w.G.ironman_expanded.in_danger = function() return true end
		w:advance(200000, 1000)
		w = S.load(w, "a", "kill")
		T.eq(S.lives(w), want)
	end
end)

T.test("crash while a save is written: the one before is still the newest", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	w.G.SendScriptCallback("save_state", { ironman = S.im(w) })
	w = S.load(w, "a", "crash")
	T.eq(S.lives(w), 3)
end)

T.test("easier rules wait for the next run, stricter ones count at once", function()
	local w = S.game{ mcm = { sleep = 50, setup_hours = 1 } }
	w:set("ironman_expanded/sleep", 80)
	T.eq(S.rec(w).set.sleep, 80)
	w:advance(900000, 1000)
	w:set("ironman_expanded/sleep", 100) T.eq(S.rec(w).set.sleep, 80)
	w:set("ironman_expanded/sleep", 10) T.eq(S.rec(w).set.sleep, 10)
	w:set("ironman_expanded/max_lives", 3) T.eq(S.rec(w).set.max_lives, 3)
	w:set("ironman_expanded/max_lives", 0) T.eq(S.rec(w).set.max_lives, 3)
	w:set("ironman_expanded/pardon_days", 0) T.eq(S.rec(w).set.pardon_days, 0)
	w:set("ironman_expanded/pardon_days", 5) T.eq(S.rec(w).set.pardon_days, 0)
	w:set("ironman_expanded/exit_save", false) T.eq(S.rec(w).set.exit_save, false)
	w:set("ironman_expanded/exit_save", true) T.eq(S.rec(w).set.exit_save, false)
end)

T.test("cap: an earned life above it is used up", function()
	local w = S.game{ mcm = { max_lives = 3 } }
	w:advance(5 * 3600 * 1000, 10000)
	T.eq(S.lives(w), 3) T.eq(S.im(w).granted_lives, 1)
end)

T.test("sleep share, in the first session and after a load", function()
	local w = S.game{ mcm = { sleep = 50 } }
	w:advance(2000) w.G.SendScriptCallback("actor_on_sleep", 8)
	T.near(S.im(w).sleep_hrs, 4, 0.01)
	S.save(w, "a") w = S.load(w, "a") w:advance(2000)
	w.G.SendScriptCallback("actor_on_sleep", 8)
	T.near(S.im(w).sleep_hrs, 8, 0.01)
end)

T.test("reload lives left out of Invictus", function()
	local w = S.game{ mcm = { reload_invictus = false }, ironman = { death_limit = 5 } }
	S.save(w, "a")
	for _ = 1, 3 do w:advance(200000, 1000) w = S.load(w, "a") end
	T.eq(S.lives(w), 2)
	T.ok(not w.G.has_alife_info("ironman_flag_died"))
	w = S.game{ ironman = { death_limit = 5 } }
	S.save(w, "a")
	for _ = 1, 3 do w:advance(200000, 1000) w = S.load(w, "a") end
	T.ok(w.G.has_alife_info("ironman_flag_died"))
end)

T.test("record file gone: the copy in the save goes on", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	w = S.load(w, "a")
	S.save(w, "b")
	w.G.SendScriptCallback("actor_on_net_destroy", w.binder)
	for path in pairs(w.files) do if path:find("ironman_expanded", 1, true) then w.files[path] = nil end end
	w = S.load(w, "b")
	T.eq(S.lives(w), 2) T.eq(S.rec(w).taken, 1)
end)

T.test("half written record: the other file is read", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000) w = S.load(w, "a")
	w.G.SendScriptCallback("actor_on_net_destroy", w.binder)
	local r = w.G.ironman_expanded_record.read(S.im(w).uuid)
	for path in pairs(w.files) do if path:find(r.count % 2 == 0 and "_a.dat" or "_b.dat", 1, true) then w.files[path] = "{" end end
	T.eq(w.G.ironman_expanded_record.read(S.im(w).uuid).taken, 1)
end)

T.test("the page, the key and the counter can be drawn", function()
	local w = S.game{ mcm = { hud = true, hud_survived = true, hud_real = true } }
	S.save(w, "a") w:advance(200000, 1000) w = S.load(w, "a") w:advance(3000)
	T.ok(#w.G.ui_pda_encyclopedia_tab.UpdateDescr("encyclopedia__notes__ironman", "") > 200)
	local news = #w.news
	w:key(w.G.DIK_keys.DIK_INSERT)
	T.eq(#w.news, news + 1)
	local drawn = S.drawn
	w:set("ironman_expanded/hud", false) w:advance(3000)
	T.eq(S.drawn, drawn - 1)
	w:set("ironman_expanded/hud", true) w:advance(3000)
	T.eq(S.drawn, drawn)
	w.G.main_hud_shown, w.G.get_actor_true_community = function() return true end, function() return "stalker" end
	local function texts()
		local found = {}
		for _, m in ipairs(w.made) do if (m.text or ""):find("_hud_lives", 1, true) then found[#found + 1] = m.text end end
		return found
	end
	w:set("ironman_expanded/hud_shadow", true) w:advance(3000)
	local both = texts()
	T.eq(#both, 2)                                            -- the text and its shadow
	T.eq(both[1], both[2])
	T.ok(both[1]:find("_hud_next", 1, true) and both[1]:find("_hud_survived", 1, true) and both[1]:find("_hud_real", 1, true), both[1])
	for size = 1, 5 do w:set("ironman_expanded/hud_text_size", size) w:advance(3000) end
	for _, key in ipairs{ "hud_shadow", "hud_patch", "hud_lives", "hud_next", "hud_survived", "hud_real" } do w:set("ironman_expanded/" .. key, false) w:advance(3000) end
	T.eq(S.drawn, drawn)
end)

T.test("stats share a row only when they are higher than the patch", function()
	local w = S.game{}
	local rows = w.G.ironman_expanded_ui.counter_rows
	local function n(...) return table.concat(rows(...), "/") end
	T.eq(n({ "L", "N" }, {}, 16.4, 42), "L/N")
	T.eq(n({ "L", "N" }, { "S" }, 16.4, 42), "L  |  N/S")
	T.eq(n({ "L", "N" }, { "S", "P" }, 16.4, 42), "L  |  N/S  |  P")
	T.eq(n({ "L", "N" }, { "S", "P" }, 16.4, 96), "L/N/S/P")
	T.eq(n({ "L", "N" }, {}, 30, 42), "L  |  N")
	T.eq(n({ "N" }, { "P" }, 30, 24), "N/P")
	T.eq(n({ "L", "N" }, {}, 30, nil), "L/N")
	T.eq(n({ "L" }, { "S", "P" }, 16.4, nil), "L/S  |  P")
	T.eq(#rows({}, {}, 16.4, 42), 0)
end)

local function commands(w, text)
	local n = 0
	for _, l in ipairs(w.log) do if l:find("console: " .. text, 1, true) then n = n + 1 end end
	return n
end
local function console(w)
	return function(c) return w.G.exec_console_cmd(c) end
end

T.test("a costly load by key or console asks once, then goes", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	local go = console(w)
	S.said = nil
	go("load a") T.eq(commands(w, "load a"), 0)
	T.eq(S.said, w.G.ironman_expanded.text("ironman_expanded_again"))
	T.ok(w.news[#w.news].text:find("warn_life", 1, true) or w.news[#w.news].text:find("costs 1 life", 1, true), w.news[#w.news].text)
	go("load a") T.eq(commands(w, "load a"), 1)
	go("start server(a/single/alife/load) client(localhost)") T.eq(commands(w, "start"), 0)
	go("load_last_save") T.eq(commands(w, "load_last_save"), 1)
	go("load other") T.eq(commands(w, "load other"), 1)
	go("hud_draw 1") T.eq(commands(w, "hud_draw 1"), 1)
end)

T.test("quit: exit save, danger asks, nothing to lose goes", function()
	local w = S.game()
	local go = console(w)
	S.save(w, "a") go("quit") T.eq(commands(w, "quit"), 1)
	w:advance(200000, 1000)
	go("quit") T.eq(commands(w, "save " .. w.G.user_name() .. " - ironman exit 12345"), 1)
	T.eq(commands(w, "quit"), 1)                          -- the fake console saved nothing: warned instead
	go("quit") T.eq(commands(w, "quit"), 2)
	w.G.ironman_expanded.in_danger = function() return true end
	go("disconnect") T.eq(commands(w, "disconnect"), 0)
	go("disconnect") T.eq(commands(w, "disconnect"), 1)
end)

-- The engine ignores "main_menu off" and "on" until two frames after a save (its screenshot): a disconnect in that time leaves a dead menu.
T.test("to the main menu: exit save, then one disconnect after the save's screenshot", function()
	for _, in_menu in ipairs({ true, false }) do
		local w, sent
		w = S.game{ globals = { exec_console_cmd = function(c)
			sent[#sent + 1] = { command = c, frame = w.G.device().frame }
			if c:find("^save ") then S.save(w, "exit") end
		end } }
		sent = {}
		w:advance(200000, 1000)
		w.G.CUIScriptWnd.Update = function() end
		w.G.exec_console_cmd("disconnect")
		T.eq(#sent, 1) T.ok(sent[1].command:find("^save "))
		for _ = 1, 10 do
			if in_menu then                                   -- paused: only the menu is updated
				w.now = w.now + 10
				w.G.ui_main_menu.main_menu.Update({})
			else
				w:frame(10)
			end
		end
		T.eq(#sent, 2) T.eq(sent[2].command, "disconnect")
		T.ok(sent[2].frame - sent[1].frame >= 3, "frames " .. sent[2].frame - sent[1].frame)
	end
	local w = S.game()                                        -- nothing to save: at once
	S.save(w, "a")
	w.G.exec_console_cmd("disconnect") T.eq(commands(w, "disconnect"), 1)
end)

T.test("the guard refuses difficulty changes only while Invictus is possible", function()
	local w = S.game()
	w.G.ironman_expanded.invictus = function() return {}, true end
	w.G.game_difficulties.set_game_factor("weight", 99)
	T.ok(not w.G.has_alife_info("diff_gameplay_flag_change"))
	w:set("ironman_expanded/guard", false)
	T.errors(function() w.G.game_difficulties.set_game_factor("weight", 99) end)   -- reaches the game's own function (no diff_game table here)
end)

T.test("an early save does not open the setup time again", function()
	local w = S.game{ mcm = { setup_hours = 1 } }
	S.save(w, "a") w:advance(900000, 1000) S.save(w, "b")
	w.G.game.get_game_time = function() return w:ctime(601) end          -- the fake clock does not go back by itself
	w = S.load(w, "a")
	w.G.game.get_game_time = function() return w:ctime(601) end
	w:set("ironman_expanded/reload_cost", false)
	T.eq(S.rec(w).set.reload_cost, true)
end)

T.test("a refusal by key: short line in the middle, the way out as a PDA message", function()
	local w = S.game{ ironman = { death_limit = 1, life_feature = false } }
	S.save(w, "a") w:advance(200000, 1000) S.save(w, "b") w:advance(200000, 1000)
	local go = console(w)
	go("load a") go("load a") T.eq(commands(w, "load a"), 0)
	T.eq(S.said, w.G.ironman_expanded.text("ironman_expanded_refused"))
	T.eq(w.news[#w.news].text, w.G.ironman_expanded.text("ironman_expanded_refuse_last"))
	w.files["$game_saves$/b.scoc"] = nil                  -- deleted because it was broken
	go("load a") T.eq(commands(w, "load a"), 1)
end)

T.test("a refused quick load does not leave the game paused", function()
	local w = S.game()
	S.save(w, "a") w:advance(200000, 1000)
	local paused = true
	w.G.device = function() return { pause = function(_, on) paused = on end } end
	w.G.exec_console_cmd("load a")
	T.eq(paused, false)
end)

T.test("debug mode in the main menu: the load is refused before any setting was read", function()
	local w = S.game()
	S.save(w, "a")
	local data = S.decode(w.files["$game_saves$/a.scoc"])
	data.ironman.ie.invictus = true
	w.files["$game_saves$/a.scoc"] = S.encode(data)
	w.G.DEV_DEBUG = true
	for k in pairs(w.G.ironman_expanded.cfg) do w.G.ironman_expanded.cfg[k] = nil end
	T.eq(S.preview(w, "a").refuse, "debug")
end)

T.test("a save right after Invictus was lost makes the loss final", function()
	local w = S.game()
	w.G.game_difficulties.get_game_factor = function() return 3 end
	w.G.game_difficulties.get_eco_factor = function() return 3 end
	w.G.IsHardcoreMode = function() return true end
	w:advance(40000, 1000)
	w.G.give_info("diff_gameplay_flag_change")
	S.save(w, "a") w:advance(40000, 1000)
	T.eq(S.rec(w).broken, nil)
	T.ok(w.G.has_alife_info("diff_gameplay_flag_change"))
end)

T.test("a debt paid is owed again in a save from before the payment", function()
	local w = S.game{ ironman = { death_limit = 1 } }
	S.save(w, "a") w:advance(1200000, 1000) w = S.load(w, "a")
	S.im(w).granted_lives = -1 S.save(w, "b")              -- one life is due at once
	w:advance(3000, 1000)
	T.eq(S.im(w).granted_lives, 0) T.eq(S.lives(w), 1)
	w = S.load(w, "b") w:advance(3000, 1000)
	T.eq(S.im(w).granted_lives, 0) T.eq(S.lives(w), 1)
end)

T.test("a save right after a paid rescue counts it once", function()
	local w = S.game()
	w:advance(3000, 1000)
	S.im(w).death_count = 1                                -- Revival System takes a life
	S.save(w, "a") w:advance(3000, 1000)
	w = S.load(w, "a")
	T.eq(S.lives(w), 2)
end)

return T.run()
