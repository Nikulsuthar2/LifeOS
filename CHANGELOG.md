# Changelog

## v2.1.0 — Unified Design, Interactive Grid & Open-Source Release

### Highlights
- **Unified shadcn / iOS Design System:** Consistent dark/light surfaces, `1px` hairline borders, `MainTabAppBar` across all 4 main tabs, iOS-style back navigation, and modal bottom sheets replacing legacy alert dialogs.
- **Today 15-Minute Schedule Grid:** Added a `List | Grid` toggle on Today with equal 15-minute intervals, routine color bands with aligned gutter labels, long-press drag-to-reschedule, and bottom-handle drag-to-resize duration.
- **Task End Times & Routine Majority Grouping:** Scheduled tasks display start-to-end time ranges (`scheduledTime + estimateMinutes`), and routine blocks are grouped into Night/Morning/Afternoon/Evening by majority duration.
- **Tasks, Habits, Routine, Focus & Eisenhower Redesign:**
  - Tasks screen with tappable date header calendar toggle, swipeable `All | Pending | Completed` tabs, and unified `TaskDetailScreen` / `CreateTaskScreen`.
  - Quick Capture sheet now includes a `"Capture in details"` shortcut for full task creation.
  - Habits calendar pending count accurately scoped from `startDate` to `today`; redesigned `HabitDetailScreen` with scalable bottom-sheet category picker.
  - 24-Hour Routine with `Active Now` above a native `TabBar` (`All`, `Today`, `Mon–Sun`) and flat full-width blocks.
  - Edge-to-edge 2×2 rectangular Eisenhower Matrix.
- **Projects & Roadmaps Upgrades:**
  - Priority-sorted project features (`Urgent → High → Medium → Low`), color-coded priority pills, inline state switcher, and **Bulk Paste Feature Import** (`Title;Priority(U|H|M|L);State(U|P|D)`).
  - Roadmap stage & topic reordering (`Move Up` / `Move Down`) and 1-tap topic completion.
- **Knowledge Hub Local Images:** Attach local gallery images to books, games, and bucket list items.
- **XP Sync & Selective AI Export:** Completing tasks now awards `+15 XP` and syncs Life XP & Analytics; added **Export for AI (Selective)** in Settings to copy chosen modules and date ranges (`Today`, `7 Days`, `All Time`) to clipboard.
