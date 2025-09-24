import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SurvivalGuideScreen extends StatelessWidget {
  const SurvivalGuideScreen({super.key});

  Widget _sectionCard({
    required String title,
    required String body,
    required IconData icon,
    Color iconColor = Colors.orangeAccent,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: const Color(0xFF1C2226),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1518),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Icon(icon, size: 36, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.roboto(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.orangeAccent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              body,
              style: GoogleFonts.openSans(color: Colors.white70, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guide de survie'),
        backgroundColor: const Color(0xFF0B0F12),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 12, bottom: 20),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SurviLink — Guide complet',
                    style: GoogleFonts.roboto(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.orangeAccent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Conseils essentiels à garder en tête en situation d\'urgence. Suivez chaque section pour rester en sécurité.',
                    style: GoogleFonts.openSans(color: Colors.white70, fontSize: 16),
                  ),
                ],
              ),
            ),

            // Sections du guide
            _sectionCard(
              title: 'Signe de détresse',
              body:
                  'Utilise le bouton "Envoyer ma localisation" pour placer un pin de détresse. Si possible, envoie aussi un SMS avec tes coordonnées.',
              icon: Icons.warning_amber_rounded,
            ),
            _sectionCard(
              title: 'Eau',
              body:
                  'Priorise l\'eau potable : 3 litres/jour si possible. Si tu dois purifier, fais bouillir pendant 1 min ou utilise des pastilles.',
              icon: Icons.water_drop,
            ),
            _sectionCard(
              title: 'Abris',
              body:
                  'Trouve un abri élevé et sec. Isoler ton corps du sol réduit la perte de chaleur. Utilise des matériaux naturels ou une bâche si disponible.',
              icon: Icons.home,
            ),
            _sectionCard(
              title: 'Feu',
              body:
                  'Rassemble du petit bois sec. Utilise un firestarter si tu en as. Protégez le feu du vent et évite les zones inflammables.',
              icon: Icons.local_fire_department,
            ),
            _sectionCard(
              title: 'Premiers secours',
              body:
                  'Arrête les hémorragies avec pression directe. Immobilise fractures et surveille la respiration. Avoir une trousse de secours est essentiel.',
              icon: Icons.healing,
            ),
            _sectionCard(
              title: 'Navigation',
              body:
                  'Si tu dois te déplacer, note landmarks et oriente-toi au soleil ou à une boussole. Partage ta route si possible.',
              icon: Icons.explore,
            ),
            _sectionCard(
              title: 'Communication',
              body:
                  'Conserve une batterie externe. Bluetooth et radios locales peuvent aider quand il n\'y a pas d\'internet. Prépare un signal visuel (feu ou miroir).',
              icon: Icons.wifi_protected_setup,
            ),

            // Rappels rapides
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                color: const Color(0xFF0E1518),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rappels rapides',
                        style: GoogleFonts.roboto(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Colors.orangeAccent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '1) Reste calme\n2) Évalue les blessures\n3) Appelle/alerte si possible\n4) Cherche eau et abri\n5) Allume un feu sécuritaire\n6) Oriente-toi et communique',
                        style: GoogleFonts.openSans(color: Colors.white70, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
