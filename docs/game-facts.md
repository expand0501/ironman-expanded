# Checked game facts (V = `reference\anomaly-1.5.3\scripts`, B = `reference\repos\xray-monolith-baseline`)

- Lives: `alife_storage_manager.get_state().ironman` = `uuid, death_limit, death_count, granted_lives, life_feature, life_cycle, sleep_hrs`
  (V `ui_mm_faction_select.script:56`). `gamemode_ironman` keeps the same table after a load; in the very first session it has none, so vanilla
  neither grants lives nor counts sleep until the first load.
- A death: vanilla adds 1 to `death_count` in every save file of the run in the save folder and deletes them at the limit, also when the
  death is cancelled (V `gamemode_ironman.script:101`). Revival System takes that handler over and calls it only for deaths that count.
- `ironman_flag_died` is given on the first update when `death_count > 1`; a granted life takes 1 off (V `gamemode_ironman.script:86, 32`).
- Invictus: V `game_achievements.script:711`. `debug_mode_flag_on` is given in `on_game_load` (V `game_statistics.script:248`).
- Difficulty changes in the options go through `game_difficulties.set_game_factor` / `set_eco_factor` only (V `ui_options.script:958`).
- `os.remove`, `os.rename` are switched off in the engine; `io.open`, `lfs.mkdir` and `lfs.attributes` work.
- **Never `lfs.dir`**: it stores the 64-bit search handle in a 32-bit `long` (B and Quark `lua-extensions/lfs.c`, `dir_data`), so the game can end without
  an error or a log line (seen twice, 2026-12-30). Lists come from `getFS():file_list_open_ex`, which rescans the folder first.
- `user_name()` is the character's name in GAMMA (174- Save Name Change) and a Lua error before `db.actor` exists; the log keeps the Windows name.
- At start the engine renames the last log to `xray_<user>.bkp` (B `xrCore/log.cpp:290`). A crash ends it with `UnhandledFilter`,
  `xrDebug::fatal` or `[error]` lines (own logs of 2026-10/11); a kill leaves none.
- Quit and Alt+F4 both run `disconnect` + `quit` (B `xrEngine/Device_wndproc.cpp:53`), so `actor_on_net_destroy` comes; a crash never sends it. Inference for Alt+F4.
- `main_menu:__init` runs `ui_mcm.init_opt_base()` before anything else (MCM `ui_main_menu.script`): `on_mcm_load` is the first code of ours in the main menu.
- `UpdateDescr` of `ui_pda_encyclopedia_tab` is global in its module and draws "Ironman State" (V `:745, 878`).

- After a console `save` the engine ignores `main_menu off` and `on` until the save's screenshot is done, 2 frames later (B `xrGame/MainMenu.cpp:180, 568`).
  `disconnect` reopens the menu with exactly these two (B `xrEngine/x_ray.cpp:1450`): in that time it leaves the console and a menu without mouse and keys.
  `quit` is not affected. Found in the source after a player's report (2027-01-01).

Seen in the game (run 20261230-135919): a console `save` is finished when the command returns; `lfs` and `marshal` work on the record.
- Fonts: scripts can't change a font's height; `CGameFont` exports none (engine `ui_export_script.cpp:53`), so a text size is another font. Their real heights depend on the
  installed font mod: measure with `AdjustHeightToText` + `GetHeight` (seen 2026-12-31: 21 px for `letterica18` in Expand's build, 23 px in Tactical Fonts).
- GAMMA's default `user.ltx` binds `wpn_reload` to F10; Insert is bound by neither that file nor GAMMA's `axr_options.ltx`.
