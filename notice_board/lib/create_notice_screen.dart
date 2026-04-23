import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'auth_provider.dart';
import 'notice_service.dart';
import 'notification_service.dart';

class CreateNoticeScreen extends StatefulWidget {
  const CreateNoticeScreen({super.key});

  @override
  State<CreateNoticeScreen> createState() => _CreateNoticeScreenState();
}

class _CreateNoticeScreenState extends State<CreateNoticeScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedCategory = 'General';
  String _selectedPriority = 'Low';
  bool _isLoading = false;
  File? _attachedFile;
  String? _attachedFileName;
  List<String> _selectedClasses = ['All Classes'];
  List<String> _selectedDivisions = ['All Divisions'];
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AppAuthProvider>(context, listen: false);
      if (auth.isTeacher) {
        setState(() {
          _selectedClasses = auth.primaryClass.isNotEmpty ? [auth.primaryClass] : ['All Classes'];
          _selectedDivisions = auth.primaryDivision.isNotEmpty ? [auth.primaryDivision] : ['All Divisions'];
        });
      }
    });
  }

  final List<String> _categories = [
    'General',
    'Exam',
    'Event',
    'Holiday',
    'Assignment',
    'Circular',
    'PTM',
    'Sports',
    'Other',
  ];

  final List<String> _priorities = ['Low', 'Medium', 'High'];

  final List<String> _classes = [
    'All Classes',
    'Class 1',
    'Class 2',
    'Class 3',
    'Class 4',
    'Class 5',
    'Class 6',
    'Class 7',
    'Class 8',
    'Class 9',
    'Class 10',
    'Class 11',
    'Class 12',
  ];

  final List<String> _divisions = [
    'All Divisions',
    'A',
    'B',
    'C',
    'D',
    'E',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _attachedFile = File(result.files.single.path!);
        _attachedFileName = result.files.single.name;
      });
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachedFile = null;
      _attachedFileName = null;
    });
  }

  void _showClassSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Target Classes',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Students of selected classes will see this notice',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              const Divider(height: 20),
              Expanded(
                child: ListView(
                  children: _classes.map((cls) {
                    final selected = _selectedClasses.contains(cls);
                    return CheckboxListTile(
                      title: Text(cls),
                      value: selected,
                      activeColor: Colors.indigo,
                      onChanged: (val) {
                        setModalState(() {
                          if (cls == 'All Classes') {
                            _selectedClasses = ['All Classes'];
                          } else {
                            _selectedClasses.remove('All Classes');
                            if (val == true) {
                              _selectedClasses.add(cls);
                            } else {
                              _selectedClasses.remove(cls);
                            }
                            if (_selectedClasses.isEmpty) {
                              _selectedClasses = ['All Classes'];
                            }
                          }
                        });
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child:
                      const Text('Done', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDivisionSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Target Divisions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Students of selected divisions will see this notice',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              const Divider(height: 20),
              Expanded(
                child: ListView(
                  children: _divisions.map((div) {
                    final selected = _selectedDivisions.contains(div);
                    return CheckboxListTile(
                      title: Text(div),
                      value: selected,
                      activeColor: Colors.indigo,
                      onChanged: (val) {
                        setModalState(() {
                          if (div == 'All Divisions') {
                            _selectedDivisions = ['All Divisions'];
                          } else {
                            _selectedDivisions.remove('All Divisions');
                            if (val == true) {
                              _selectedDivisions.add(div);
                            } else {
                              _selectedDivisions.remove(div);
                            }
                            if (_selectedDivisions.isEmpty) {
                              _selectedDivisions = ['All Divisions'];
                            }
                          }
                        });
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child:
                      const Text('Done', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _previewNotice() {
    if (_titleController.text.trim().isEmpty ||
        _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill title and content first')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text('Notice Preview',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo)),
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.indigo[50],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(_selectedCategory,
                        style: const TextStyle(
                            color: Colors.indigo, fontSize: 12)),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Class: ${_selectedClasses.join(', ')}',
                      style: const TextStyle(color: Colors.green, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Div: ${_selectedDivisions.join(', ')}',
                      style: const TextStyle(color: Colors.orange, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(_titleController.text.trim(),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: Colors.grey),
                  SizedBox(width: 4),
                  Text('Today',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const Divider(height: 24),
              Text(_contentController.text.trim(),
                  style: const TextStyle(fontSize: 15, height: 1.6)),
              if (_attachedFileName != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.indigo[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_file, color: Colors.indigo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_attachedFileName!,
                            style: const TextStyle(color: Colors.indigo),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _createNotice();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Looks Good — Publish',
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Edit Further'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createNotice() async {
    if (_titleController.text.trim().isEmpty ||
        _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final auth = Provider.of<AppAuthProvider>(context, listen: false);
    final service = NoticeService();

    String? attachmentUrl;
    String? attachmentType;
    String? attachmentName;

    if (_attachedFile != null && _attachedFileName != null) {
      final result =
          await service.uploadAttachment(_attachedFile!, _attachedFileName!);
      if (result != null) {
        attachmentUrl = result['url'];
        attachmentType = result['type'];
        attachmentName = result['name'];
      }
    }

    final success = await service.createNotice(
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      category: _selectedCategory,
      createdByUid: auth.user?.uid ?? '',
      createdByEmail: auth.user?.email ?? '',
      createdByName: auth.displayName ?? '',
      attachmentUrl: attachmentUrl,
      attachmentType: attachmentType,
      attachmentName: attachmentName,
      priority: _selectedPriority,
      targetClasses: _selectedClasses,
      targetDivisions: _selectedDivisions,
      expiresAt: _expiryDate,
    );

    setState(() => _isLoading = false);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notice created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to create notice. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Notice'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Title', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'Enter notice title',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Category',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  isExpanded: true,
                  items: _categories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCategory = val);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Priority',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: _priorities.map((priority) {
                final isSelected = _selectedPriority == priority;
                Color chipColor;
                if (priority == 'High') {
                  chipColor = Colors.red;
                } else if (priority == 'Medium') {
                  chipColor = Colors.orange;
                } else {
                  chipColor = Colors.green;
                }
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(priority),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedPriority = priority);
                      }
                    },
                    selectedColor: chipColor,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                    side: BorderSide(
                      color: isSelected ? chipColor : Colors.grey[300]!,
                    ),
                    showCheckmark: false,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text('Expiry Date (optional)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) setState(() => _expiryDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(children: [
                  const Icon(Icons.calendar_today_outlined, color: Colors.indigo),
                  const SizedBox(width: 8),
                  Text(
                    _expiryDate == null
                        ? 'No expiry (stays forever)'
                        : 'Expires: ${DateFormat('MMM dd, yyyy').format(_expiryDate!)}',
                    style: TextStyle(
                      fontSize: 15,
                      color: _expiryDate == null ? Colors.grey : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const Spacer(),
                  if (_expiryDate != null)
                    GestureDetector(
                      onTap: () => setState(() => _expiryDate = null),
                      child: const Icon(Icons.close, size: 18, color: Colors.red),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Target Classes',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Consumer<AppAuthProvider>(builder: (context, auth, _) {
              final isTeacher = auth.isTeacher;
              return GestureDetector(
                onTap: isTeacher ? null : _showClassSelector,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isTeacher ? Theme.of(context).disabledColor.withOpacity(0.1) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.class_outlined, color: isTeacher ? Colors.grey : Colors.indigo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedClasses.join(', '),
                         style: TextStyle(fontSize: 15, color: isTeacher ? Colors.grey[700] : Colors.black),
                        ),
                      ),
                      if (!isTeacher) const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text('Target Divisions',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Consumer<AppAuthProvider>(builder: (context, auth, _) {
              final isTeacher = auth.isTeacher;
              return GestureDetector(
                onTap: isTeacher ? null : _showDivisionSelector,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isTeacher ? Theme.of(context).disabledColor.withOpacity(0.1) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.door_front_door_outlined, color: isTeacher ? Colors.grey : Colors.indigo),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedDivisions.join(', '),
                          style: TextStyle(fontSize: 15, color: isTeacher ? Colors.grey[700] : Colors.black),
                        ),
                      ),
                      if (!isTeacher) const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text('Content',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Enter notice content',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Attachment (optional)',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (_attachedFileName == null)
              GestureDetector(
                onTap: _pickFile,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.indigo.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.attach_file, color: Colors.indigo),
                      SizedBox(width: 8),
                      Text('Attach Image or PDF',
                          style: TextStyle(color: Colors.indigo)),
                    ],
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.indigo[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, color: Colors.indigo),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_attachedFileName!,
                          style: const TextStyle(color: Colors.indigo),
                          overflow: TextOverflow.ellipsis),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: _removeAttachment,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _previewNotice,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.indigo),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Preview',
                        style: TextStyle(color: Colors.indigo, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createNotice,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Publish',
                            style:
                                TextStyle(fontSize: 16, color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
