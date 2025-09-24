import 'package:flutter/material.dart';

class MedicalScreen extends StatefulWidget {
  const MedicalScreen({super.key});

  @override
  State<MedicalScreen> createState() => _MedicalScreenState();
}

class _MedicalScreenState extends State<MedicalScreen> {
  final TextEditingController _idController = TextEditingController();
  String? dossier;

  void _loadDossier() {
    setState(() {
      if (_idController.text == "1234") {
        dossier = """
Patient: Jean Dupont
Âge: 42
Allergies: Aucune
Traitement: Antibiotiques
        """;
      } else {
        dossier = "Aucun dossier trouvé pour cet identifiant.";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Suivi dossier médical"),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _idController,
              decoration: const InputDecoration(
                labelText: "Identifiant médical",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _loadDossier,
              icon: const Icon(Icons.search),
              label: const Text("Chercher"),
            ),
            const SizedBox(height: 20),
            if (dossier != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  dossier!,
                  style: const TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
