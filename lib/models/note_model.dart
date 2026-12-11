
class NoteModel {
  final String id;
  final String userId;
  final String university;
  final int semester;
  final String title;
  final String fileName;
  final String? fileType;
  final int? fileSize;
  final String storagePath;
  final String? folderId;
  final DateTime createdAt;

  const NoteModel({
    required this.id,
    required this.userId,
    required this.university,
    required this.semester,
    required this.title,
    required this.fileName,
    this.fileType,
    this.fileSize,
    required this.storagePath,
    this.folderId,
    required this.createdAt,
  });

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      university: map['university'] as String,
      semester: (map['semester'] as num).toInt(),
      title: map['title'] as String,
      fileName: map['file_name'] as String,
      fileType: map['file_type'] as String?,
      fileSize: (map['file_size'] as num?)?.toInt(),
      storagePath: map['storage_path'] as String,
      folderId: map['folder_id']?.toString(),
      createdAt: DateTime.parse(map['created_at'].toString()),
    );
  }
}
