# Rules

Words: **run** = one New Game with Ironman ticked (the game's `ironman.uuid`); **record** = the mod's own file per run in
`appdata\ironman_expanded\`, outside the saves; **stamp** = what a save carries (`ironman.ie`).

| # | Always true | Kept by |
|---|---|---|
| 1 | A load costs a life only when it throws away play time and none of the free cases fits | `ironman_expanded.judge` (the menu warning and the load itself both ask it) |
| 2 | A map change, a save loaded again at once, and the first load after a death cost nothing | `judge` |
| 3 | A crash with an error in the log is free for the newest save, also in danger | `judge`, `ironman_expanded_record.classify` |
| 4 | A session that just stopped (freeze, kill, power cut) is free when safe; in danger it costs a life, one pardon per N game days | `judge` |
| 5 | A reload never ends a run: on the last life it cancels the next earned life; without earned lives any but the newest save is refused | `judge`, `charge` |
| 6 | Lives taken are never given back by loading an old or copied save | `missing_lives` |
| 7 | A run that ended can't be loaded again | `judge` |
| 8 | A setting can get stricter at any time in the game, easier only in the setup period or a new run | `merge_settings` |
| 9 | A cancelled or capped earned life uses up its time and changes nothing else | `grant_due` |
| 10 | The guard refuses difficulty changes and debug loads only while the run can still earn Invictus | `ironman_expanded_guard` |
| 11 | Without an Ironman run the mod does nothing | `live` nil |

## State table

| State | Interruption | What happens |
|---|---|---|
| Session open (`open`) | crash, kill | stays open in the file; closed and classified at the next start (`classify`) |
| | quit, Alt+F4, load, map change | `on_destroy` closes it |
| Save being written | crash halfway | the previous point (`prev`) still counts as the newest |
| Life charged at load | crash before the next save | `taken` is in the record, `missing_lives` takes it again; no second charge |
| Record file half written | | two files in turns, the other one is read |
| Record gone | | rebuilt from the copy in the save (accepted hole) |
| Cancelled life owed (`debt_total`) | load of a save from before it was paid | owed again: the save knows what it paid (`debt_paid`) |
| Invictus broken, not saved | save | the loss is permanent, no free rescue |
