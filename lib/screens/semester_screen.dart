
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/note_model.dart';
import '../services/notes_service.dart';

class SemesterScreen extends StatefulWidget {
  final String university;
  final int semester;

  const SemesterScreen({
    super.key,
    required this.university,
    required this.semester,
  });

  @override
  State<SemesterScreen> createState() => _SemesterScreenState();
}

class _SemesterScreenState extends State<SemesterScreen> {
  final NotesService service = NotesService();
  final TextEditingController searchController = TextEditingController();

  List<NoteModel> notes = [];

  bool loading = true;
  bool uploading = false;

  String? errorMessage;

  String get semesterLabel {
    final suffix = widget.semester == 1
        ? 'st'
        : widget.semester == 2
            ? 'nd'
            : widget.semester == 3
                ? 'rd'
                : 'th';

    return '${widget.semester}$suffix Semester';
  }

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Load notes from Supabase
  Future<void> loadNotes() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final result = await service.getNotes(
        university: widget.university,
        semester: widget.semester,
        search: searchController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        notes = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = e.toString();
      });
    }
  }

  // Upload a new note
  Future<void> uploadNote() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: NotesService.allowedExtensions,
      );

      if (file == null) return;

      if (!mounted) return;

      setState(() {
        uploading = true;
      });

      await service.uploadNote(
        university: widget.university,
        semester: widget.semester,
        file: file,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notes uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      await loadNotes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          uploading = false;
        });
      }
    }
  }

  // Open a note in the same browser tab
  Future<void> openNote(NoteModel note) async {
    try {
      final url = await service.getSignedUrl(note);

      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_self',
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open this file.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open file: $e'),
        ),
      );
    }
  }

  // Delete a note
  Future<void> deleteNote(NoteModel note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text(
          'Are you sure you want to delete "${note.fileName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await service.deleteNote(note);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note deleted successfully.'),
        ),
      );

      await loadNotes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
        ),
      );
    }
  }

  // Format file size
  String formatSize(int? bytes) {
    if (bytes == null) return 'Unknown size';

    if (bytes < 1024) {
      return '$bytes B';
    }

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // File icons
  IconData fileIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;

      case 'doc':
      case 'docx':
        return Icons.description_rounded;

      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;

      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.table_chart_rounded;

      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_rounded;

      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  // File icon colours
  Color fileColor(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return Colors.red;

      case 'doc':
      case 'docx':
        return Colors.blue;

      case 'ppt':
      case 'pptx':
        return Colors.orange;

      case 'xls':
      case 'xlsx':
      case 'csv':
        return Colors.green;

      case 'jpg':
      case 'jpeg':
      case 'png':
        return Colors.purple;

      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(semesterLabel),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: uploading ? null : uploadNote,
        icon: uploading
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.upload_file_rounded),
        label: Text(
          uploading ? 'Uploading...' : 'Upload Notes',
        ),
      ),

      body: RefreshIndicator(
        onRefresh: loadNotes,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),

          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.university,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '$semesterLabel Notes',
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Search field
                  TextField(
                    controller: searchController,
                    onChanged: (_) {
                      loadNotes();
                    },
                    decoration: InputDecoration(
                      hintText: 'Search notes by file name...',
                      prefixIcon: const Icon(Icons.search),

                      suffixIcon: IconButton(
                        onPressed: () {
                          searchController.clear();
                          loadNotes();
                        },
                        icon: const Icon(Icons.clear),
                      ),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),

                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Uploaded notes heading
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Uploaded Notes',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        '${notes.length} files',
                        style: const TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Loading indicator
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )

                  // Error message
                  else if (errorMessage != null)
                    Center(
                      child: Column(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 40,
                          ),

                          const SizedBox(height: 10),

                          Text(errorMessage!),

                          TextButton(
                            onPressed: loadNotes,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )

                  // Empty state
                  else if (notes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(35),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),

                      child: const Column(
                        children: [
                          Icon(
                            Icons.folder_open_rounded,
                            size: 55,
                            color: Colors.blueGrey,
                          ),

                          SizedBox(height: 14),

                          Text(
                            'No notes uploaded yet',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),

                          SizedBox(height: 6),

                          Text(
                            'Use Upload Notes to add your first file.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )

                  // Notes list
                  else
                    ...notes.map(
                      (note) => Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: const BorderSide(
                            color: Color(0xFFE9EDF5),
                          ),
                        ),

                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 9,
                          ),

                          leading: CircleAvatar(
                            backgroundColor: fileColor(note.fileType)
                                .withValues(alpha: 0.12),

                            child: Icon(
                              fileIcon(note.fileType),
                              color: fileColor(note.fileType),
                            ),
                          ),

                          title: Text(
                            note.fileName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),

                            child: Text(
                              '${note.fileType?.toUpperCase() ?? "FILE"}'
                              ' • ${formatSize(note.fileSize)}\n'
                              '${note.createdAt.toLocal().toString().substring(0, 16)}',
                            ),
                          ),

                          isThreeLine: true,

                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'open') {
                                openNote(note);
                              } else if (value == 'delete') {
                                deleteNote(note);
                              }
                            },

                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'open',
                                child: Row(
                                  children: [
                                    Icon(Icons.open_in_new),
                                    SizedBox(width: 10),
                                    Text('Open'),
                                  ],
                                ),
                              ),

                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 10),
                                    Text('Delete'),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          onTap: () {
                            openNote(note);
                          },
                        ),
                      ),
                    ),

                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
