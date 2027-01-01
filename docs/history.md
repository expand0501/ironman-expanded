# History

## 1.0.0-test1 (2026-12-30)

- Review (gamma-reviewer): 4 mod faults and 1 test fault, plus 2 suspicions; all six mod faults made to happen offline, fixed, tests kept.
- Game run 20261230-135919 (profile `Claude Test`, save `claude_test`, live link, Quark, isolated saves): `rewind` 7 checks, `look` 3 checks, all
  passed. A console save is finished when the command returns; record and stamp read back; ten lost minutes cost one life after a real load;
  the runner's `quit` made the exit save (game log). Counter, victory page and death summary looked at in screenshots.
- Not played: load menu question, quickload warning, PDA page on screen, Alt+F4, crash or kill, real last death, travel, Revival System rescue.

## 2026-12-30: played by hand through the live link (`zonelink`, profile `Claude Test`, isolated saves, Quark)

Time thrown away was simulated by raising `cur_lost` where noted (*).
- Load menu: free under a minute, "costs 1 life (5 -> 4)" after 83 s, life taken after Yes. Load command: first press asks, second loads (4 -> 3).
- Close message like Alt+F4*: no exit save, next start costs a life (3 -> 2). Forced kill while safe*: free. In danger*: pardoned, once.
- Quit in danger*: asks. Quit while safe: exit save, loading it is free. PDA page and MCM page look right in English.
- **Found and fixed:** the load after a kill or crash crashed the game (`user_name()` of 174- Save Name Change), then ended it silently
  (`lfs.dir`); warnings vanished after 3 s.
- Revival System rescue at 2 lives: the record counted one life taken; the next load on the last life was charged as a debt (read from the record file).
- `Claude Test V2`: saves of `Claude Test` don't load there (engine: "Saved game doesn't correspond to the spawn"; with
  `-ignore_save_incompatibility` the game ended without an error; a V2 save loads, so the mismatch is the likely cause). `live.ps1 -NewGame` makes one.
- `Claude Test V2`, new game: a real death at 2 lives costs one, the load after it is free. Real last death: run ended, summary seen above Revival
  System's reason. Load of a finished run: refused with a message; forced past the check, the game goes back to the main menu.
- **Found and fixed:** Revival System's black death screen covered the summary: it is now drawn 2 s later and higher.
- After both real deaths the save files made in that same game session kept their old death count (seen twice, cause not looked for); our record counted right.
- Not played: a real crash with an error, travel, Hardcore Saves' own quickload, New Game with Ironman ticked, Invictus without debug mode, Russian on screen.

## 1.0.0-test3 (2026-12-30)

- Expand: no timer, counter or failed-load detection for a broken newest save on the last life; the refusal says to delete it, then the one before loads.
- A refusal by key shows a short line in the middle and the full text as a PDA message. The exit save is named after the run's whole number.
- 29 offline tests passed; gamma-reviewer: no findings.
- Played through the live link (`Claude Test V2`, run set to 1 life without earned lives by script, 5 lost minutes added by script): refusal by command and in
  the load menu, both texts fit in English; after deleting the newest save the older one loads, no life taken, listed on the PDA page; `quit` wrote the exit
  save, its long name fits in the load list. Loading it was only judged free, not done. Not played: Russian on screen.

## 1.1.0-test1 (2026-12-31)

- Review (gamma-reviewer): no fault in the mod; one hole in the unit test (the fake HUD was hidden, nothing was drawn), closed.
- Game run 20261231-042149 (profile `Claude Test`, save `claude_test`, live link, Quark, isolated saves): `counter` 9 checks passed. Looked at in screenshots: default,
  text sizes 1, 3, 4, 5, patch 96 with four rows, no patch and no shadow, patch alone. Expand's build shows another typeface than Tactical Fonts.
- Not played: the pale yellow color, the MCM page, a real Insert key press, other factions' patches, Russian on screen, base GAMMA, a screen other than 1920x1080.

## 1.1.1 (2027-01-01)

- Report (Qwokka): "Quit game" to the main menu leaves the menu and the console, without mouse. Cause: `save` and `disconnect` in one frame (`docs/game-facts.md`).
- Review (gamma-reviewer): no findings. 31 offline tests passed; the new one fails without the fix.
- Played through the live link (`Claude Test`, save `claude_test`, Quark, isolated saves, Hardcore Saves on, real mouse and keys): Quit game > Yes wrote the exit
  save with its picture, the main menu reacted to mouse and keys, the exit save loaded from the load menu without costing a life.
- Same launch with the old order of commands: the bug appeared (old pause menu, console open, no cursor, arrows still moved the selection). Enter on Save Game
  there crashed in UI Patches (`uip_save_name.script:27`, no actor): only reachable in that stuck menu.
- Not played: base GAMMA, the plain modded exes, quitting by command with the menu closed.
