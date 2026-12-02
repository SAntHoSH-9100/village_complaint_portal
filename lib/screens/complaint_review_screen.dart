import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/file_helper.dart';
import '../models/ai_complaint_result.dart';
import '../models/complaint_model.dart';
import '../services/ai_complaint_service.dart';
import '../services/complaint_repository.dart';
import '../services/evidence_service.dart';
import '../services/location_service.dart';
import '../services/translation_service.dart';
import '../widgets/priority_badge.dart';
import '../widgets/step_progress_bar.dart';

class ComplaintReviewScreen extends StatefulWidget {
  final String complaintText;
  final String language;

  const ComplaintReviewScreen({
    super.key,
    required this.complaintText,
    required this.language,
  });

  @override
  State<ComplaintReviewScreen> createState() => _ComplaintReviewScreenState();
}

class _ComplaintReviewScreenState extends State<ComplaintReviewScreen> {
  // STABLE CLIENT SUBMISSION UUID FOR RETRIES
  final String _clientSubmissionId = const Uuid().v4();

  // EDITABLE TEXT
  late String currentOriginalText;
  late TextEditingController _editController;
  bool isEditing = false;

  // TRANSLATION & AI
  int _requestToken = 0;
  bool isTranslating = true;
  String? translatedText;
  String? translationError;

  AIComplaintResult? aiResult;
  String selectedDepartment = 'General Administration';
  String priority = 'Medium';

  // LOCATION
  Position? currentPosition;
  bool locationAdded = false;
  String locationText = '';

  // PHOTO & VIDEO
  XFile? selectedPhoto;
  XFile? selectedVideo;

  bool get photoAdded => selectedPhoto != null;
  bool get videoAdded => selectedVideo != null;

