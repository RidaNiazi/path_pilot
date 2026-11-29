
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_theme.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    debugPrint('CURRENT LOGGED-IN UID: $uid');

    if (uid == null) {
      return const Center(child: Text('Please log in first.'));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load your profile.'));
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('Student profile not found.'));
        }

        final profile = snapshot.data!.data() ?? {};

        final name = profile['name'] as String? ?? 'Student';
        final selectedGoal = profile['selectedGoal'] as String? ?? '';

        final rawSkills = profile['currentSkills'];
        final currentSkills = rawSkills is List
            ? rawSkills.whereType<String>().toList()
            : <String>[];

        debugPrint('CURRENT SKILLS FROM FIRESTORE: $currentSkills');

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'Hello, $name!',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Keep moving towards your career goals.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 22),

            _GoalCard(selectedGoal: selectedGoal),

            const SizedBox(height: 22),

            _SectionTitle(title: 'Roadmap Progress'),
            const SizedBox(height: 10),
            _RoadmapProgressCard(uid: uid),

            const SizedBox(height: 22),

            _SectionTitle(title: 'Your Skills Overview'),
            const SizedBox(height: 10),
            _SkillGapCard(
              selectedGoal: selectedGoal,
              currentSkills: currentSkills,
            ),

            const SizedBox(height: 22),

            _SectionTitle(title: 'Your Activity'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _LiveCountCard(
                    title: 'Ready Documents',
                    icon: Icons.description_outlined,
                    color: AppTheme.successGreen,
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('documents')
                        .snapshots(),
                    valueBuilder: (snapshot) {
                      final ready = snapshot.docs
                          .where((doc) => doc.data()['isReady'] == true)
                          .length;
                      return '$ready/${snapshot.docs.length}';
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _LiveCountCard(
                    title: 'Active Applications',
                    icon: Icons.work_outline_rounded,
                    color: AppTheme.primaryIndigo,
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('opportunities')
                        .snapshots(),
                    valueBuilder: (snapshot) {
                      const activeStatuses = [
                        'Saved',
                        'Preparing',
                        'Applied',
                        'Interview',
                      ];

                      return snapshot.docs
                          .where(
                            (doc) =>
                                activeStatuses.contains(doc.data()['status']),
                          )
                          .length
                          .toString();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }
}

// Career goal summary card
class _GoalCard extends StatelessWidget {
  final String selectedGoal;

  const _GoalCard({required this.selectedGoal});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE8EAF6),
              child: Icon(Icons.flag_rounded, color: AppTheme.primaryIndigo),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Career Goal',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    selectedGoal.isEmpty ? 'No goal selected' : selectedGoal,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Read-only roadmap completion progress
class _RoadmapProgressCard extends StatelessWidget {
  final String uid;

  const _RoadmapProgressCard({required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('roadmap')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('Unable to load roadmap progress.'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: LinearProgressIndicator(),
            ),
          );
        }

        final tasks = snapshot.data!.docs;
        final completed = tasks
            .where((task) => task.data()['isCompleted'] == true)
            .length;

        final progress = tasks.isEmpty ? 0.0 : completed / tasks.length;

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Overall Completion',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryIndigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: AppTheme.borderLight,
                  color: AppTheme.primaryIndigo,
                ),
                const SizedBox(height: 10),
                Text(
                  tasks.isEmpty
                      ? 'No roadmap tasks available for this goal yet.'
                      : '$completed out of ${tasks.length} tasks completed',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
                if (tasks.isNotEmpty) ...[
                  const Divider(height: 24),
                  ...tasks.map((task) {
                    final taskData = task.data();
                    final isCompleted = taskData['isCompleted'] == true;
                    final taskTitle =
                        taskData['title'] as String? ?? 'Untitled task';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isCompleted
                            ? AppTheme.successGreen
                            : AppTheme.textMuted,
                      ),
                      title: Text(
                        taskTitle,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textDark,
                          decoration: isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      subtitle: taskData['skill'] is String
                          ? Text(
                              taskData['skill'] as String,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            )
                          : null,
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// Required skills versus current skills
class _SkillGapCard extends StatelessWidget {
  final String selectedGoal;
  final List<String> currentSkills;

  const _SkillGapCard({
    required this.selectedGoal,
    required this.currentSkills,
  });

  @override
  Widget build(BuildContext context) {
    if (selectedGoal.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text('Please select a career goal first.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('goal_templates')
          .where('title', isEqualTo: selectedGoal)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('Unable to load required skills.'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: LinearProgressIndicator(),
            ),
          );
        }

        if (snapshot.data!.docs.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('No skill template found for this career goal.'),
            ),
          );
        }

        final template = snapshot.data!.docs.first.data();
        final rawRequired = template['requiredSkills'];

        final requiredSkills = rawRequired is List
            ? rawRequired.whereType<String>().toList()
            : <String>[];

        debugPrint('REQUIRED SKILLS FROM FIRESTORE: $requiredSkills');
        debugPrint('CURRENT SKILLS: $currentSkills');

        final currentSet = currentSkills
            .map((skill) => skill.trim().toLowerCase())
            .toSet();

        final matchedSkills = requiredSkills
            .where((skill) => currentSet.contains(skill.trim().toLowerCase()))
            .toList();

        final missingSkills = requiredSkills
            .where((skill) => !currentSet.contains(skill.trim().toLowerCase()))
            .toList();

        final progress = requiredSkills.isEmpty
            ? 0.0
            : matchedSkills.length / requiredSkills.length;

        debugPrint('MATCHED SKILLS: $matchedSkills');
        debugPrint('MISSING SKILLS: $missingSkills');
        debugPrint('SKILL MATCH: ${(progress * 100).round()}%');

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Skill Match',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryIndigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: AppTheme.borderLight,
                  color: AppTheme.successGreen,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Matched Skills',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.successGreen,
                  ),
                ),
                const SizedBox(height: 8),
                _SkillChips(
                  skills: matchedSkills,
                  background: const Color(0xFFE7F8EF),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Skills to Learn',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.warningAmber,
                  ),
                ),
                const SizedBox(height: 8),
                _SkillChips(
                  skills: missingSkills,
                  background: const Color(0xFFFFF4DB),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Reusable skill chips
class _SkillChips extends StatelessWidget {
  final List<String> skills;
  final Color background;

  const _SkillChips({required this.skills, required this.background});

  @override
  Widget build(BuildContext context) {
    if (skills.isEmpty) {
      return const Text('None', style: TextStyle(color: AppTheme.textMuted));
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: skills.map((skill) {
        return Chip(
          label: Text(skill),
          backgroundColor: background,
          side: BorderSide.none,
          labelStyle: const TextStyle(fontSize: 12),
        );
      }).toList(),
    );
  }
}

// Reusable live Firestore count card
class _LiveCountCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final String Function(QuerySnapshot<Map<String, dynamic>> snapshot)
      valueBuilder;

  const _LiveCountCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
    required this.valueBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        String value = '--';

        if (snapshot.hasData) {
          value = valueBuilder(snapshot.data!);
        }

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 12),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Reusable section heading
class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDark,
      ),
    );
  }
}
