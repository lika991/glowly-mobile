import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'app_settings.dart';

class NearbySalonsPage extends StatefulWidget {
  final ValueChanged<Json>? onSalonTap;
  const NearbySalonsPage({super.key, this.onSalonTap});
  @override
  State<NearbySalonsPage> createState() => _NearbySalonsPageState();
}

class _NearbySalonsPageState extends State<NearbySalonsPage> {
  final MapController _mapController = MapController();
  Position? position;
  late Future<List<Json>> salons;
  String? locationError;
  bool showMap = true;
  Json? selectedSalon;
  double _zoom = 13;

  @override
  void initState() {
    super.initState();
    salons = api.list('salons');
    _locate();
  }

  Future<void> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Location services are turned off.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission was not granted.');
      }
      final current = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        position = current;
        salons = _loadNearby(current);
        locationError = null;
      });
    } catch (e) {
      if (mounted) setState(() => locationError = e.toString());
    }
  }

  Future<List<Json>> _loadNearby(Position p) async {
    if (api.demo) return api.list('salons');
    return api.list(
      'salons?latitude=${p.latitude}&longitude=${p.longitude}&radius_km=50',
    );
  }

  Widget _salonPhoto(Json salon) {
    final image = api.imageUrl(salon['cover_image'], salon['logo']);
    if (image == null) {
      return const ColoredBox(
        color: Color(0xffeaf2fb),
        child: Center(child: Icon(Icons.spa_outlined, size: 30)),
      );
    }
    return Image.network(
      image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: Color(0xffeaf2fb),
        child: Center(child: Icon(Icons.spa_outlined, size: 30)),
      ),
    );
  }

  Future<void> _directions(Json salon) async {
    final lat = double.tryParse('${salon['latitude']}');
    final lng = double.tryParse('${salon['longitude']}');
    if (lat == null || lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _selectSalon(Json salon) {
    final lat = double.tryParse('${salon['latitude']}');
    final lng = double.tryParse('${salon['longitude']}');
    setState(() => selectedSalon = salon);
    if (lat != null && lng != null) {
      _mapController.move(LatLng(lat, lng), 15);
      _zoom = 15;
    }
  }

  Widget _map(List<Json> rows, LatLng center) {
    final markers = <Marker>[];
    final hasSalonLocations = rows.any((salon) =>
        double.tryParse('${salon['latitude']}') != null &&
        double.tryParse('${salon['longitude']}') != null);
    for (final salon in rows) {
      final lat = double.tryParse('${salon['latitude']}');
      final lng = double.tryParse('${salon['longitude']}');
      if (lat == null || lng == null) continue;
      final selected =
          selectedSalon?['id'].toString() == salon['id'].toString();
      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 48,
          height: 52,
          child: GestureDetector(
            onTap: () => _selectSalon(salon),
            child: Icon(
              Icons.location_pin,
              size: selected ? 48 : 40,
              color: selected
                  ? const Color(0xffd81b60)
                  : const Color(0xffed6b9a),
            ),
          ),
        ),
      );
    }
    if (position != null) {
      markers.add(
        Marker(
          point: LatLng(position!.latitude, position!.longitude),
          width: 24,
          height: 24,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 5),
              ],
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: 430,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: _zoom,
              minZoom: 3,
              maxZoom: 18,
              onTap: (_, __) => setState(() => selectedSalon = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.glowly.mobile',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                _mapButton(Icons.add, () {
                  _zoom = (_zoom + 1).clamp(3, 18).toDouble();
                  _mapController.move(_mapController.camera.center, _zoom);
                }),
                const SizedBox(height: 8),
                _mapButton(Icons.remove, () {
                  _zoom = (_zoom - 1).clamp(3, 18).toDouble();
                  _mapController.move(_mapController.camera.center, _zoom);
                }),
                const SizedBox(height: 8),
                _mapButton(Icons.my_location, () {
                  final target = position == null
                      ? const LatLng(11.5564, 104.9282)
                      : LatLng(position!.latitude, position!.longitude);
                  _zoom = 14;
                  _mapController.move(target, _zoom);
                }),
              ],
            ),
          ),
          Positioned(
            right: 8,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              color: Colors.white.withValues(alpha: .9),
              child: const Text(
                '© OpenStreetMap',
                style: TextStyle(fontSize: 10, color: Colors.black87),
              ),
            ),
          ),
          if (selectedSalon != null)
            Positioned(
              left: 12,
              right: 54,
              bottom: 14,
              child: _selectedSalonCard(selectedSalon!),
            ),
          if (!hasSalonLocations)
            Positioned(
              left: 16,
              right: 64,
              top: 14,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    tr('Salons need map coordinates to appear here.'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _mapButton(IconData icon, VoidCallback onPressed) => Material(
    color: Colors.white,
    elevation: 3,
    borderRadius: BorderRadius.circular(10),
    child: IconButton(
      onPressed: onPressed,
      icon: Icon(icon),
      visualDensity: VisualDensity.compact,
    ),
  );

  Widget _selectedSalonCard(Json salon) => Card(
    elevation: 6,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: widget.onSalonTap == null ? null : () => widget.onSalonTap!(salon),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: SizedBox(width: 54, height: 54, child: _salonPhoto(salon)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${salon['salon_name'] ?? salon['name'] ?? 'Salon'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    '${salon['address'] ?? salon['city'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr('Directions'),
              onPressed: () => _directions(salon),
              icon: const Icon(Icons.directions, color: Color(0xffd81b60)),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Nearby salons'))),
    body: FutureBuilder<List<Json>>(
      future: salons,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final rows = snapshot.data!;
        final center = position == null
            ? const LatLng(11.5564, 104.9282)
            : LatLng(position!.latitude, position!.longitude);
        return ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(tr('Map view')),
                    icon: const Icon(Icons.map_outlined),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(tr('List view')),
                    icon: const Icon(Icons.list_alt),
                  ),
                ],
                selected: {showMap},
                onSelectionChanged: (values) =>
                    setState(() => showMap = values.first),
              ),
            ),
            if (showMap) _map(rows, center),
            if (locationError != null)
              ListTile(
                leading: const Icon(Icons.location_off),
                title: Text(locationError!),
                trailing: TextButton(
                  onPressed: _locate,
                  child: Text(tr('Retry')),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                '${rows.length} ${tr('salons nearby')}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ...rows.map(
              (salon) => Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onSalonTap == null
                      ? null
                      : () => widget.onSalonTap!(salon),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 82,
                            height: 76,
                            child: _salonPhoto(salon),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${salon['salon_name'] ?? salon['name'] ?? 'Salon'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${salon['address'] ?? salon['city'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (salon['distance_km'] != null)
                                Text(
                                  '${salon['distance_km']} km · ${tr('nearby')}',
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: tr('Directions'),
                          onPressed: () => _directions(salon),
                          icon: const Icon(Icons.directions_outlined),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class AttendanceQrPage extends StatefulWidget {
  const AttendanceQrPage({super.key});
  @override
  State<AttendanceQrPage> createState() => _AttendanceQrPageState();
}

class _AttendanceQrPageState extends State<AttendanceQrPage> {
  final salonId = TextEditingController();
  String? qr;
  bool busy = false;
  @override
  void dispose() {
    salonId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Attendance QR'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr('Enter the salon ID to generate a short-lived staff check-in QR.'),
        ),
        TextField(
          controller: salonId,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: tr('Salon ID')),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  try {
                    final result = await api.request('POST', 'attendance/qr', {
                      'salon_id': int.parse(salonId.text),
                    });
                    final payload = result is Map
                        ? (result['qr_data'] ?? result['data']?['qr_data'])
                        : null;
                    if (payload == null)
                      throw Exception('The API did not return a QR payload.');
                    if (mounted) setState(() => qr = payload.toString());
                  } catch (e) {
                    if (mounted)
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('$e')));
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(tr('Generate QR')),
        ),
        if (qr != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: QrImageView(data: qr!, size: 260),
            ),
          ),
        if (qr != null)
          Text(tr('This QR expires soon. Generate a new one if it expires.')),
      ],
    ),
  );
}

class AttendanceScanPage extends StatefulWidget {
  const AttendanceScanPage({super.key});
  @override
  State<AttendanceScanPage> createState() => _AttendanceScanPageState();
}

class _AttendanceScanPageState extends State<AttendanceScanPage> {
  bool handled = false, busy = false;
  String action = 'check_in';
  MobileScannerController? controller;

  Future<void> _scan(BarcodeCapture capture) async {
    if (handled || busy) return;
    final codes = capture.barcodes;
    final raw = codes.isEmpty ? null : codes.first.rawValue;
    if (raw == null || raw.isEmpty) return;
    setState(() => busy = true);
    try {
      await api.request('POST', 'attendance/scan', {
        'qr_data': raw,
        'action': action,
      });
      if (mounted) {
        setState(() => handled = true);
        await controller?.stop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Attendance recorded.'))));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    controller ??= MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
    return Scaffold(
      appBar: AppBar(title: Text(tr('Scan attendance'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'check_in', label: Text(tr('Check in'))),
                ButtonSegment(value: 'check_out', label: Text(tr('Check out'))),
              ],
              selected: {action},
              onSelectionChanged: busy || handled
                  ? null
                  : (s) => setState(() => action = s.first),
            ),
          ),
          Expanded(
            child: handled
                ? Center(
                    child: FilledButton(
                      onPressed: () => setState(() => handled = false),
                      child: Text(tr('Scan another')),
                    ),
                  )
                : MobileScanner(controller: controller!, onDetect: _scan),
          ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }
}
