# Ironman Expanded

Goal: an Ironman run shows its lives, the time to the next life and Invictus, and can't be cheated by reloading. Rules and state
table: `docs/rules.md`; checked game code: `docs/game-facts.md`.

## Decisions (Expand, 2026-12-30)

- Loading an older state costs a life (**MCM** `reload_cost`, on); free: map change, after a death, < 60 s without danger (**fixed**), crash with an
  error in the log (also in danger, no pardon used), stop without an error while safe; in danger one pardon per `pardon_days` (**MCM**, 3).
  Alt+F4 = quitting without saving.
- Last life: the next earned life is cancelled; a run without earned lives loads only its newest save. A reload never ends a run.
  A broken newest save: the refusal says to delete it, then the one before loads (no timer, counter or failed-load detection).
- `reload_invictus` (**MCM**, on): a life paid for a reload counts for Invictus like a death.
- Danger (**fixed**): NPCs fighting the player, health < 30 %, bleeding.
- Exit save anywhere (**MCM** `exit_save`, on), not in danger.
- Sleep share 0 % (**MCM**), skipped hours off (**MCM**), cap 0 = none (**MCM**).
- Rules lock after `setup_hours` (**MCM**, 1-24, 6), counted from when the mod joined; stricter at any time, easier in the next new run
  (= New Game with Ironman). Changes count only while the run is loaded.
- Guard (**MCM**, on): refuses difficulty changes and debug loads while Invictus is possible. One free reload per run undoes an unsaved loss.
- Counter (**MCM**, off): patch of the true faction (`ui_mm_faction_*` of the game, on, height 42), stats with words, text size 1-5 = five game fonts (the engine
  can't scale text), 1 px shadow (on), top left. Stats that are higher than the patch share a row (**fixed**); without a patch from three stats on.
- Default key Insert: GAMMA binds F10 to reload. Old saved keys and positions are not migrated (changelog says so).
- An ended run stays ended. Summary on the last death, victory page on Invictus. Accepted hole: deleting the record.
- Left out for later: history of past runs, turning Ironman on mid-run. Skipped: certificate, prestige, paid reloads, hidden backups, exit countdown.

## Files

- `ironman_expanded.script`: defaults, settings, `judge`, lives, Invictus list, session. `_record`: files, crash log. `_guard`: console, load
  menu, difficulty. `_ui`: PDA page, counter, summary. `_mcm`: menu.
- Strings: edit `tools/make_texts.py`, run it; never the XML. Tests: `tests/unit` (`stubs/` = save state for the fake game), suite `iex`.

## Related installed mods

- Sleeping Ironman: replaces `gamemode_ironman` and the PDA guide script; must be off (the mod says so in the game).
- Revival System (ours): takes over vanilla's death handler and decides whether a rescue costs a life; seen by the change of `death_count`.
- Hardcore Saves (ours): wraps `exec_console_cmd` after us, so our exit save goes past its block (wanted).
- G.A.M.M.A. Achievements Balance: `game_achievements.script`, Invictus rules as in vanilla.

## Open items

- What was played: `docs/history.md`. Not yet: New Game with Ironman ticked, Hardcore Saves' own quickload, travel, Invictus without
  debug mode, a real crash with an error, Russian on screen.
