import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/file_helper.dart';
import '../models/complaint_model.dart';
import '../services/complaint_repository.dart';
import '../services/evidence_service.dart';

class RaiseComplaintScreen extends StatefulWidget {
  const RaiseComplaintScreen({super.key});

  @override
  State<RaiseComplaintScreen> createState() => _RaiseComplaintScreenState();
}

class _RaiseComplaintScreenState extends State<RaiseComplaintScreen> {
  // STABLE CLIENT SUBMISSION UUID FOR RETRIES
  final String _submissionUuid = const Uuid().v4();

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _villageAreaController = TextEditingController();

  String _selectedSubject = 'Water Supply';
  String _selectedDepartment = 'Water Supply';
  bool _isSubmitting = false;

  XFile? _selectedPhoto;
  XFile? _selectedVideo;

  final List<Map<String, String>> _subjectDepartmentMap = const [
    {'subject': 'Water Supply', 'department': 'Water Supply'},
    {
      'subject': 'Roads and Transportation',
      'department': 'Roads & Transportation',
    },
    {'subject': 'Electricity', 'department': 'Electricity'},
    {'subject': 'Sanitation', 'department': 'Sanitation'},
    {'subject': 'Drainage', 'department': 'Drainage'},
    {'subject': 'Health', 'department': 'Health'},
    {'subject': 'Education', 'department': 'Education'},
    {'subject': 'Agriculture', 'department': 'Agriculture'},
    {'subject': 'Other', 'department': 'General Administration'},
  ];

  final List<String> _departments = const [
    'Water Supply',
    'Electricity',
    'Roads & Transportation',
    'Sanitation',
    'Drainage',
    'Health',
    'Education',
    'Agriculture',
    'General Administration',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _villageAreaController.dispose();
    super.dispose();
  }

  void _onSubjectChanged(String? newSubject) {
    if (newSubject == null) return;
    setState(() {
      _selectedSubject = newSubject;
      final match = _subjectDepartmentMap.firstWhere(
        (m) => m['subject'] == newSubject,
        orElse: () => {'department': 'General Administration'},
      );
      _selectedDepartment = match['department']!;
    });
  }

  Future<void> _pickPhoto() async {
    final photo = await EvidenceService.choosePhoto();
    if (!mounted || photo == null) return;
    setState(() {
      _selectedPhoto = photo;
    });
  }

  Future<void> _pickVideo() async {
    final video = await EvidenceService.chooseVideo();
    if (!mounted || video == null) return;
    setState(() {
      _selectedVideo = video;
    });
  }

  Future<void> _submitTextComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final name = _nameController.text.trim();
      final description = _descriptionController.text.trim();
      final villageArea = _villageAreaController.text.trim();

      final complaintId = 'VCP-${DateTime.now().millisecondsSinceEpoch}';

      final fullComplaintText = '$name: $description';

      final newComplaint = ComplaintModel(
        id: complaintId,
        clientSubmissionId: _submissionUuid,
        complaintText: fullComplaintText,
        translatedText: fullComplaintText,
        language: 'English',
        department: _selectedDepartment,
        priority: 'Medium',
        confidence: 90,
        reason: 'Text Form Submission ($_selectedSubject)',
        photoName: _selectedPhoto != null
            ? FileHelper.getFileName(_selectedPhoto!)
            : null,
        photoPath: _selectedPhoto?.path,
        videoName: _selectedVideo != null
            ? FileHelper.getFileName(_selectedVideo!)
            : null,
        videoPath: _selectedVideo?.path,
        timestamp: DateTime.now(),
        status: 'Submitted',
        complaintName: name,
        subject: _selectedSubject,
        villageArea: villageArea.isNotEmpty ? villageArea : null,
      );

      final savedModel = await ComplaintRepository.saveComplaint(
        newComplaint,
        photoFile: _selectedPhoto,
        videoFile: _selectedVideo,
      );

      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 60),
          title: const Text('Complaint Registered'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your grievance has been submitted successfully.'),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Reference ID',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      savedModel.id,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.navyDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(
                  context,
                  true,
                ); // Return to Complaints screen with refresh signal
              },
              child: const Text('VIEW IN COMPLAINTS'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save complaint: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Raise Grievance Form',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // BANNER
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.edit_document,
                                color: Colors.white,
                                size: 28,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Text Grievance Form',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Fill in details to register your grievance directly into local & remote records.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // FORM CARD
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // COMPLAINT NAME
                          const Text(
                            'Complaint Title / Name *',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter a complaint name/title.';
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText:
                                  'e.g. Broken Water Tap at Panchayat Corner',
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.all(14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // SUBJECT
                          const Text(
                            'Subject / Category *',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedSubject,
                                isExpanded: true,
                                items: _subjectDepartmentMap.map((map) {
                                  return DropdownMenuItem<String>(
                                    value: map['subject'],
                                    child: Text(map['subject']!),
                                  );
                                }).toList(),
                                onChanged: _onSubjectChanged,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // DEPARTMENT
                          const Text(
                            'Assigned Department',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedDepartment,
                                isExpanded: true,
                                items: _departments.map((dept) {
                                  return DropdownMenuItem<String>(
                                    value: dept,
                                    child: Text(dept),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedDepartment = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // DESCRIPTION
                          const Text(
                            'What Happened? (Description) *',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _descriptionController,
                            maxLines: 4,
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please describe your grievance.';
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText:
                                  'Provide details about location, time, and issue...',
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.all(14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // VILLAGE / AREA
                          const Text(
                            'Village / Area (Optional)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _villageAreaController,
                            decoration: InputDecoration(
                              hintText: 'e.g. Ward 4, Main Street',
                              filled: true,
                              fillColor: AppColors.background,
                              contentPadding: const EdgeInsets.all(14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // EVIDENCE PICKERS
                          const Text(
                            'Media Evidence (Optional)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickPhoto,
                                  icon: Icon(
                                    _selectedPhoto != null
                                        ? Icons.check_circle
                                        : Icons.camera_alt,
                                    color: _selectedPhoto != null
                                        ? Colors.green
                                        : AppColors.primary,
                                  ),
                                  label: Text(
                                    _selectedPhoto != null
                                        ? 'Photo Attached'
                                        : 'Add Photo',
                                    style: TextStyle(
                                      color: _selectedPhoto != null
                                          ? Colors.green
                                          : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickVideo,
                                  icon: Icon(
                                    _selectedVideo != null
                                        ? Icons.check_circle
                                        : Icons.videocam,
                                    color: _selectedVideo != null
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  label: Text(
                                    _selectedVideo != null
                                        ? 'Video Attached'
                                        : 'Add Video',
                                    style: TextStyle(
                                      color: _selectedVideo != null
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // SUBMIT BUTTON
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _isSubmitting
                                  ? null
                                  : _submitTextComplaint,
                              icon: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send, color: Colors.white),
                              label: Text(
                                _isSubmitting
                                    ? 'PROCESSING...'
                                    : 'SUBMIT GRIEVANCE',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
