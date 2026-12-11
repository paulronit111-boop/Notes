
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/note_model.dart';
import '../models/folder_model.dart';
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
  List<FolderModel> folders = [];

  FolderModel? selectedFolder;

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
    loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // LOAD FOLDERS AND NOTES
  // --------------------------------------------------

  Future<void> loadData() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final folderResult = await service.getFolders(
        university: widget.university,
        semester: widget.semester,
      );

      final noteResult = await service.getNotes(
        university: widget.university,
        semester: widget.semester,
        search: searchController.text.trim(),
        folderId: selectedFolder?.id,
        rootOnly: selectedFolder == null,
      );

      if (!mounted) return;

      setState(() {
        folders = folderResult;
        notes = noteResult;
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

  // --------------------------------------------------
  // CREATE FOLDER
  // --------------------------------------------------

  Future<void> createFolder() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create New Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Folder name',
            hintText: 'Enter folder name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            Navigator.pop(dialogContext, value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || name.trim().isEmpty) return;

    try {
      await service.createFolder(
        university: widget.university,
        semester: widget.semester,
        name: name,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Folder created successfully.')),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to create folder: $e')),
      );
    }
  }

  // --------------------------------------------------
  // RENAME FOLDER
  // --------------------------------------------------

  Future<void> renameFolder(FolderModel folder) async {
    final controller = TextEditingController(text: folder.name);

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'New folder name',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            Navigator.pop(dialogContext, value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || name.trim().isEmpty) return;

    try {
      await service.renameFolder(
        folderId: folder.id,
        newName: name,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Folder renamed successfully.')),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rename failed: $e')),
      );
    }
  }

  // --------------------------------------------------
  // DELETE FOLDER
  // --------------------------------------------------

  Future<void> deleteFolder(FolderModel folder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Folder?'),
        content: Text(
          'Are you sure you want to delete "${folder.name}"?\n\n'
          'The notes inside this folder will be kept in the semester root.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await service.deleteFolder(folder.id);

      if (!mounted) return;

      if (selectedFolder?.id == folder.id) {
        selectedFolder = null;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Folder deleted. Its notes were kept.'),
        ),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Folder deletion failed: $e')),
      );
    }
  }

  // --------------------------------------------------
  // OPEN FOLDER
  // --------------------------------------------------

  Future<void> openFolder(FolderModel folder) async {
    setState(() {
      selectedFolder = folder;
      searchController.clear();
    });

    await loadData();
  }

  Future<void> goToRoot() async {
    setState(() {
      selectedFolder = null;
      searchController.clear();
    });

    await loadData();
  }

  // --------------------------------------------------
  // UPLOAD NOTE
  // --------------------------------------------------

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
        folderId: selectedFolder?.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selectedFolder == null
                ? 'Note uploaded successfully!'
                : 'Note uploaded to ${selectedFolder!.name}.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          uploading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // OPEN NOTE
  // --------------------------------------------------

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
        SnackBar(content: Text('Unable to open file: $e')),
      );
    }
  }

  // --------------------------------------------------
  // DELETE NOTE
  // --------------------------------------------------

  Future<void> deleteNote(NoteModel note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Note?'),
        content: Text(
          'Are you sure you want to delete "${note.fileName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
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
        const SnackBar(content: Text('Note deleted successfully.')),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  // --------------------------------------------------
  // MOVE NOTE
  // --------------------------------------------------

  Future<void> moveNote(NoteModel note) async {
    final destinations = <MapEntry<String, String>>[
      const MapEntry('root', 'Semester Root'),
      ...folders.map(
        (folder) => MapEntry(folder.id, folder.name),
      ),
    ];

    String selectedDestination = note.folderId ?? 'root';

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Move Note'),
          content: SizedBox(
            width: 350,
            child: DropdownButtonFormField<String>(
              initialValue: selectedDestination,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Choose destination',
                border: OutlineInputBorder(),
              ),
              items: destinations.map((destination) {
                return DropdownMenuItem<String>(
                  value: destination.key,
                  child: Text(
                    destination.value,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setDialogState(() {
                    selectedDestination = value;
                  });
                }
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, selectedDestination);
              },
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    final newFolderId = result == 'root' ? null : result;

    if (newFolderId == note.folderId) return;

    try {
      await service.moveNote(
        note: note,
        destinationFolderId: newFolderId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note moved successfully.')),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to move note: $e')),
      );
    }
  }

  // --------------------------------------------------
  // FILE INFORMATION
  // --------------------------------------------------

  String formatSize(int? bytes) {
    if (bytes == null) return 'Unknown size';
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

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

  // --------------------------------------------------
  // FOLDER CARD
  // --------------------------------------------------

  Widget folderCard(FolderModel folder) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE9EDF5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFF3D6),
          child: Icon(
            Icons.folder_rounded,
            color: Colors.orange,
            size: 27,
          ),
        ),
        title: Text(
          folder.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Folder'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'rename') {
              renameFolder(folder);
            } else if (value == 'delete') {
              deleteFolder(folder);
            } else if (value == 'open') {
              openFolder(folder);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'open',
              child: Row(
                children: [
                  Icon(Icons.folder_open),
                  SizedBox(width: 10),
                  Text('Open'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'rename',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined),
                  SizedBox(width: 10),
                  Text('Rename'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 10),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
        onTap: () => openFolder(folder),
      ),
    );
  }

  // --------------------------------------------------
  // NOTE CARD
  // --------------------------------------------------

  Widget noteCard(NoteModel note) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFFE9EDF5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 9,
        ),
        leading: CircleAvatar(
          backgroundColor: fileColor(note.fileType).withValues(alpha: 0.12),
          child: Icon(
            fileIcon(note.fileType),
            color: fileColor(note.fileType),
          ),
        ),
        title: Text(
          note.fileName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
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
            } else if (value == 'move') {
              moveNote(note);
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
              value: 'move',
              child: Row(
                children: [
                  Icon(Icons.drive_file_move_outline),
                  SizedBox(width: 10),
                  Text('Move to folder'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.red),
                  SizedBox(width: 10),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
        onTap: () => openNote(note),
      ),
    );
  }

  // --------------------------------------------------
  // BUILD SCREEN
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          selectedFolder == null
              ? semesterLabel
              : selectedFolder!.name,
        ),
        leading: selectedFolder != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: goToRoot,
              )
            : null,
        actions: [
          IconButton(
            tooltip: 'Create folder',
            onPressed: createFolder,
            icon: const Icon(Icons.create_new_folder_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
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
        label: Text(uploading ? 'Uploading...' : 'Upload Notes'),
      ),

      body: RefreshIndicator(
        onRefresh: loadData,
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
                    selectedFolder == null
                        ? '$semesterLabel Notes'
                        : '$semesterLabel / ${selectedFolder!.name}',
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 22),

                  // Search
                  TextField(
                    controller: searchController,
                    onChanged: (_) => loadData(),
                    decoration: InputDecoration(
                      hintText: 'Search notes by file name...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: () {
                          searchController.clear();
                          loadData();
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

                  const SizedBox(height: 25),

                  if (loading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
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
                            onPressed: loadData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    // Folders appear at semester root.
                    if (selectedFolder == null) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Folders',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${folders.length} folders',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      if (folders.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: const Color(0xFFE9EDF5),
                            ),
                          ),
                          child: const Text(
                            'No folders yet. Tap the folder icon above to create one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      else
                        ...folders.map(folderCard),

                      const SizedBox(height: 25),
                    ],

                    // Notes heading
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          selectedFolder == null
                              ? 'Notes in Semester Root'
                              : 'Notes in ${selectedFolder!.name}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${notes.length} files',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    if (notes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(35),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.folder_open_rounded,
                              size: 55,
                              color: Colors.blueGrey,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No notes found',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              selectedFolder == null
                                  ? 'Upload a note or create a folder to get started.'
                                  : 'Upload a note into this folder.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    else
                      ...notes.map(noteCard),
                  ],

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
