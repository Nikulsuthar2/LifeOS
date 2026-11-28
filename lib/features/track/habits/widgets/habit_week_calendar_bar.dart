import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../providers/habit_provider.dart';

/// Minimal, Material 3 Expressive Expandable Calendar for Life OS Habits.
/// - Collapsed: Shows the snappy 7-day week bar (Mon - Sun).
/// - Expanded: Expands in-place into the full month calendar.
/// - Inherits page background (transparent, zero separate card boxes).
class HabitWeekCalendarBar extends ConsumerStatefulWidget {
  const HabitWeekCalendarBar({super.key});

  @override
  ConsumerState<HabitWeekCalendarBar> createState() => _HabitWeekCalendarBarState();
}

class _HabitWeekCalendarBarState extends ConsumerState<HabitWeekCalendarBar> {
  static const int _basePage = 5000;
  late final DateTime _anchorMonday;
  late final DateTime _anchorMonth;
  late final PageController _weekPageController;
  late final PageController _monthPageController;

  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _anchorMonday = today.subtract(Duration(days: today.weekday - 1));
    _anchorMonth = DateTime(now.year, now.month, 1);
    _displayedMonth = DateTime(now.year, now.month, 1);

    _weekPageController = PageController(initialPage: _basePage);
    _monthPageController = PageController(initialPage: _basePage);
  }

  @override
  void dispose() {
    _weekPageController.dispose();
    _monthPageController.dispose();
    super.dispose();
  }

  int _pageForWeek(DateTime date) {
    final monday = DateTime(date.year, date.month, date.day).subtract(
      Duration(days: date.weekday - 1),
    );
    final diffDays = monday.difference(_anchorMonday).inDays;
    return _basePage + (diffDays / 7).round();
  }

  DateTime _mondayForWeekPage(int page) {
    final weekOffset = page - _basePage;
    return _anchorMonday.add(Duration(days: weekOffset * 7));
  }

  int _pageForMonth(DateTime date) {
    final monthsDiff = (date.year - _anchorMonth.year) * 12 + (date.month - _anchorMonth.month);
    return _basePage + monthsDiff;
  }

  DateTime _monthForMonthPage(int page) {
    final monthOffset = page - _basePage;
    return DateTime(_anchorMonth.year, _anchorMonth.month + monthOffset, 1);
  }

  void _syncWithDate(DateTime date) {
    final targetWeekPage = _pageForWeek(date);
    if (_weekPageController.hasClients && _weekPageController.page?.round() != targetWeekPage) {
      _weekPageController.animateToPage(
        targetWeekPage,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }

    final targetMonthPage = _pageForMonth(date);
    if (_monthPageController.hasClients && _monthPageController.page?.round() != targetMonthPage) {
      _monthPageController.animateToPage(
        targetMonthPage,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }

    setState(() {
      _displayedMonth = DateTime(date.year, date.month, 1);
    });
  }

  void _toggleExpanded() {
    ref.read(habitCalendarExpandedProvider.notifier).toggle();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final selectedDate = ref.watch(selectedHabitDateProvider);
    final isExpanded = ref.watch(habitCalendarExpandedProvider);

    ref.listen<DateTime>(selectedHabitDateProvider, (prev, next) {
      if (prev != next) {
        _syncWithDate(next);
      }
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isToday = selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Month / Year title with dropdown arrow + Today pill + Chevrons when expanded
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: _toggleExpanded,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('MMMM yyyy').format(_displayedMonth),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ],
                  ),
                ),
              ),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Month navigation chevrons when in expanded mode
                  if (isExpanded) ...[
                    IconButton(
                      icon: const Icon(Icons.chevron_left, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Previous Month',
                      onPressed: () {
                        if (_monthPageController.hasClients) {
                          _monthPageController.previousPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, size: 20),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Next Month',
                      onPressed: () {
                        if (_monthPageController.hasClients) {
                          _monthPageController.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                    ),
                  ],

                  if (!isToday) ...[
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () {
                        ref.read(selectedHabitDateProvider.notifier).jumpToToday();
                        _syncWithDate(today);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.35),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Today',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),

          // 2. Fixed 7-Column Weekday Header Bar (MON, TUE, WED, THU, FRI, SAT, SUN)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: Row(
              children: const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'].map((dayName) {
                return Expanded(
                  child: Center(
                    child: Text(
                      dayName,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // 3. Animated Body: 1 week (collapsed) vs Full Month (expanded)
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 240),
            firstCurve: Curves.easeOutCubic,
            secondCurve: Curves.easeOutCubic,
            sizeCurve: Curves.easeInOutCubic,
            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: _buildCollapsedWeekView(selectedDate, today, isDark),
            secondChild: _buildExpandedMonthView(selectedDate, today, isDark),
          ),

          // 4. Subtle Hairline Drag / Tap Handle
          GestureDetector(
            onTap: _toggleExpanded,
            onVerticalDragUpdate: (details) {
              if (details.primaryDelta != null) {
                if (details.primaryDelta! < -4 && isExpanded) {
                  ref.read(habitCalendarExpandedProvider.notifier).setExpanded(false);
                } else if (details.primaryDelta! > 4 && !isExpanded) {
                  ref.read(habitCalendarExpandedProvider.notifier).setExpanded(true);
                }
              }
            },
            child: Container(
              color: Colors.transparent,
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              alignment: Alignment.center,
              child: Container(
                width: 32,
                height: 3.5,
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.darkBorder : AppColors.lightBorder).withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsedWeekView(DateTime selectedDate, DateTime today, bool isDark) {
    return SizedBox(
      height: 48,
      child: PageView.builder(
        controller: _weekPageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (page) {
          final monday = _mondayForWeekPage(page);
          if (monday.month != _displayedMonth.month || monday.year != _displayedMonth.year) {
            setState(() {
              _displayedMonth = DateTime(monday.year, monday.month, 1);
            });
          }
        },
        itemBuilder: (context, page) {
          final monday = _mondayForWeekPage(page);
          final weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));

          return Row(
            children: weekDays.map((day) {
              final isSelected = day.year == selectedDate.year &&
                  day.month == selectedDate.month &&
                  day.day == selectedDate.day;
              final isToday = day.year == today.year && day.month == today.month && day.day == today.day;

              return Expanded(
                child: _buildDayCell(
                  day: day,
                  isSelected: isSelected,
                  isToday: isToday,
                  isDark: isDark,
                  onTap: () {
                    ref.read(selectedHabitDateProvider.notifier).setDate(day);
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildExpandedMonthView(DateTime selectedDate, DateTime today, bool isDark) {
    return SizedBox(
      height: 240,
      child: PageView.builder(
        controller: _monthPageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (page) {
          final month = _monthForMonthPage(page);
          setState(() {
            _displayedMonth = month;
          });
        },
        itemBuilder: (context, page) {
          final monthDate = _monthForMonthPage(page);
          final daysInMonth = DateTime(monthDate.year, monthDate.month + 1, 0).day;
          final firstDayOfMonth = DateTime(monthDate.year, monthDate.month, 1);
          final startWeekdayOffset = firstDayOfMonth.weekday - 1;

          final totalCells = ((startWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

          return GridView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 0,
              childAspectRatio: 1.15,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              final dayNumber = index - startWeekdayOffset + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }

              final cellDate = DateTime(monthDate.year, monthDate.month, dayNumber);
              final isSelected = cellDate.year == selectedDate.year &&
                  cellDate.month == selectedDate.month &&
                  cellDate.day == selectedDate.day;
              final isToday = cellDate.year == today.year &&
                  cellDate.month == today.month &&
                  cellDate.day == today.day;

              return _buildDayCell(
                day: cellDate,
                isSelected: isSelected,
                isToday: isToday,
                isDark: isDark,
                onTap: () {
                  ref.read(selectedHabitDateProvider.notifier).setDate(cellDate);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDayCell({
    required DateTime day,
    required bool isSelected,
    required bool isToday,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    Color textColor;
    Color? cellBg;
    Border? cellBorder;

    final primary = Theme.of(context).colorScheme.primary;
    final onSelectedColor = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    if (isSelected) {
      cellBg = primary;
      textColor = onSelectedColor;
    } else if (isToday) {
      textColor = primary;
      cellBorder = Border.all(color: primary.withValues(alpha: 0.6), width: 1.2);
    } else {
      textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: BorderRadius.circular(10),
            border: cellBorder,
          ),
          alignment: Alignment.center,
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected || isToday ? FontWeight.w800 : FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
