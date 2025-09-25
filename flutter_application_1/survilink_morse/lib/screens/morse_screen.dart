import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter_tts/flutter_tts.dart';

class MorseScreen extends StatefulWidget {
  const MorseScreen({super.key});
  @override
  State<MorseScreen> createState() => _MorseScreenState();
}

class _MorseScreenState extends State<MorseScreen> {
  String currentLetter = ""; // buffer pour une lettre ('.' / '-')
  String morseLine = "";     // morse complet (" " entre lettres, "/" entre mots)
  String currentImage = "assets/images/default.png";

  final TextEditingController textController = TextEditingController();

  final AudioPlayer _dot = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  final AudioPlayer _dash = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  final FlutterTts _tts = FlutterTts();

  late final Map<String, String> morseToChar;
  late final Map<String, String> charToMorse;

  // Timers pour détecter pauses
  Timer? _letterTimer;
  Timer? _wordTimer;

  // Lecture morse (pour redémarrer proprement)
  int _playSession = 0;

  // Durées
  static const dotFlash = Duration(milliseconds: 100);
  static const dashFlash = Duration(milliseconds: 400);
  static const dotVibeMs = 100;
  static const dashVibeMs = 400;
  static const letterPause = Duration(milliseconds: 600);  // fin lettre
  static const wordPause   = Duration(milliseconds: 1400); // fin mot

  // Presets prêts à envoyer
  final List<String> _presets = const [
    "sos",
    "je suis blessé",
    "je te reçois",
    "survilink est le projet gagnant",
  ];
  String? _selectedPreset;

  @override
  void initState() {
    super.initState();
    _initMap();
    _initTts();
  }

