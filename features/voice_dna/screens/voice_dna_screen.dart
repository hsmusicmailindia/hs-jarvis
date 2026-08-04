import 'package:flutter/material.dart';

class VoiceDNAScreen extends StatefulWidget {
  const VoiceDNAScreen({super.key});

  @override
  State<VoiceDNAScreen> createState() => _VoiceDNAScreenState();
}

class _VoiceDNAScreenState extends State<VoiceDNAScreen> {

  int currentStep = 0;

  final List<String> titles = [
    "Welcome",
    "Comfortable Voice",
    "Lowest Note",
    "Highest Note",
    "Analysis"
  ];

  final List<String> descriptions = [
    "Your voice will now be analysed.",
    "Sing your most comfortable note.",
    "Sing the lowest note you can.",
    "Sing the highest note you can.",
    "Generating your Voice DNA..."
  ];

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text("Voice DNA"),
      ),

      body: Padding(

        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [

            const SizedBox(height:20),

            LinearProgressIndicator(
              value: (currentStep+1)/titles.length,
            ),

            const SizedBox(height:40),

            const Icon(
              Icons.graphic_eq,
              size:90,
            ),

            const SizedBox(height:25),

            Text(
              titles[currentStep],
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize:28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height:15),

            Text(
              descriptions[currentStep],
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize:18,
              ),
            ),

            const Spacer(),

            Row(

              children: [

                Expanded(

                  child: OutlinedButton(

                    onPressed: currentStep==0
                        ? null
                        : (){

                            setState(() {
                              currentStep--;
                            });

                          },

                    child: const Text("Back"),

                  ),

                ),

                const SizedBox(width:15),

                Expanded(

                  child: ElevatedButton(

                    onPressed: (){

                      if(currentStep<titles.length-1){

                        setState(() {
                          currentStep++;
                        });

                      }else{

                        ScaffoldMessenger.of(context).showSnackBar(

                          const SnackBar(
                            content: Text("Assessment Completed"),
                          ),

                        );

                      }

                    },

                    child: Text(
                      currentStep==titles.length-1
                          ? "Finish"
                          : "Next",
                    ),

                  ),

                ),

              ],

            ),

            const SizedBox(height:20),

          ],

        ),

      ),

    );

  }

}