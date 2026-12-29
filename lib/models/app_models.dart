class UserProfile {
  final String id;
  final String nama;
  final String nimAtauNis;
  final String companyName;
  final String supervisorName;
  final String role; // 'peserta' | 'pembimbing'

  const UserProfile({
    required this.id,
    required this.nama,
    required this.nimAtauNis,
    required this.companyName,
    this.supervisorName = '',
    required this.role,
  });

  bool get isPembimbing => role == 'pembimbing';

  factory UserProfile.fromMap(Map m) => UserProfile(
        id: (m['id'] ?? '').toString(),
        nama: (m['nama'] ?? 'Peserta').toString(),
        nimAtauNis: (m['nim_atau_nis'] ?? '').toString(),
        companyName: (m['company_name'] ?? '').toString(),
        supervisorName: (m['supervisor_name'] ?? '').toString(),
        role: (m['role'] ?? 'peserta').toString(),
      );
}

class AttendanceItem {
  final String id;
  final String userId;
  final String userName;
  final String companyName;
  final String supervisorName;
  final String attDate;
  final String status; // hadir | izin | sakit
  final String checkInAt;
  final String checkOutAt;
  final double? checkInLat;
  final double? checkInLng;
  final String checkInPhotoUrl;
  final double? checkOutLat;
  final double? checkOutLng;
  final String checkOutPhotoUrl;
  final String activityNote;
  final List<String> tags;
  final String issueStatus; // selesai | kendala
  final String reviewStatus; // menunggu | disetujui | perlu_revisi
  final String reviewerNote;

  const AttendanceItem({
    required this.id,
    required this.userId,
    required this.userName,
    required this.companyName,
    this.supervisorName = '',
    required this.attDate,
    required this.status,
    required this.checkInAt,
    required this.checkOutAt,
    this.checkInLat,
    this.checkInLng,
    this.checkInPhotoUrl = '',
    this.checkOutLat,
    this.checkOutLng,
    this.checkOutPhotoUrl = '',
    required this.activityNote,
    required this.tags,
    required this.issueStatus,
    required this.reviewStatus,
    required this.reviewerNote,
  });

  String get formattedCheckIn => _fmtTime(checkInAt);
  String get formattedCheckOut => _fmtTime(checkOutAt);

  static String _fmtTime(String iso) {
    if (iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '-';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  factory AttendanceItem.fromMap(Map m) => AttendanceItem(
        id: (m['id'] ?? '').toString(),
        userId: (m['user_id'] ?? '').toString(),
        userName: (m['user_name'] ?? 'Peserta').toString(),
        companyName: (m['company_name'] ?? '').toString(),
        supervisorName: (m['supervisor_name'] ?? '').toString(),
        attDate: (m['att_date'] ?? '').toString(),
        status: (m['status'] ?? 'hadir').toString(),
        checkInAt: (m['check_in_at'] ?? '').toString(),
        checkOutAt: (m['check_out_at'] ?? '').toString(),
        checkInLat: _toDouble(m['check_in_lat']),
        checkInLng: _toDouble(m['check_in_lng']),
        checkInPhotoUrl: (m['check_in_photo_url'] ?? '').toString(),
        checkOutLat: _toDouble(m['check_out_lat']),
        checkOutLng: _toDouble(m['check_out_lng']),
        checkOutPhotoUrl: (m['check_out_photo_url'] ?? '').toString(),
        activityNote: (m['activity_note'] ?? '').toString(),
        tags: _toTags(m['tags']),
        issueStatus: (m['issue_status'] ?? 'selesai').toString(),
        reviewStatus: (m['review_status'] ?? 'menunggu').toString(),
        reviewerNote: (m['reviewer_note'] ?? '').toString(),
      );
}

class SolutionPost {
  final String id;
  final String authorId;
  final String authorName;
  final String companyName;
  final String title;
  final String detail;
  final List<String> tags;
  final String status; // terbuka | selesai

  const SolutionPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.companyName,
    required this.title,
    required this.detail,
    required this.tags,
    required this.status,
  });

  factory SolutionPost.fromMap(Map m) => SolutionPost(
        id: (m['id'] ?? '').toString(),
        authorId: (m['author_id'] ?? '').toString(),
        authorName: (m['author_name'] ?? 'Peserta').toString(),
        companyName: (m['company_name'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        detail: (m['detail'] ?? '').toString(),
        tags: _toTags(m['tags']),
        status: (m['status'] ?? 'terbuka').toString(),
      );
}

class SolutionReply {
  final String id;
  final String postId;
  final String authorId;
  final String authorName;
  final String companyName;
  final String content;

  const SolutionReply({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.companyName,
    required this.content,
  });

  factory SolutionReply.fromMap(Map m) => SolutionReply(
        id: (m['id'] ?? '').toString(),
        postId: (m['post_id'] ?? '').toString(),
        authorId: (m['author_id'] ?? '').toString(),
        authorName: (m['author_name'] ?? 'Peserta').toString(),
        companyName: (m['company_name'] ?? '').toString(),
        content: (m['content'] ?? '').toString(),
      );
}

class MemoNote {
  final String id;
  final String ownerId;
  final String title;
  final String ocrText;
  final String imageUrl;
  final List<String> tags;

  const MemoNote({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.ocrText,
    this.imageUrl = '',
    required this.tags,
  });

  factory MemoNote.fromMap(Map m) => MemoNote(
        id: (m['id'] ?? '').toString(),
        ownerId: (m['owner_id'] ?? '').toString(),
        title: (m['title'] ?? '').toString(),
        ocrText: (m['ocr_text'] ?? '').toString(),
        imageUrl: (m['image_url'] ?? '').toString(),
        tags: _toTags(m['tags']),
      );
}

double? _toDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

List<String> _toTags(dynamic raw) {
  if (raw is List) {
    return raw
        .map((e) => e.toString().trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return [];
}

List<String> parseTagInput(String raw) {
  return raw
      .split(',')
      .map((e) => e.trim().toLowerCase().replaceAll('#', ''))
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList();
}