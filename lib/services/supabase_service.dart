import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_models.dart';

class SupabaseService {
  SupabaseService._();
  static final instance = SupabaseService._();

  final SupabaseClient client = Supabase.instance.client;

  User? get currentUser => client.auth.currentUser;

  String todayString() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<UserProfile?> fetchMyProfile() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    final data =
        await client.from('profiles').select().eq('id', uid).maybeSingle();
    if (data == null) return null;
    return UserProfile.fromMap(data);
  }

  Future<void> updateMyCompany(String companyName) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await client
        .from('profiles')
        .update({'company_name': companyName.trim()}).eq('id', uid);
  }

  Future<void> updateMyProfileInfo({
    required String companyName,
    required String supervisorName,
  }) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await client.from('profiles').update({
      'company_name': companyName.trim(),
      'supervisor_name': supervisorName.trim(),
    }).eq('id', uid);

    await client.from('attendance').update({
      'supervisor_name': supervisorName.trim(),
    }).eq('user_id', uid);
  }

  Future<void> signIn(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> signUp({
    required String email,
    required String password,
    required String nama,
    required String nimAtauNis,
    required String companyName,
  }) =>
      client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'nama': nama.trim(),
          'nim_atau_nis': nimAtauNis.trim(),
          'company_name': companyName.trim(),
        },
      );

  Future<void> signOut() => client.auth.signOut();

  // ---- STORAGE UPLOAD ----
  Future<String> uploadAttendancePhoto({
    required File file,
    required String userId,
    required String prefix,
  }) async {
    final ext = file.path.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
    final path =
        '$userId/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$safeExt';

    await client.storage.from('attendance-photos').upload(
          path,
          file,
          fileOptions: FileOptions(
            upsert: false,
            contentType: safeExt == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );

    return client.storage.from('attendance-photos').getPublicUrl(path);
  }

  Future<String> uploadMemoPhoto({
    required File file,
    required String userId,
  }) async {
    final ext = file.path.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
    final path =
        '$userId/memo_${DateTime.now().millisecondsSinceEpoch}.$safeExt';

    await client.storage.from('memo-photos').upload(
          path,
          file,
          fileOptions: FileOptions(
            upsert: false,
            contentType: safeExt == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );

    return client.storage.from('memo-photos').getPublicUrl(path);
  }

  // ---- ATTENDANCE ----
  Stream<List<AttendanceItem>> streamAttendance() {
    return client
        .from('attendance')
        .stream(primaryKey: ['id'])
        .order('att_date', ascending: false)
        .map((rows) => rows.map((e) => AttendanceItem.fromMap(e)).toList());
  }

  Future<void> submitAttendance({
    required UserProfile profile,
    required String status,
    required String activityNote,
    required List<String> tags,
    required String issueStatus,
    double? checkInLat,
    double? checkInLng,
    String checkInPhotoUrl = '',
  }) async {
    await client.from('attendance').insert({
      'user_id': profile.id,
      'user_name': profile.nama,
      'company_name': profile.companyName,
      'supervisor_name': profile.supervisorName.trim(),
      'att_date': todayString(),
      'status': status,
      'activity_note': activityNote.trim(),
      'tags': tags,
      'issue_status': issueStatus,
      'review_status': 'menunggu',
      'check_in_lat': checkInLat,
      'check_in_lng': checkInLng,
      'check_in_photo_url': checkInPhotoUrl.trim(),
    });
  }

  Future<void> checkOutAttendance({
    required String attendanceId,
    required String activityNote,
    required List<String> tags,
    required String issueStatus,
    double? checkOutLat,
    double? checkOutLng,
    String checkOutPhotoUrl = '',
  }) async {
    await client.from('attendance').update({
      'check_out_at': DateTime.now().toUtc().toIso8601String(),
      'activity_note': activityNote.trim(),
      'tags': tags,
      'issue_status': issueStatus,
      'check_out_lat': checkOutLat,
      'check_out_lng': checkOutLng,
      'check_out_photo_url': checkOutPhotoUrl.trim(),
    }).eq('id', attendanceId);
  }

  Future<void> reviewAttendance({
    required String attendanceId,
    required String reviewStatus,
    required String reviewerNote,
  }) async {
    await client.from('attendance').update({
      'review_status': reviewStatus,
      'reviewer_note': reviewerNote.trim(),
    }).eq('id', attendanceId);
  }

  // ---- PEER EXPERIENCE MATCH / SOLUTIONS ----
  Stream<List<SolutionPost>> streamSolutionPosts() {
    return client
        .from('solution_posts')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map((e) => SolutionPost.fromMap(e)).toList());
  }

  Future<void> createSolutionPost({
    required UserProfile author,
    required String title,
    required String detail,
    required List<String> tags,
  }) async {
    await client.from('solution_posts').insert({
      'author_id': author.id,
      'author_name': author.nama,
      'company_name': author.companyName,
      'title': title.trim(),
      'detail': detail.trim(),
      'tags': tags,
      'status': 'terbuka',
    });
  }

  Future<void> markPostSolved(String postId) async {
    await client
        .from('solution_posts')
        .update({'status': 'selesai'}).eq('id', postId);
  }

  Future<void> deleteSolutionPost(String postId) async {
    await client.from('solution_posts').delete().eq('id', postId);
  }

  Stream<List<SolutionReply>> streamReplies(String postId) {
    return client
        .from('solution_replies')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map((e) => SolutionReply.fromMap(e)).toList());
  }

  Future<void> addReply({
    required String postId,
    required UserProfile author,
    required String content,
  }) async {
    await client.from('solution_replies').insert({
      'post_id': postId,
      'author_id': author.id,
      'author_name': author.nama,
      'company_name': author.companyName,
      'content': content.trim(),
    });
  }

  // ---- OCR MEMO NOTES ----
  Stream<List<MemoNote>> streamMemos() {
    return client
        .from('memo_notes')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map((e) => MemoNote.fromMap(e)).toList());
  }

  Future<void> saveMemo({
    required UserProfile owner,
    required String title,
    required String ocrText,
    required List<String> tags,
    String imageUrl = '',
  }) async {
    await client.from('memo_notes').insert({
      'owner_id': owner.id,
      'title': title.trim(),
      'ocr_text': ocrText.trim(),
      'image_url': imageUrl.trim(),
      'tags': tags,
    });
  }

  Future<void> deleteMemo(String memoId) async {
    await client.from('memo_notes').delete().eq('id', memoId);
  }
}