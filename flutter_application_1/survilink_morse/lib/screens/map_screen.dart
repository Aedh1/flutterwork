import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // centres médicaux (modifiable)
  final List<Marker> _centers = [
    const Marker(point: LatLng(48.8566, 2.3522), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8660, 2.3600), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8450, 2.3400), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8700, 2.3300), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8500, 2.3700), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8585, 2.2950), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    const Marker(point: LatLng(48.8400, 2.3600), width: 40, height: 40, child: Icon(Icons.local_hospital, color: Colors.red, size: 36)),
    // ajoute en-dessous si besoin
  ];

  Marker? _distressMarker;
  bool _downloading = false;
  double _downloadProgress = 0.0;

  // dossier local pour stocker tuiles
  Future<Directory> get _tileDir async {
    final d = await getApplicationDocumentsDirectory();
    final tilePath = Directory('${d.path}/map_tiles');
    if (!await tilePath.exists()) await tilePath.create(recursive: true);
    return tilePath;
  }

  // conversion lat/lon -> tile X/Y (slippy map)
  int lon2tileX(double lon, int z) => ((lon + 180.0) / 360.0 * (1 << z)).floor();
  int lat2tileY(double lat, int z) {
    final rad = lat * pi / 180.0;
    return ((1 - log(tan(rad) + 1 / cos(rad)) / pi) / 2 * (1 << z)).floor();
  }

  // télécharge les tuiles pour la bounding box et zooms donnés
  Future<void> _downloadTiles({
    required LatLng southWest,
    required LatLng northEast,
    int minZoom = 12,
    int maxZoom = 14,
  }) async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    final dir = await _tileDir;
    int total = 0;
    int fetched = 0;

    // calcule le nombre total de tuiles
    final List<Map<String,int>> ranges = [];
    for (int z = minZoom; z <= maxZoom; z++) {
      final xMin = lon2tileX(southWest.longitude, z);
      final xMax = lon2tileX(northEast.longitude, z);
      final yMin = lat2tileY(northEast.latitude, z);
      final yMax = lat2tileY(southWest.latitude, z);
      ranges.add({'z': z, 'xMin': min(xMin, xMax), 'xMax': max(xMin, xMax), 'yMin': min(yMin, yMax), 'yMax': max(yMin, yMax)});
    total += ((max(xMin, xMax) - min(xMin, xMax) + 1) * (max(yMin, yMax) - min(yMin, yMax) + 1)).toInt();
    }

    final client = http.Client();

    try {
      for (final r in ranges) {
        final z = r['z']!;
        for (int x = r['xMin']!; x <= r['xMax']!; x++) {
          for (int y = r['yMin']!; y <= r['yMax']!; y++) {
            final file = File('${dir.path}/$z/$x/$y.png');
            if (await file.exists()) {
              fetched++;
              setState(() => _downloadProgress = fetched / total);
              continue;
            }
            await file.parent.create(recursive: true);
            final url = 'https://tile.openstreetmap.org/$z/$x/$y.png';
            try {
              final resp = await client.get(Uri.parse(url));
              if (resp.statusCode == 200) {
                await file.writeAsBytes(resp.bodyBytes);
              }
            } catch (_) {
              // ignore single tile error (continue)
            }
            fetched++;
            setState(() => _downloadProgress = fetched / total);
          }
        }
      }
    } finally {
      client.close();
      setState(() {
        _downloading = false;
        _downloadProgress = 0;
      });
    }
  }

  // vérifie si on a déjà téléchargé des tuiles (simple check: dossier non vide)
  Future<bool> _hasLocalTiles() async {
    final dir = await _tileDir;
    try {
      return dir.listSync(recursive: true).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // fab pour lancer download avec une popup simple (zone + zoom prédéf)
  void _promptDownload() async {
    // exemple simple : area around Paris center +-0.05 deg
    const sw = LatLng(48.815, 2.24); // sud-ouest
    const ne = LatLng(48.90, 2.45);  // nord-est
    const minZoom = 12;
    const maxZoom = 14;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Télécharger la carte'),
        content: Text('Télécharger la zone (zoom $minZoom–$maxZoom) pour utilisation offline ? Cela peut prendre du temps et de l’espace.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Télécharger')),
        ],
      ),
    );

    if (ok == true) {
      await _downloadTiles(southWest: sw, northEast: ne, minZoom: minZoom, maxZoom: maxZoom);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Téléchargement terminé (ou partiellement terminé).')));
      setState(() {}); // refresh map (markers will use files)
    }
  }

  // Envoie la localisation de détresse (fonctionne sans connexion car utilise GPS)
  Future<void> _sendDistressPin() async {
    setState(() { /* show loading optional */ });
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permission localisation non accordée.')));
      return;
    }

    try {
      final p = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);
      final m = Marker(point: LatLng(p.latitude, p.longitude), width: 56, height: 56, child: const Icon(Icons.report_problem, color: Colors.orangeAccent, size: 44));
      setState(() => _distressMarker = m);

      final gmaps = 'https://www.google.com/maps/search/?api=1&query=${p.latitude},${p.longitude}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Détresse placée — ${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}'),
          action: SnackBarAction(label: 'Copier', onPressed: () {
            // copie coords dans le presse-papiers (si tu veux ajouter)
          }),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileTemplateFuture = _tileDir.then((d) => '${d.path}/{z}/{x}/{y}.png');

    return FutureBuilder<String>(
      future: fileTemplateFuture,
      builder: (ctx, snap) {
        const hasLocal = false;
        if (snap.connectionState == ConnectionState.done) {
          // on sait où sont les tuiles locales
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Centres médicaux'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                tooltip: 'Télécharger zone',
                onPressed: _downloading ? null : _promptDownload,
                icon: const Icon(Icons.download),
              ),
            ],
          ),
          body: FutureBuilder<bool>(
            future: _hasLocalTiles(),
            builder: (c, s) {
              final localAvailable = s.data ?? false;
              return Stack(
                children: [
                  FlutterMap(
                    options: const MapOptions(
                      initialCenter: LatLng(48.8566, 2.3522),
                      initialZoom: 12,
                    ),
                    children: [
                      // If local tiles available, add file tile layer first
                      if (localAvailable)
                        TileLayer(
                          urlTemplate: snap.data ?? '',
                          tileProvider: FileTileProvider(),
                          // file provider uses local files like /.../{z}/{x}/{y}.png
                        ),
                      // Always keep online layer as fallback
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.survilink_morse',
                      ),
                      MarkerLayer(
                        markers: [
                          ..._centers,
                          if (_distressMarker != null) _distressMarker!,
                        ],
                      ),
                    ],
                  ),

                  if (_downloading)
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 16,
                      child: Card(
                        color: Colors.black87,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              const Text('Téléchargement en cours...', style: TextStyle(color: Colors.white)),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(value: _downloadProgress),
                              const SizedBox(height: 6),
                              Text('${(_downloadProgress * 100).toStringAsFixed(0)}%', style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.all(12.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _sendDistressPin,
              icon: const Icon(Icons.warning_amber_rounded),
              label: const Text('Envoyer ma localisation (Détresse)'),
            ),
          ),
        );
      },
    );
  }
}
