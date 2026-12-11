
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/note_model.dart';

class NotesService {
  final SupabaseClient _supabase = Supabase.instance.client;

  static const String bucket = 'notes-files';
  static const int maxFileSize = 50 * 1024 * 1024;

  String get _userId {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('Please sign in first.');
    }
    return user.id;
  }

  static const List<String> allowedExtensions = [
    'pdf', 'doc', 'docx', 'ppt', 'pptx',
    'xls', 'xlsx', 'csv', 'txt',
    'jpg', 'jpeg', 'png',
  ];

  String _contentType(String extension) {
    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'csv':
        return 'text/csv';
      case 'txt':
        return 'text/plain';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }

  String _safeFileName(String name) {
    return name.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
  }

  Future<NoteModel> uploadNote({
    required String university,
    required int semester,
    required PlatformFile file,
  }) async {
    final userId = _userId;

    final Uint8List bytes = await file.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('The selected file is empty.');
    }

    if (bytes.length > maxFileSize) {
      throw Exception('File size must not exceed 50 MB.');
    }

    final extension = (file.extension ?? '').toLowerCase();

    if (!allowedExtensions.contains(extension)) {
      throw Exception('This file format is not supported.');
    }

    final fileId = const Uuid().v4();
    final fileName = file.name;
    final safeName = _safeFileName(fileName);

    final storagePath =
        '$userId/${university.replaceAll(' ', '_')}/semester_$semester/${fileId}_$safeName';

    bool uploaded = false;

    try {
      await _supabase.storage.from(bucket).uploadBinary(
        storagePath,
        bytes,
        fileOptions: FileOptions(
          contentType: _contentType(extension),
          upsert: false,
        ),
      );

      uploaded = true;

      final response = await _supabase.from('notes').insert({
        'user_id': userId,
        'university': university,
        'semester': semester,
        'title': fileName,
        'file_name': fileName,
        'file_type': extension,
        'file_size': bytes.length,
        'storage_path': storagePath,
      }).select().single();

      return NoteModel.fromMap(response);
    } catch (e) {
      if (uploaded) {
        try {
          await _supabase.storage.from(bucket).remove([storagePath]);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<List<NoteModel>> getNotes({
    required String university,
    required int semester,
    String search = '',
  }) async {
    var query = _supabase
        .from('notes')
        .select()
        .eq('user_id', _userId)
        .eq('university', university)
        .eq('semester', semester);

    if (search.trim().isNotEmpty) {
      final term = search.trim().replaceAll(',', ' ');
      query = query.ilike('file_name', '%$term%');
    }

    final response = await query.order(
      'created_at',
      ascending: false,
    );

    return (response as List)
        .map((item) => NoteModel.fromMap(item))
        .toList();
  }

  Future<String> getSignedUrl(NoteModel note) async {
    if (note.userId != _userId) {
      throw Exception('You cannot access this file.');
    }

    return _supabase.storage
        .from(bucket)
        .createSignedUrl(note.storagePath, 300);
  }

  Future<void> deleteNote(NoteModel note) async {
    if (note.userId != _userId) {
      throw Exception('You cannot delete this file.');
    }

    await _supabase.storage
        .from(bucket)
        .remove([note.storagePath]);

    await _supabase
        .from('notes')
        .delete()
        .eq('id', note.id)
        .eq('user_id', _userId);
  }
}
