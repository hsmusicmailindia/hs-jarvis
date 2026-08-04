import 'package:flutter/material.dart';

class VoiceDNAScreen extends StatefulWidget {
  const VoiceDNAScreen({super.key});

  @override
  State<VoiceDNAScreen> createState() => _VoiceDNAScreenState();
}

class _VoiceDNAScreenState extends State<VoiceDNAScreen> {
  int currentStep = 0;

  final List<String> steps = [
    "Comfortable Note",
    "Lowest Note",
    "Highest Note",
    "Analysis",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Voice DNA"), centerTitle: true),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const SizedBox(height: 20),

            const Icon(Icons.graphic_eq, size: 90),

            const SizedBox(height: 20),

            const Text(
              "HS MUSIC Voice DNA",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(steps[currentStep], style: const TextStyle(fontSize: 18)),

            const SizedBox(height: 40),

            LinearProgressIndicator(value: (currentStep + 1) / steps.length),

            const Spacer(),

            ElevatedButton(
              onPressed: () {
                if (currentStep < steps.length - 1) {
                  setState(() {
                    currentStep++;
                  });
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Voice DNA Analysis Completed"),
                    ),
                  );
                }
              },

              child: Text(currentStep == steps.length - 1 ? "Finish" : "Next"),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
