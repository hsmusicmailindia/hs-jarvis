import 'package:flutter/material.dart';

import '../models/coach_goal.dart';
import '../models/coach_exercise.dart';
import '../services/ai_coach_service.dart';

class AICoachScreen extends StatefulWidget {
  const AICoachScreen({super.key});

  @override
  State<AICoachScreen> createState() => _AICoachScreenState();
}

class _AICoachScreenState extends State<AICoachScreen> {
  CoachGoal? selectedGoal;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Singing Coach"),
      ),
      body: selectedGoal == null
          ? _goalSelection()
          : _exerciseList(AICoachService.getExercises(selectedGoal!)),
    );
  }

  Widget _goalSelection() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: CoachGoal.values.length,
      itemBuilder: (context, index) {
        final goal = CoachGoal.values[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(goal.title),
            subtitle: Text(goal.description),
            trailing: Text("${goal.recommendedMinutes} min"),
            onTap: () {
              setState(() {
                selectedGoal = goal;
              });
            },
          ),
        );
      },
    );
  }

  Widget _exerciseList(List<CoachExercise> exercises) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: exercises.length,
      itemBuilder: (context, index) {
        final ex = exercises[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ex.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(ex.description),
                const SizedBox(height: 12),
                Text("Duration : ${ex.duration} min"),
                Text("Difficulty : ${ex.difficulty}/5"),
                Text(
                  ex.requiresMic
                      ? "🎤 Microphone Required"
                      : "🎵 No Microphone Required",
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}