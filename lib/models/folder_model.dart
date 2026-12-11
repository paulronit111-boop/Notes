
class FolderModel {
  final String id;
  final String userId;
  final String university;
  final int semester;
  final String name;
  final DateTime createdAt;

  const FolderModel({
    required this.id,
    required this.userId,
    required this.university,
    required this.semester,
    required this.name,
    required this.createdAt,
  });

  factory FolderModel.fromMap(Map<String, dynamic> map) {
    return FolderModel(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      university: map['university'] as String,
      semester: (map['semester'] as num).toInt(),
      name: map['name'] as String,
      createdAt: DateTime.parse(map['created_at'].toString()),
    );
  }
}
