import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/goal_project.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/models/task.dart';
import '../../goals/providers/goal_provider.dart';
import '../../learning/providers/roadmap_provider.dart';
import '../../tasks/providers/task_provider.dart';

class PlanGoalNode {
  final Goal goal;
  final List<Project> projects;
  final List<Roadmap> roadmaps;
  final List<TaskItem> tasks;

  const PlanGoalNode({
    required this.goal,
    required this.projects,
    required this.roadmaps,
    required this.tasks,
  });

  int get completedCount {
    final milestonesDone = goal.milestones.where((m) => m.isCompleted).length;
    final tasksDone = tasks.where((t) => t.isCompleted).length;
    final featuresDone = projects.fold<int>(
      0,
      (sum, p) => sum + p.features.where((f) => f.status == 'done').length,
    );
    final topicsDone = roadmaps.fold<int>(
      0,
      (sum, r) => sum + r.completedTopicsCount,
    );
    return milestonesDone + tasksDone + featuresDone + topicsDone;
  }

  int get totalCount {
    final milestonesTotal = goal.milestones.length;
    final tasksTotal = tasks.length;
    final featuresTotal = projects.fold<int>(0, (sum, p) => sum + p.features.length);
    final topicsTotal = roadmaps.fold<int>(0, (sum, r) => sum + r.totalTopicsCount);
    return milestonesTotal + tasksTotal + featuresTotal + topicsTotal;
  }

  double get progress {
    if (totalCount == 0) return goal.status == 'completed' ? 1.0 : 0.0;
    return (completedCount / totalCount).clamp(0.0, 1.0);
  }

  Set<String> get allSkillTags {
    final tags = <String>{...goal.skillTags};
    for (final r in roadmaps) {
      tags.addAll(r.skillTags);
    }
    return tags;
  }
}

class PlanHierarchyData {
  final List<PlanGoalNode> goalNodes;
  final List<Project> unlinkedProjects;
  final List<Roadmap> unlinkedRoadmaps;
  final List<Project> allProjects;
  final List<Roadmap> allRoadmaps;
  final List<String> skillTags;

  const PlanHierarchyData({
    required this.goalNodes,
    required this.unlinkedProjects,
    required this.unlinkedRoadmaps,
    required this.allProjects,
    required this.allRoadmaps,
    required this.skillTags,
  });
}

class PlanSkillFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setTag(String? tag) => state = tag;
}

final selectedPlanSkillTagProvider =
    NotifierProvider<PlanSkillFilterNotifier, String?>(PlanSkillFilterNotifier.new);

final planHierarchyProvider = FutureProvider<PlanHierarchyData>((ref) async {
  // Watch reactive dependencies so Plan auto-updates on any task/goal/project/roadmap mutation
  final goals = await ref.watch(goalsListProvider.future);
  final projects = await ref.watch(projectsListProvider.future);
  final roadmaps = await ref.watch(roadmapsListProvider.future);
  ref.watch(tasksListProvider);
  ref.watch(todayTaskMetricsProvider);

  final db = await AppDatabase.instance.database;
  final taskRows = await db.query('tasks', orderBy: 'created_at DESC');
  final allTasks = taskRows.map((r) => TaskItem.fromMap(r)).toList();

  // Collect skill tags from goals, roadmaps, and legacy polymath_skills domains
  final tagSet = <String>{};
  for (final g in goals) {
    tagSet.addAll(g.skillTags);
  }
  for (final r in roadmaps) {
    tagSet.addAll(r.skillTags);
  }
  try {
    final skillRows = await db.query('polymath_skills', columns: ['domain', 'title']);
    for (final row in skillRows) {
      final domain = (row['domain'] as String?)?.trim();
      if (domain != null && domain.isNotEmpty) tagSet.add(domain);
    }
  } catch (_) {}

  final goalIds = goals.map((g) => g.id).toSet();
  final goalNodes = <PlanGoalNode>[];

  for (final goal in goals) {
    final linkedProjects = projects.where((p) => p.goalId == goal.id).toList();
    final linkedProjectIds = linkedProjects.map((p) => p.id).toSet();
    final linkedRoadmaps = roadmaps.where((r) => r.goalId == goal.id).toList();
    final linkedTasks = allTasks.where((t) {
      if (t.goalId == goal.id) return true;
      if (t.projectId != null && linkedProjectIds.contains(t.projectId)) return true;
      return false;
    }).toList();

    goalNodes.add(
      PlanGoalNode(
        goal: goal,
        projects: linkedProjects,
        roadmaps: linkedRoadmaps,
        tasks: linkedTasks,
      ),
    );
  }

  final unlinkedProjects = projects
      .where((p) => p.goalId == null || !goalIds.contains(p.goalId))
      .toList();
  final unlinkedRoadmaps = roadmaps
      .where((r) => r.goalId == null || !goalIds.contains(r.goalId))
      .toList();

  final sortedTags = tagSet.toList()..sort();

  return PlanHierarchyData(
    goalNodes: goalNodes,
    unlinkedProjects: unlinkedProjects,
    unlinkedRoadmaps: unlinkedRoadmaps,
    allProjects: projects,
    allRoadmaps: roadmaps,
    skillTags: sortedTags,
  );
});