  @override
  void initState() {
    super.initState();
    currentOriginalText = widget.complaintText.trim();
    _editController = TextEditingController(text: currentOriginalText);
    _translateAndAnalyze();
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  Future<void> _translateAndAnalyze() async {
    final currentToken = ++_requestToken;

    setState(() {
      isTranslating = true;
      translationError = null;
      translatedText = null;
      aiResult = null;
    });

    try {
      final translation = await TranslationService.translateToEnglish(
        text: currentOriginalText,
        sourceLanguage: widget.language,
      );

      if (!mounted || currentToken != _requestToken) return;

      final analysis = AIComplaintService.analyzeComplaint(translation);

      setState(() {
        translatedText = translation;
        aiResult = analysis;
        selectedDepartment = analysis.department;
        priority = analysis.priority;
        isTranslating = false;
      });
    } catch (e) {
      if (!mounted || currentToken != _requestToken) return;

      setState(() {
        isTranslating = false;
        translationError = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _startEditing() {
    setState(() {
      _editController.text = currentOriginalText;
      isEditing = true;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editController.text = currentOriginalText;
      isEditing = false;
    });
  }

  void _saveEditing() {
    final trimmed = _editController.text.trim();
    if (trimmed.isEmpty) {
      _showMessage('Complaint text cannot be empty.');
      return;
    }

    setState(() {
      currentOriginalText = trimmed;
      isEditing = false;
    });

    _translateAndAnalyze();
  }

  // LOCATION
  Future<void> _getLocation() async {
    _showMessage('Getting your location...');
    final position = await LocationService.getCurrentLocation();

    if (!mounted) return;

    if (position == null) {
      _showMessage(
        'Unable to get location. Please enable GPS and allow location permission.',
      );
      return;
    }

    setState(() {
      currentPosition = position;
      locationAdded = true;
      locationText =
          'Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)}';
    });

    _showMessage('Location successfully added.');
  }

  // PHOTO
  Future<void> _takePhoto() async {
    final photo = await EvidenceService.takePhoto();
    if (!mounted || photo == null) return;

    setState(() {
      selectedPhoto = photo;
    });
    _showMessage('Photo added successfully.');
  }

  Future<void> _choosePhoto() async {
    final photo = await EvidenceService.choosePhoto();
    if (!mounted || photo == null) return;

    setState(() {
      selectedPhoto = photo;
    });
    _showMessage('Photo selected successfully.');
  }

  // VIDEO
  Future<void> _recordVideo() async {
    final video = await EvidenceService.recordVideo();
    if (!mounted || video == null) return;

    setState(() {
      selectedVideo = video;
    });
    _showMessage('Video added successfully.');
  }

  Future<void> _chooseVideo() async {
    final video = await EvidenceService.chooseVideo();
    if (!mounted || video == null) return;

    setState(() {
      selectedVideo = video;
    });
    _showMessage('Video selected successfully.');
  }

  // PHOTO OPTIONS
  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Add Photo Evidence',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt, color: AppColors.primary),
                ),
                title: const Text(
                  'Take Photo',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Use your phone camera'),
                onTap: () {
                  Navigator.pop(context);
                  _takePhoto();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.photo_library,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Select an existing photo'),
                onTap: () {
                  Navigator.pop(context);
                  _choosePhoto();
                },
              ),
              if (photoAdded)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      selectedPhoto = null;
                    });
                  },
                ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // VIDEO OPTIONS
  void _showVideoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Add Video Evidence',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.videocam, color: Colors.red),
                ),
                title: const Text(
                  'Record Video',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Record up to 2 minutes'),
                onTap: () {
                  Navigator.pop(context);
                  _recordVideo();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.video_library,
                    color: AppColors.primary,
                  ),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('Select an existing video'),
                onTap: () {
                  Navigator.pop(context);
                  _chooseVideo();
                },
              ),
              if (videoAdded)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    'Remove Video',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      selectedVideo = null;
                    });
                  },
                ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // DEPARTMENT OVERRIDE OPTIONS
  void _showDepartmentOptions() {
    final departments = [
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

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Select Department',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navyDark,
                  ),
                ),
              ),
              ...departments.map((department) {
                final isSelected = department == selectedDepartment;
                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.account_balance,
                    color: isSelected ? Colors.green : AppColors.primary,
                  ),
                  title: Text(
                    department,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      selectedDepartment = department;
                    });
                    Navigator.pop(context);
                  },
                );
              }),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // SUBMIT
  Future<void> _submitComplaint() async {
    if (isEditing) {
      _showMessage('Please save or cancel your edits before submitting.');
      return;
    }

    if (isTranslating) {
      _showMessage('Please wait for translation to complete.');
      return;
    }

    if (translationError != null || translatedText == null) {
      _showMessage(
        'Translation is required before submission. Please tap Retry Translation.',
      );
      return;
    }

    final complaintId = 'VCP-${DateTime.now().millisecondsSinceEpoch}';

    final complaint = ComplaintModel(
      id: complaintId,
      clientSubmissionId: _clientSubmissionId,
      complaintText: currentOriginalText,
      translatedText: translatedText,
      language: widget.language,
      department: selectedDepartment,
      priority: priority,
      confidence: aiResult?.confidence ?? 70,
      reason: aiResult?.reason ?? 'Manual department selection',
      latitude: currentPosition?.latitude,
      longitude: currentPosition?.longitude,
      locationText: locationAdded ? locationText : null,
      photoName: selectedPhoto != null
          ? FileHelper.getFileName(selectedPhoto!)
          : null,
      photoPath: selectedPhoto?.path,
      videoName: selectedVideo != null
          ? FileHelper.getFileName(selectedVideo!)
          : null,
      videoPath: selectedVideo?.path,
      timestamp: DateTime.now(),
      status: 'Submitted',
    );

    ComplaintModel savedComplaint;
    try {
      savedComplaint = await ComplaintRepository.saveComplaint(
        complaint,
        photoFile: selectedPhoto,
        videoFile: selectedVideo,
      );
    } on ComplaintSyncException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
      return;
    } catch (e) {
      if (!mounted) return;
      _showMessage('Failed to save complaint: $e');
      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 70),
          title: const Text(
            'Complaint Submitted',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your complaint has been successfully recorded.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Complaint ID',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      savedComplaint.id,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.navyDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              _dialogInfo('Department', selectedDepartment),
              _dialogInfo('Priority', priority),
              _dialogInfo('Location', locationAdded ? 'Attached' : 'Not added'),
              _dialogInfo('Photo', photoAdded ? 'Attached' : 'Not added'),
              _dialogInfo('Video', videoAdded ? 'Attached' : 'Not added'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text(
                'DONE',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dialogInfo(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text('$title: ', style: const TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Review Complaint',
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StepProgressBar(currentStep: 2),
                  const SizedBox(height: 25),
                  const Text(
                    'Review Your Complaint',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check the information before submitting.',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 25),

                  // ORIGINAL COMPLAINT (WITH EDIT CONTROL)
                  _sectionTitle(Icons.language, 'Original Complaint'),
                  const SizedBox(height: 10),
                  _buildOriginalComplaintSection(),
                  const SizedBox(height: 25),

                  // ENGLISH TRANSLATION
                  _sectionTitle(Icons.translate, 'English Complaint'),
                  const SizedBox(height: 10),
                  _buildTranslationSection(),
                  const SizedBox(height: 25),

                  // AI ANALYSIS
                  _sectionTitle(Icons.auto_awesome, 'AI Analysis'),
                  const SizedBox(height: 10),
                  _buildAIAnalysisSection(),
                  const SizedBox(height: 25),

                  // LOCATION
                  _sectionTitle(Icons.location_on_outlined, 'Location'),
                  const SizedBox(height: 10),
                  _featureButton(
                    icon: locationAdded
                        ? Icons.check_circle
                        : Icons.my_location,
                    title: locationAdded
                        ? 'Location Added'
                        : 'Add Current Location',
                    subtitle: locationAdded
                        ? locationText
                        : 'Use your current GPS location',
                    color: locationAdded ? Colors.green : AppColors.primary,
                    onTap: _getLocation,
                  ),
                  const SizedBox(height: 25),

                  // PHOTO
                  _sectionTitle(Icons.camera_alt_outlined, 'Photo Evidence'),
                  const SizedBox(height: 10),
                  _featureButton(
                    icon: photoAdded
                        ? Icons.check_circle
                        : Icons.camera_alt_outlined,
                    title: photoAdded ? 'Photo Added' : 'Add Photo',
                    subtitle: photoAdded
                        ? 'Tap to view or replace photo'
                        : 'Optional evidence',
                    color: photoAdded ? Colors.green : AppColors.primary,
                    onTap: _showPhotoOptions,
                  ),

                  if (selectedPhoto != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(5),
                            child: Text(
                              'Photo Preview',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.navyDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: FileHelper.buildXImagePreview(
                              selectedPhoto!,
                              width: double.infinity,
                              height: 230,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 25),

                  // VIDEO
                  _sectionTitle(Icons.videocam_outlined, 'Video Evidence'),
                  const SizedBox(height: 10),
                  _featureButton(
                    icon: videoAdded
                        ? Icons.check_circle
                        : Icons.videocam_outlined,
                    title: videoAdded ? 'Video Added' : 'Add Video',
                    subtitle: videoAdded
                        ? 'Tap to view or replace video'
                        : 'Optional evidence',
                    color: videoAdded ? Colors.green : AppColors.primary,
                    onTap: _showVideoOptions,
                  ),

                  if (selectedVideo != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Video attached',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  FileHelper.getFileName(selectedVideo!),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 30),

                  // SUBMIT BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton.icon(
                      onPressed:
                          isEditing || isTranslating || translationError != null
                          ? null
                          : _submitComplaint,
                      icon: const Icon(Icons.send, color: Colors.white),
                      label: const Text(
                        'SUBMIT COMPLAINT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: Colors.grey.shade400,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOriginalComplaintSection() {
    if (isEditing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Editing (${widget.language}):',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Icon(Icons.edit_note, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _editController,
              maxLines: 4,
              autofocus: true,
              style: const TextStyle(fontSize: 15, height: 1.4),
              decoration: InputDecoration(
                hintText: 'Enter corrected complaint text...',
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _saveEditing,
                    icon: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: const Text(
                      'Save Changes',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: _cancelEditing,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.language}:',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              InkWell(
                onTap: _startEditing,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 16, color: AppColors.primary),
                      SizedBox(width: 4),
                      Text(
                        'Edit',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            currentOriginalText,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslationSection() {
    if (isEditing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text(
          'Editing original text... Tap "Save Changes" to update translation.',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
      );
    }

    if (isTranslating) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Column(
          children: [
            CircularProgressIndicator.adaptive(),
            SizedBox(height: 12),
            Text(
              'Translating complaint into English...',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (translationError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Translation Failed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              translationError!,
              style: TextStyle(color: Colors.red.shade800, fontSize: 13),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _translateAndAnalyze,
                icon: const Icon(Icons.refresh, color: Colors.red),
                label: const Text(
                  'Retry Translation',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return _textCard(
      'English Translation:',
      translatedText ?? currentOriginalText,
    );
  }

  Widget _buildAIAnalysisSection() {
    if (isEditing) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Text(
          'Editing original text... Tap "Save Changes" to re-evaluate AI categorization.',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
      );
    }

    if (isTranslating) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Waiting for translation before running AI analysis...',
                style: TextStyle(color: AppColors.primary, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    if (translationError != null || aiResult == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'AI Categorization Suspended',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'AI classification requires an English translation to run accurately. Please resolve the translation error above to activate AI categorization.',
              style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      );
    }

    return _buildAIAnalysis();
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.navyDark,
          ),
        ),
      ],
    );
  }

  Widget _textCard(String label, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(fontSize: 16, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildAIAnalysis() {
    final result = aiResult!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'AI Analysis',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Department',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 5),
          Text(
            '🏢 $selectedDepartment',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppColors.navyDark,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Priority',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 6),
          PriorityBadge(priority: priority),
          const SizedBox(height: 18),
          const Text(
            'AI Confidence',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 5),
          Text(
            '${result.confidence}%',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: result.confidence / 100,
            backgroundColor: Colors.white,
            color: Colors.green,
            minHeight: 7,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 15),
          Text(
            result.reason,
            style: const TextStyle(color: Color(0xFF607D8B), height: 1.4),
          ),
          const SizedBox(height: 15),
          OutlinedButton.icon(
            onPressed: _showDepartmentOptions,
            icon: const Icon(Icons.edit),
            label: const Text('Change Department'),
          ),
        ],
      ),
    );
  }

  Widget _featureButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
}
