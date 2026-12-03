# Version Log

Every release of PokeTasks is recorded here, newest first.

## v1.2

New feature

* Pokémon you aren't using now lose friendship too. Each one in the PC Box loses 1 heart level every 24 hours, counted from the moment you switched away from it. Your active Pokémon still loses 1 level for every 12 hours without a completion.
* Switching back to a Pokémon stops its box clock and starts it with a fresh 12-hour streak, so it is never charged for time in the box beyond what it already lost.
* When you update, Pokémon already in your box keep their current friendship; their 24-hour clock starts from your first launch of this version.

## v1.1.2

Bug fix

* Fixed editing subtasks. Right-clicking (or two-finger clicking) a subtask used to show the parent task's menu, and "Edit" renamed the parent task instead. A subtask now has its own right-click menu with **Edit**, and it edits the subtask itself. The old double-click rename on subtasks was removed because it got in the way of dragging.
* Subtasks can now be reordered by dragging one onto another within the same task.
* A subtask can be dragged out and dropped between main tasks to turn it into a main task. It keeps its title and checked state, and does not count as a new completion for your Pokémon.

## v1.1.1

Bug fix

* Fixed the blank "New subtask" field getting stuck open. If you chose Add Subtask and left the field empty, the task's arrow couldn't collapse it and there was no way to remove it without typing something.
* The arrow now hides the field when you collapse the task. An empty field also cancels itself when you click elsewhere, press Esc, or click the new X button on its right. The field is now focused as soon as it appears.

## v1.1

Bug fix

* Fixed the trash can (top right of the popover) so it now clears completed subtasks as well as completed tasks. Before, it removed completed tasks but left any completed subtasks behind under tasks that were still open. Unchecked subtasks are kept.
* The automatic cleanup follows the same rule. Subtasks use the same shared 6-hour timer as tasks: once it runs, completed tasks and completed subtasks are cleared together.

## v1.0

Initial release

* A to-do list that lives in your Mac's menu bar, where every completed task levels up a Pokémon.
* Generation 1 Pokémon: the three starters with their evolutions, the legendary birds, Mewtwo, and Mew, each with a shiny form.
* Friendship meter, legendary unlocks at level 50, and shiny resets at level 100.
