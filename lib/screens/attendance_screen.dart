import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';
import '../widgets/full_image_viewer.dart';

class AttendanceScreen extends StatefulWidget {
  final UserProfile profile;
  const AttendanceScreen({super.key, required this.profile});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _onlyToday = true;
  bool _busy = false;
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _selectedDateKey = '';

  static const _monthNames = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<Position> _getRealPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'GPS mati. Aktifkan lokasi terlebih dahulu.';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw 'Izin lokasi ditolak. Aktifkan di Pengaturan HP.';
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    if (pos.isMocked) {
      throw 'Terdeteksi Fake GPS / lokasi palsu. Matikan mock location.';
    }
    return pos;
  }

  Future<void> _submitDialog(String status) async {
    final noteCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();
    String issueStatus = 'selesai';
    File? pickedPhoto;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(
            status == 'hadir'
                ? 'Absen Masuk (Hadir)'
                : status == 'izin'
                    ? 'Ajukan Izin'
                    : 'Ajukan Sakit',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (status == 'hadir') ...[
                  if (pickedPhoto != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          pickedPhoto!,
                          width: double.infinity,
                          height: 120,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: Text(
                        pickedPhoto == null ? 'Ambil Foto Bukti' : 'Foto Ulang',
                      ),
                      onPressed: () async {
                        final x = await _picker.pickImage(
                          source: ImageSource.camera,
                          imageQuality: 70,
                          maxWidth: 1080,
                        );
                        if (x != null) {
                          setDlg(() => pickedPhoto = File(x.path));
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: status == 'hadir'
                        ? 'Aktivitas / kendala hari ini...'
                        : 'Alasan izin / keterangan sakit...',
                  ),
                ),
                if (status == 'hadir') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: tagsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tag Skill (pisahkan koma)',
                      hintText: 'flutter, sql, jaringan',
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: issueStatus,
                    decoration: const InputDecoration(
                      labelText: 'Status Penyelesaian',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'selesai',
                        child: Text('Selesai / Lancar'),
                      ),
                      DropdownMenuItem(
                        value: 'kendala',
                        child: Text('Ada Kendala'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDlg(() => issueStatus = v);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
              onPressed: () {
                if (status == 'hadir' && pickedPhoto == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Ambil foto bukti dulu ya.')),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Kirim'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    setState(() => _busy = true);
    try {
      double? lat;
      double? lng;
      String photoUrl = '';

      if (status == 'hadir') {
        final pos = await _getRealPosition();
        lat = pos.latitude;
        lng = pos.longitude;
        photoUrl = await SupabaseService.instance.uploadAttendancePhoto(
          file: pickedPhoto!,
          userId: widget.profile.id,
          prefix: 'masuk',
        );
      }

      await SupabaseService.instance.submitAttendance(
        profile: widget.profile,
        status: status,
        activityNote: noteCtrl.text,
        tags: parseTagInput(tagsCtrl.text),
        issueStatus: issueStatus,
        checkInLat: lat,
        checkInLng: lng,
        checkInPhotoUrl: photoUrl,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal absen: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOutDialog(AttendanceItem item) async {
    final noteCtrl = TextEditingController(text: item.activityNote);
    final tagsCtrl = TextEditingController(text: item.tags.join(', '));
    String issueStatus = item.issueStatus;
    File? pickedPhoto;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Absen Pulang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pickedPhoto != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        pickedPhoto!,
                        width: double.infinity,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(
                      pickedPhoto == null ? 'Ambil Foto Pulang' : 'Foto Ulang',
                    ),
                    onPressed: () async {
                      final x = await _picker.pickImage(
                        source: ImageSource.camera,
                        imageQuality: 70,
                        maxWidth: 1080,
                      );
                      if (x != null) {
                        setDlg(() => pickedPhoto = File(x.path));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Ringkasan aktivitas & solusi yang selesai...',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: tagsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tag Skill (pisahkan koma)',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: issueStatus,
                  decoration: const InputDecoration(
                    labelText: 'Status Akhir Hari',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'selesai',
                      child: Text('Selesai (bisa jadi solusi!)'),
                    ),
                    DropdownMenuItem(
                      value: 'kendala',
                      child: Text('Masih Ada Kendala'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDlg(() => issueStatus = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kSuccessGreen),
              onPressed: () {
                if (pickedPhoto == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Ambil foto pulang dulu ya.')),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan & Pulang'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final pos = await _getRealPosition();
      final photoUrl = await SupabaseService.instance.uploadAttendancePhoto(
        file: pickedPhoto!,
        userId: widget.profile.id,
        prefix: 'pulang',
      );
      await SupabaseService.instance.checkOutAttendance(
        attendanceId: item.id,
        activityNote: noteCtrl.text,
        tags: parseTagInput(tagsCtrl.text),
        issueStatus: issueStatus,
        checkOutLat: pos.latitude,
        checkOutLng: pos.longitude,
        checkOutPhotoUrl: photoUrl,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal absen pulang: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reviewDialog(AttendanceItem item, String reviewStatus) async {
    final noteCtrl = TextEditingController(text: item.reviewerNote);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          reviewStatus == 'disetujui' ? 'Setujui Absensi' : 'Minta Revisi',
        ),
        content: TextField(
          controller: noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Catatan pembimbing (opsional)...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  reviewStatus == 'disetujui' ? kSuccessGreen : kWarnAmber,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await SupabaseService.instance.reviewAttendance(
      attendanceId: item.id,
      reviewStatus: reviewStatus,
      reviewerNote: noteCtrl.text,
    );
  }

  void _showDaySheet(String dateKey, AttendanceItem? item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            if (item == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.event_busy_rounded,
                        size: 36,
                        color: Colors.black38,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tidak ada absensi pada $dateKey',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              _detailContent(item, false),
          ],
        ),
      ),
    );
  }

  Color _statusCol(String s) =>
      s == 'hadir' ? kSuccessGreen : s == 'izin' ? kWarnAmber : kDangerRed;

  String _fmtCoord(double? lat, double? lng) {
    if (lat == null || lng == null) return '';
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  Widget _photoThumb({
    required String url,
    required String title,
    required IconData emptyIcon,
    required String emptyText,
  }) {
    if (url.isEmpty) {
      return Container(
        height: 92,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(emptyIcon, size: 22, color: Colors.black38),
            const SizedBox(height: 4),
            Text(
              emptyText,
              style: const TextStyle(fontSize: 10, color: Colors.black45),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () => FullImageViewer.open(context, url, title: title),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              url,
              width: double.infinity,
              height: 92,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 92,
                color: Colors.black12,
                alignment: Alignment.center,
                child: const Text(
                  'Gagal muat',
                  style: TextStyle(fontSize: 10),
                ),
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.zoom_in_rounded,
                size: 13,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _absenSlot({
    required String label,
    required Color color,
    required String timeText,
    required String photoUrl,
    required String viewerTitle,
    required String coordText,
    required String emptyText,
    Widget? actionButton,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Text(
              timeText,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _photoThumb(
          url: photoUrl,
          title: viewerTitle,
          emptyIcon: Icons.photo_camera_outlined,
          emptyText: emptyText,
        ),
        if (coordText.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.location_on_rounded, size: 11, color: color),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  coordText,
                  style: const TextStyle(fontSize: 9.5, color: Colors.black54),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
        if (actionButton != null) ...[
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: actionButton),
        ],
      ],
    );
  }

  Widget _todayCard(String today, AttendanceItem? todayItem) {
    final bool hasCheckIn = todayItem != null;
    final bool isHadir = todayItem?.status == 'hadir';
    final bool hasCheckOut =
        todayItem != null && todayItem.checkOutAt.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hari Ini • $today',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.black54,
                  ),
                ),
                Text(
                  todayItem == null
                      ? 'BELUM ABSEN'
                      : todayItem.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: todayItem == null
                        ? kPrimaryBlue
                        : _statusCol(todayItem.status),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _absenSlot(
                      label: 'MASUK',
                      color: kSuccessGreen,
                      timeText: todayItem?.formattedCheckIn ?? '-',
                      photoUrl: todayItem?.checkInPhotoUrl ?? '',
                      viewerTitle: 'Foto Masuk ($today)',
                      coordText: _fmtCoord(
                        todayItem?.checkInLat,
                        todayItem?.checkInLng,
                      ),
                      emptyText: hasCheckIn ? 'Tanpa foto' : 'Belum masuk',
                      actionButton: !hasCheckIn
                          ? FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: kSuccessGreen,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.login_rounded, size: 15),
                              label: const Text(
                                'Masuk',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed:
                                  _busy ? null : () => _submitDialog('hadir'),
                            )
                          : null,
                    ),
                  ),
                  const VerticalDivider(width: 18, thickness: 1),
                  Expanded(
                    child: _absenSlot(
                      label: 'PULANG',
                      color: kPrimaryBlue,
                      timeText: todayItem?.formattedCheckOut ?? '-',
                      photoUrl: todayItem?.checkOutPhotoUrl ?? '',
                      viewerTitle: 'Foto Pulang ($today)',
                      coordText: _fmtCoord(
                        todayItem?.checkOutLat,
                        todayItem?.checkOutLng,
                      ),
                      emptyText: !hasCheckIn
                          ? 'Tunggu masuk'
                          : hasCheckOut
                              ? 'Tanpa foto'
                              : 'Belum pulang',
                      actionButton: hasCheckIn && isHadir && !hasCheckOut
                          ? FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: kPrimaryBlue,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 15),
                              label: const Text(
                                'Pulang',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _checkOutDialog(todayItem),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            if (!hasCheckIn) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _busy ? null : () => _submitDialog('izin'),
                      child: const Text(
                        'Ajukan Izin',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _busy ? null : () => _submitDialog('sakit'),
                      child: const Text(
                        'Ajukan Sakit',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (hasCheckOut) ...[
              const SizedBox(height: 8),
              const Text(
                'Absensi hari ini lengkap tercatat.',
                style: TextStyle(
                  fontSize: 11,
                  color: kSuccessGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _calendarCard(List<AttendanceItem> mine, String today) {
    final byDate = <String, AttendanceItem>{};
    for (final item in mine) {
      byDate[item.attDate] = item;
    }

    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final startOffset = firstDay.weekday - 1;
    final totalCells = startOffset + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    const dayHeaders = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month - 1,
                      );
                    });
                  },
                ),
                Text(
                  '${_monthNames[_focusedMonth.month]} ${_focusedMonth.year}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month + 1,
                      );
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: dayHeaders
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.black45,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 6),
            ...List.generate(rowCount, (row) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: List.generate(7, (col) {
                    final cellIdx = row * 7 + col;
                    final day = cellIdx - startOffset + 1;
                    if (day < 1 || day > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 36));
                    }
                    final dt = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      day,
                    );
                    final key = _dateKey(dt);
                    final rec = byDate[key];
                    final isToday = key == today;
                    final isSelected = key == _selectedDateKey;
                    final bgCol = rec != null
                        ? _statusCol(rec.status).withOpacity(0.18)
                        : Colors.transparent;
                    final txtCol = rec != null
                        ? _statusCol(rec.status)
                        : Colors.black87;

                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedDateKey = key);
                          _showDaySheet(key, rec);
                        },
                        child: Container(
                          height: 36,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: bgCol,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? kPrimaryBlue
                                  : isToday
                                      ? kPrimaryBlue.withOpacity(0.5)
                                      : Colors.transparent,
                              width: isSelected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$day',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: rec != null || isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: txtCol,
                                ),
                              ),
                              if (rec != null)
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: _statusCol(rec.status),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(kSuccessGreen, 'Hadir'),
                const SizedBox(width: 12),
                _legendDot(kWarnAmber, 'Izin'),
                const SizedBox(width: 12),
                _legendDot(kDangerRed, 'Sakit'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _detailContent(AttendanceItem item, bool isPembimbing) {
    final revCol = item.reviewStatus == 'disetujui'
        ? kSuccessGreen
        : item.reviewStatus == 'perlu_revisi'
            ? kDangerRed
            : kWarnAmber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isPembimbing ? item.userName : item.attDate,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            Text(
              item.status.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: _statusCol(item.status),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${item.attDate}'
          '${item.companyName.isEmpty ? '' : ' • ${item.companyName}'}',
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _absenSlot(
                  label: 'MASUK',
                  color: kSuccessGreen,
                  timeText: item.formattedCheckIn,
                  photoUrl: item.checkInPhotoUrl,
                  viewerTitle: 'Masuk • ${item.userName} (${item.attDate})',
                  coordText: _fmtCoord(item.checkInLat, item.checkInLng),
                  emptyText: 'Tanpa foto',
                ),
              ),
              const VerticalDivider(width: 18, thickness: 1),
              Expanded(
                child: _absenSlot(
                  label: 'PULANG',
                  color: kPrimaryBlue,
                  timeText: item.formattedCheckOut,
                  photoUrl: item.checkOutPhotoUrl,
                  viewerTitle: 'Pulang • ${item.userName} (${item.attDate})',
                  coordText: _fmtCoord(item.checkOutLat, item.checkOutLng),
                  emptyText:
                      item.checkOutAt.isEmpty ? 'Belum pulang' : 'Tanpa foto',
                ),
              ),
            ],
          ),
        ),
        if (item.activityNote.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(item.activityNote, style: const TextStyle(fontSize: 12)),
        ],
        if (item.tags.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: item.tags
                .map(
                  (t) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: kAccentTeal.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '#$t',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: kAccentTeal,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        const SizedBox(height: 6),
        Text(
          'Verifikasi: ${item.reviewStatus.replaceAll('_', ' ')}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: revCol,
          ),
        ),
        if (item.reviewerNote.isNotEmpty)
          Text(
            'Catatan pembimbing: ${item.reviewerNote}',
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        if (isPembimbing) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _reviewDialog(item, 'perlu_revisi'),
                  child: const Text(
                    'Minta Revisi',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kSuccessGreen),
                  onPressed: () => _reviewDialog(item, 'disetujui'),
                  child: const Text('Setujui', style: TextStyle(fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _card(AttendanceItem item, bool isPembimbing) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: _detailContent(item, isPembimbing),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final today = SupabaseService.instance.todayString();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          p.isPembimbing ? 'Pantau Absensi' : 'Absen & Logbook',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: StreamBuilder<List<AttendanceItem>>(
        stream: SupabaseService.instance.streamAttendance(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data ?? [];

          if (p.isPembimbing) {
            final myName = p.nama.trim().toLowerCase();
            final myStudents = all
                .where(
                  (e) => e.supervisorName.trim().toLowerCase() == myName,
                )
                .toList();
            final filtered = _onlyToday
                ? myStudents.where((e) => e.attDate == today).toList()
                : myStudents;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Hari Ini'),
                      selected: _onlyToday,
                      onSelected: (_) => setState(() => _onlyToday = true),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Semua Riwayat'),
                      selected: !_onlyToday,
                      onSelected: (_) => setState(() => _onlyToday = false),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Belum ada absensi peserta dengan pembimbing "${p.nama}".',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  )
                else
                  ...filtered.map((item) => _card(item, true)),
              ],
            );
          }

          final mine = all.where((e) => e.userId == p.id).toList();
          final todayItem = mine.where((e) => e.attDate == today).isNotEmpty
              ? mine.firstWhere((e) => e.attDate == today)
              : null;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _todayCard(today, todayItem),
              const SizedBox(height: 14),
              const Text(
                'Kalender Logbook (ketuk tanggal untuk detail)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 6),
              _calendarCard(mine, today),
            ],
          );
        },
      ),
    );
  }
}