  void _initMap() {
    charToMorse = {
      'A': '.-','B': '-...','C': '-.-.','D': '-..','E': '.','F': '..-.',
      'G': '--.','H': '....','I': '..','J': '.---','K': '-.-','L': '.-..',
      'M': '--','N': '-.','O': '---','P': '.--.','Q': '--.-','R': '.-.',
      'S': '...','T': '-','U': '..-','V': '...-','W': '.--','X': '-..-',
      'Y': '-.--','Z': '--..',
      '0': '-----','1': '.----','2': '..---','3': '...--','4': '....-',
      '5': '.....','6': '-....','7': '--...','8': '---..','9': '----.',
    };
    morseToChar = {for (var e in charToMorse.entries) e.value: e.key};
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("fr-FR");
    await _tts.setSpeechRate(0.9);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  // --- Actions (tap boutons) ---
  Future<void> _tapDot() async {
    setState(() => currentLetter += ".");
    await _playFeedback(dot: true);
    _flashImage("assets/images/blackpress.png", dotFlash);
    _scheduleDecode();
  }

  Future<void> _tapDash() async {
    setState(() => currentLetter += "-");
    await _playFeedback(dot: false);
    _flashImage("assets/images/redpress.png", dashFlash);
    _scheduleDecode();
  }

  Future<void> _playFeedback({required bool dot}) async {
    if (dot) {
      await _dot.play(AssetSource('sounds/dot.mp3'));
    } else {
      await _dash.play(AssetSource('sounds/dash.mp3'));
    }
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: dot ? dotVibeMs : dashVibeMs, amplitude: 128);
    }
  }

  void _flashImage(String path, Duration duration) {
    setState(() => currentImage = path);
    Timer(duration, () {
      if (mounted) setState(() => currentImage = "assets/images/default.png");
    });
  }

  // --- Décodage auto par pauses ---
  void _scheduleDecode() {
    _letterTimer?.cancel();
    _wordTimer?.cancel();

    _letterTimer = Timer(letterPause, () {
      if (currentLetter.isNotEmpty) {
        final char = (morseToChar[currentLetter] ?? '?').toLowerCase();
        setState(() {
          textController.text += char;
          if (morseLine.isNotEmpty) morseLine += " ";
          morseLine += currentLetter;
          currentLetter = "";
        });
      }
    });

    _wordTimer = Timer(wordPause, () {
      if (!textController.text.endsWith(" ")) {
        setState(() => textController.text += " ");
      }
      if (morseLine.isNotEmpty && !morseLine.trimRight().endsWith("/")) {
        setState(() => morseLine += " / ");
      }
    });
  }

  void _clearAll() {
    setState(() {
      currentLetter = "";
      morseLine = "";
      textController.clear();
      currentImage = "assets/images/default.png";
    });
  }

  void _backspace() {
    if (currentLetter.isNotEmpty) {
      setState(() => currentLetter =
          currentLetter.substring(0, currentLetter.length - 1));
    } else if (textController.text.isNotEmpty) {
      setState(() =>
          textController.text = textController.text.substring(0, textController.text.length - 1));
    }
  }

  // --- Texte -> Morse ---
  void _textToMorse() {
    final text = textController.text.toUpperCase();
    final buffer = StringBuffer();
    for (final ch in text.split('')) {
      if (charToMorse.containsKey(ch)) {
        buffer.write("${charToMorse[ch]} ");
      } else if (ch == " ") {
        buffer.write("/ ");
      }
    }
    setState(() => morseLine = buffer.toString().trim());
  }

  // --- Morse -> Texte ---
  void _morseToText() {
    final tokens = morseLine.trim().split(RegExp(r'\s+'));
    final out = StringBuffer();
    for (final t in tokens) {
      if (t == "/") {
        out.write(' ');
      } else if (t.isEmpty) {
        continue;
      } else {
        out.write((morseToChar[t] ?? '?').toLowerCase());
      }
    }
    setState(() => textController.text = out.toString());
  }

  // --- Lire le Morse (sons + animations images) ---
  Future<void> _playMorse() async {
    _playSession++;
    final session = _playSession;

    await _dot.stop();
    await _dash.stop();
    await Future.delayed(const Duration(milliseconds: 20));

    for (final symbol in morseLine.split('')) {
      if (session != _playSession) return;

      if (symbol == ".") {
        await _playFeedback(dot: true);
        _flashImage("assets/images/blackpress.png", dotFlash);
        await Future.delayed(dotFlash + const Duration(milliseconds: 100));
      } else if (symbol == "-") {
        await _playFeedback(dot: false);
        _flashImage("assets/images/redpress.png", dashFlash);
        await Future.delayed(dashFlash + const Duration(milliseconds: 100));
      } else if (symbol == " ") {
        await Future.delayed(const Duration(milliseconds: 200)); // pause lettre
      } else if (symbol == "/") {
        await Future.delayed(const Duration(milliseconds: 600)); // pause mot
      }
    }

    if (mounted) setState(() => currentImage = "assets/images/default.png");
  }

  // --- Lire le texte (TTS) ---
  Future<void> _readText() async {
    final text = textController.text.trim();
    if (text.isEmpty) return;
    // ignore: discarded_futures
    _tts.stop();
    await _tts.speak(text);
  }

  // --- Preset: remplit texte + morse ---
  void _applyPreset(String phrase) {
    _selectedPreset = phrase;
    textController.text = phrase.toLowerCase();
    _textToMorse();
    setState(() {});
  }

  // --- Envoyer (placeholder: copie presse-papiers + snackbar) ---
  Future<void> _send() async {
    final msg = textController.text.trim();
    if (msg.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: msg));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Message copié. Prêt à envoyer.')),
    );
  }

  @override
  void dispose() {
    _letterTimer?.cancel();
    _wordTimer?.cancel();

    _dot.dispose();
    _dash.dispose();

    // flutter_tts n'a pas de dispose() public — on stoppe simplement
    // ignore: discarded_futures
    _tts.stop();

    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final imageHeight = media.size.height * 0.45; // << image agrandie et fixe (~45% hauteur écran)

    return Scaffold(
      appBar: AppBar(
        title: const Text("Clavier Morse"),
        automaticallyImplyLeading: false,
      ),

      // 👉 Tout est désormais scrollable
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            // Ligne input + bouton Envoyer
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF12161A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: textController,
                      onChanged: (_) => setState(() {}), // pour (dé)activer "Lire le texte"
                      style: const TextStyle(fontSize: 22, color: Colors.white),
                      decoration: const InputDecoration.collapsed(
                        hintText: "Texte traduit (ou tapez ici)",
                        hintStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _send,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("Envoyer"),
                  ),
                ],
              ),
            ),

            // Ligne de boutons : Texte→Morse  |  Morse→Texte
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _textToMorse,
                      icon: const Icon(Icons.sync_alt),
                      label: const Text("Texte → Morse"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: morseLine.isEmpty ? null : _morseToText,
                      icon: const Icon(Icons.translate),
                      label: const Text("Morse → Texte"),
                    ),
                  ),
                ],
              ),
            ),

            // Sélecteur de phrases prêtes
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedPreset,
                items: _presets
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                decoration: const InputDecoration(
                  labelText: "Phrases prêtes (ajout auto)",
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) {
                  if (val != null) _applyPreset(val);
                },
              ),
            ),

            // Morse code affiché
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF12161A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                morseLine.isEmpty ? "Morse généré ici" : morseLine,
                style: TextStyle(color: cs.primary, fontSize: 18),
              ),
            ),

            // Ligne de lecture : Lire le Morse | Lire le texte
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: morseLine.isEmpty ? null : _playMorse,
                      icon: const Icon(Icons.volume_up),
                      label: const Text("Lire le Morse"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: textController.text.trim().isEmpty ? null : _readText,
                      icon: const Icon(Icons.record_voice_over),
                      label: const Text("Lire le texte"),
                    ),
                  ),
                ],
              ),
            ),

            // IMAGE agrandie, dans un bloc à hauteur fixe (scroll autour possible)
            Container(
              height: imageHeight,
              margin: const EdgeInsets.only(top: 12, left: 12, right: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    // Image centrée et large
                    Positioned.fill(
                      child: Center(
                        child: FractionallySizedBox(
                          widthFactor: 0.98,
                          heightFactor: 0.98,
                          child: Image.asset(
                            currentImage,
                            fit: BoxFit.contain,
                            alignment: Alignment.center,
                          ),
                        ),
                      ),
                    ),
                    // Zones tactiles couvrant le bloc image
                    Positioned.fill(
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _tapDot,
                              behavior: HitTestBehavior.opaque,
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: _tapDash,
                              behavior: HitTestBehavior.opaque,
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Boutons basiques
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: _backspace,
                    icon: const Icon(Icons.backspace),
                    label: const Text("Effacer"),
                  ),
                  ElevatedButton.icon(
                    onPressed: _clearAll,
                    icon: const Icon(Icons.delete_sweep),
                    label: const Text("Tout effacer"),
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
