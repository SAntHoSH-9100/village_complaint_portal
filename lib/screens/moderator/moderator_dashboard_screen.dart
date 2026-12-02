import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/assignment_info.dart';
import '../../models/moderator_complaint.dart';
import '../../models/officer.dart';
import '../../models/public_complaint_summary.dart';
import '../../models/status_event.dart';
import '../../models/summary_link.dart';
import '../../services/assignment_service.dart';
import '../../services/auth_service.dart';
import '../../services/moderator_service.dart';
import '../../services/storage_service.dart';
import '../../services/timeline_service.dart';
import '../../utils/pii_helper.dart';
import '../../widgets/priority_badge.dart';
import '../../widgets/status_timeline.dart';

class ModeratorDashboardScreen extends StatefulWidget {
  const ModeratorDashboardScreen({super.key});

  @override
  State<ModeratorDashboardScreen> createState() =>
      _ModeratorDashboardScreenState();
}

class _ModeratorDashboardScreenState extends State<ModeratorDashboardScreen> {
  // TAB 1: COMPLAINTS STATE
  List<ModeratorComplaint> _allComplaints = [];
  List<ModeratorComplaint> _filteredComplaints = [];
  bool _isLoadingComplaints = true;
  String? _errorComplaints;
  String _selectedStatusFilter = 'All';

  // TAB 2: PUBLISHED STATE
  List<PublicComplaintSummary> _publishedSummaries = [];
  bool _isLoadingPublished = true;
  String? _errorPublished;

  // SUMMARY LINKS STATE
  List<SummaryLink> _summaryLinks = [];

  final List<String> _statusFilters = const [
    'All',
    'Submitted',
    'In Progress',
    'Resolved',
    'Rejected',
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

  final List<String> _priorities = const ['Low', 'Medium', 'High'];

  final List<String> _statuses = const [
    'Submitted',
    'In Progress',
    'Resolved',
    'Rejected',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadComplaints(),
      _loadPublishedSummaries(),
      _loadSummaryLinks(),
    ]);
  }

  Future<void> _loadSummaryLinks() async {
    try {
      final links = await ModeratorService.fetchSummaryLinks();
      if (!mounted) return;
      setState(() {
        _summaryLinks = links;
      });
    } catch (e) {
      debugPrint('Error loading summary links: $e');
    }
  }

  Future<void> _loadComplaints() async {
    setState(() {
      _isLoadingComplaints = true;
      _errorComplaints = null;
    });

    try {
      final list = await ModeratorService.fetchAllComplaints();
      if (!mounted) return;

      setState(() {
        _allComplaints = list;
        _isLoadingComplaints = false;
      });
      _applyStatusFilter();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingComplaints = false;
        _errorComplaints = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _loadPublishedSummaries() async {
    setState(() {
      _isLoadingPublished = true;
      _errorPublished = null;
    });

    try {
      final list = await ModeratorService.fetchPublishedSummaries();
      if (!mounted) return;

      setState(() {
        _publishedSummaries = list;
        _isLoadingPublished = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingPublished = false;
        _errorPublished = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _applyStatusFilter() {
    setState(() {
      if (_selectedStatusFilter == 'All') {
        _filteredComplaints = _allComplaints;
      } else {
        _filteredComplaints = _allComplaints
            .where((c) => c.status == _selectedStatusFilter)
            .toList();
      }
    });
  }

  SummaryLink? _getLinkForComplaint(String complaintId) {
    try {
      return _summaryLinks.firstWhere(
        (link) => link.complaintId == complaintId,
      );
    } catch (_) {
      return null;
    }
  }

  SummaryLink? _getLinkForPublicId(String publicId) {
    try {
      return _summaryLinks.firstWhere((link) => link.publicId == publicId);
    } catch (_) {
      return null;
    }
  }

  String _sanitizeDept(String val) {
    return _departments.contains(val) ? val : 'General Administration';
  }

  String _sanitizePriority(String val) {
    return _priorities.contains(val) ? val : 'Medium';
  }

  String _sanitizeStatus(String val) {
    return _statuses.contains(val) ? val : 'Submitted';
  }

  Future<void> _updateComplaintStatus(
    ModeratorComplaint complaint,
    String newStatus,
  ) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Updating complaint status...')),
      );
      await ModeratorService.setStatus(
        complaintId: complaint.id,
        status: newStatus,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  void _showComplaintDetails(ModeratorComplaint complaint) {
    String pendingStatus = _sanitizeStatus(complaint.status);
    final linkedSummary = _getLinkForComplaint(complaint.id);

    final displayRef =
        (complaint.referenceCode != null && complaint.referenceCode!.isNotEmpty)
        ? complaint.referenceCode!
        : (complaint.complaintNumber != null
              ? 'VCP-${complaint.complaintNumber}'
              : complaint.id);

    Future<List<StatusEvent>>? timelineFuture =
        (AuthService.isInitialized && AuthService.currentUser != null)
        ? TimelineService.fetchByComplaintId(complaint.id)
        : null;

    Future<AssignmentInfo?>? assignmentFuture =
        (AuthService.isInitialized && AuthService.currentUser != null)
        ? AssignmentService.fetchByReference(displayRef)
        : null;

    Future<List<Officer>>? officersFuture =
        (AuthService.isInitialized && AuthService.currentUser != null)
        ? AssignmentService.listOfficers()
        : null;

    String? selectedOfficerId;
    final noteController = TextEditingController();
    bool isAssigning = false;
    bool isSavingStatus = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final hasPhoto =
                (complaint.photoName != null &&
                    complaint.photoName!.isNotEmpty) ||
                (complaint.photoPath != null &&
                    complaint.photoPath!.isNotEmpty);
            final hasVideo =
                (complaint.videoName != null &&
                    complaint.videoName!.isNotEmpty) ||
                (complaint.videoPath != null &&
                    complaint.videoPath!.isNotEmpty);

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.8,
              maxChildSize: 0.92,
              builder: (context, scrollController) {
                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayRef,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navyDark,
                                ),
                              ),
                              if (linkedSummary != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Published as ${linkedSummary.publicReference}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          PriorityBadge(priority: complaint.priority),
                        ],
                      ),
                      const SizedBox(height: 15),
                      const Divider(),
                      const SizedBox(height: 12),
                      _detailRow('Department', complaint.department),
                      if (complaint.subject != null)
                        _detailRow('Subject', complaint.subject!),
                      _detailRow('Current Status', complaint.status),
                      if (complaint.villageArea != null)
                        _detailRow('Village Area', complaint.villageArea!),
                      if (complaint.locationText != null)
                        _detailRow('Location Text', complaint.locationText!),
                      _detailRow(
                        'Submitted On',
                        _formatDate(complaint.createdAt),
                      ),
                      const SizedBox(height: 16),

                      if (hasPhoto || hasVideo) ...[
                        const Text(
                          'Evidence',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.navyDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (hasPhoto) _buildPhotoDetailWidget(complaint),
                        if (hasVideo) _buildVideoDetailWidget(complaint),
                        const SizedBox(height: 16),
                      ],

                      if (AuthService.isInitialized &&
                          AuthService.currentUser != null) ...[
                        _buildModeratorTimelineWidget(timelineFuture, () {
                          setModalState(() {
                            timelineFuture = TimelineService.fetchByComplaintId(
                              complaint.id,
                            );
                          });
                        }),
                        const SizedBox(height: 16),
                        _buildOfficerAssignmentWidget(
                          complaint: complaint,
                          displayRef: displayRef,
                          assignmentFuture: assignmentFuture,
                          officersFuture: officersFuture,
                          selectedOfficerId: selectedOfficerId,
                          noteController: noteController,
                          isAssigning: isAssigning,
                          onOfficerSelected: (val) {
                            setModalState(() {
                              selectedOfficerId = val;
                            });
                          },
                          onAssignPressed: (selectedOfficer) async {
                            final messenger = ScaffoldMessenger.of(context);
                            setModalState(() {
                              isAssigning = true;
                            });
                            try {
                              await AssignmentService.assign(
                                complaintId: complaint.id,
                                officerId: selectedOfficer.userId,
                                note: noteController.text,
                              );
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Complaint assigned to ${selectedOfficer.displayName}',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              setModalState(() {
                                isAssigning = false;
                                selectedOfficerId = null;
                                noteController.clear();
                                assignmentFuture =
                                    AssignmentService.fetchByReference(
                                      displayRef,
                                    );
                              });
                            } on AssignmentException catch (e) {
                              if (!mounted) return;
                              setModalState(() {
                                isAssigning = false;
                              });
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(e.message),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              setModalState(() {
                                isAssigning = false;
                              });
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to assign complaint: $e',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // STATUS OVERRIDE CONTROL
                      const Text(
                        'Update Complaint Status',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: pendingStatus,
                                  isExpanded: true,
                                  items: _statuses.map((s) {
                                    return DropdownMenuItem<String>(
                                      value: s,
                                      child: Text(s),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setModalState(() {
                                        pendingStatus = val;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: isSavingStatus
                                ? null
                                : () async {
                                    setModalState(() {
                                      isSavingStatus = true;
                                    });
                                    await _updateComplaintStatus(
                                      complaint,
                                      pendingStatus,
                                    );
                                    if (!mounted) return;
                                    setModalState(() {
                                      isSavingStatus = false;
                                      timelineFuture =
                                          TimelineService.fetchByComplaintId(
                                            complaint.id,
                                          );
                                    });
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: isSavingStatus
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Save status',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        'Original Text',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          complaint.originalText,
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                      ),

                      const SizedBox(height: 14),
                      const Text(
                        'English Translation',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          complaint.translatedText,
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // ACTION BUTTONS
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showPublishDialog(
                              complaint,
                              linkedSummary: linkedSummary,
                            );
                          },
                          icon: const Icon(Icons.public, color: Colors.white),
                          label: Text(
                            linkedSummary != null
                                ? 'Update public summary'
                                : 'Publish public summary',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showPublishDialog(
    ModeratorComplaint complaint, {
    SummaryLink? linkedSummary,
  }) {
    final isEditing = linkedSummary != null;

    // Prefill summary text ONLY if editing an existing linked summary
    final summaryController = TextEditingController(
      text: linkedSummary != null ? linkedSummary.summary : '',
    );

    String selectedDept = _sanitizeDept(
      linkedSummary?.department ?? complaint.department,
    );
    String selectedPriority = _sanitizePriority(
      linkedSummary?.priority ?? complaint.priority,
    );
    String selectedStatus = _sanitizeStatus(
      linkedSummary?.status ?? complaint.status,
    );

    bool isPublishing = false;
    String? validationError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Row(
                children: [
                  const Icon(Icons.public, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    isEditing
                        ? 'Update Public Summary'
                        : 'Publish Public Summary',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // PRIVACY NOTICE
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Text(
                        'Write a short summary. Do not include names, phone numbers, email addresses, house numbers or exact addresses.',
                        style: TextStyle(
                          color: Colors.amber.shade900,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SUMMARY FIELD
                    const Text(
                      'Public Summary (10 - 500 characters) *',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: summaryController,
                      maxLength: 500,
                      maxLines: 4,
                      onChanged: (_) {
                        if (validationError != null) {
                          setDialogState(() {
                            validationError = null;
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText:
                            'Enter sanitized public summary of the grievance...',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    if (validationError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        validationError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // DEPARTMENT DROPDOWN
                    const Text(
                      'Department',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedDept,
                          isExpanded: true,
                          items: _departments.map((d) {
                            return DropdownMenuItem<String>(
                              value: d,
                              child: Text(d),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                selectedDept = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // PRIORITY & STATUS
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Priority',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedPriority,
                                    isExpanded: true,
                                    items: _priorities.map((p) {
                                      return DropdownMenuItem<String>(
                                        value: p,
                                        child: Text(p),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setDialogState(() {
                                          selectedPriority = val;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedStatus,
                                    isExpanded: true,
                                    items: _statuses.map((s) {
                                      return DropdownMenuItem<String>(
                                        value: s,
                                        child: Text(s),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setDialogState(() {
                                          selectedStatus = val;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isPublishing ? null : () => Navigator.pop(context),
                  child: const Text('CANCEL'),
                ),
                ElevatedButton(
                  onPressed: isPublishing
                      ? null
                      : () async {
                          final summaryText = summaryController.text.trim();

                          if (summaryText.length < 10) {
                            setDialogState(() {
                              validationError =
                                  'Summary must be at least 10 characters long.';
                            });
                            return;
                          }

                          if (containsPii(summaryText)) {
                            setDialogState(() {
                              validationError =
                                  'Summary contains potential personal information (email or phone number). Please remove personal details before publishing.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isPublishing = true;
                            validationError = null;
                          });

                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);

                          try {
                            final pubRef =
                                await ModeratorService.publishSummary(
                                  complaintId: complaint.id,
                                  department: selectedDept,
                                  priority: selectedPriority,
                                  status: selectedStatus,
                                  summary: summaryText,
                                );

                            if (!mounted) return;
                            navigator.pop(); // Close dialog

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEditing
                                      ? 'Updated $pubRef'
                                      : 'Published summary successfully! Reference: $pubRef',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );

                            _loadData();
                          } catch (e) {
                            setDialogState(() {
                              isPublishing = false;
                              validationError = e.toString().replaceAll(
                                'Exception: ',
                                '',
                              );
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: isPublishing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEditing ? 'UPDATE' : 'PUBLISH',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editPublishedSummary(PublicComplaintSummary summary, SummaryLink link) {
    ModeratorComplaint complaint;
    try {
      complaint = _allComplaints.firstWhere((c) => c.id == link.complaintId);
    } catch (_) {
      complaint = ModeratorComplaint(
        id: link.complaintId,
        originalText: summary.summary,
        translatedText: summary.summary,
        languageCode: 'English',
        department: link.department,
        priority: link.priority,
        status: link.status,
        createdAt: summary.publishedAt,
      );
    }

    _showPublishDialog(complaint, linkedSummary: link);
  }

  Future<void> _unpublishSummary(PublicComplaintSummary summary) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Unpublish Summary?'),
          content: Text(
            'Are you sure you want to remove summary ${summary.publicReference} from the public feed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'UNPUBLISH',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      messenger.showSnackBar(
        const SnackBar(content: Text('Unpublishing summary...')),
      );
      await ModeratorService.unpublish(summary.publicId);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Summary unpublished successfully.'),
          backgroundColor: Colors.green,
        ),
      );
      _loadData();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildOfficerAssignmentWidget({
    required ModeratorComplaint complaint,
    required String displayRef,
    required Future<AssignmentInfo?>? assignmentFuture,
    required Future<List<Officer>>? officersFuture,
    required String? selectedOfficerId,
    required TextEditingController noteController,
    required bool isAssigning,
    required ValueChanged<String?> onOfficerSelected,
    required Function(Officer) onAssignPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Assigned Officer',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.navyDark,
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<AssignmentInfo?>(
            future: assignmentFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }

              final assignment = snapshot.data;
              if (assignment != null) {
                final deptText =
                    (assignment.officerDepartment != null &&
                        assignment.officerDepartment!.isNotEmpty)
                    ? ' (${assignment.officerDepartment})'
                    : '';
                final assignedDate = _formatDate(assignment.assignedOn);

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Currently Assigned: ${assignment.officerName}$deptText',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Assigned on $assignedDate',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'No officer assigned yet.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              );
            },
          ),
          FutureBuilder<List<Officer>>(
            future: officersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8.0),
                    child: CircularProgressIndicator.adaptive(),
                  ),
                );
              }

              if (snapshot.hasError) {
                final errText = snapshot.error.toString();
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    errText.replaceAll('Exception: ', ''),
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                );
              }

              final officers = snapshot.data ?? [];
              if (officers.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'No active officers found to assign.',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              Officer? selectedOfficer;
              if (selectedOfficerId != null) {
                try {
                  selectedOfficer = officers.firstWhere(
                    (o) => o.userId == selectedOfficerId,
                  );
                } catch (_) {}
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedOfficerId,
                        hint: const Text('Select an officer...'),
                        isExpanded: true,
                        items: officers.map((officer) {
                          final deptLabel =
                              (officer.department != null &&
                                  officer.department!.isNotEmpty)
                              ? ' (${officer.department})'
                              : '';
                          return DropdownMenuItem<String>(
                            value: officer.userId,
                            child: Text('${officer.displayName}$deptLabel'),
                          );
                        }).toList(),
                        onChanged: onOfficerSelected,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteController,
                    maxLength: 500,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Assignment note (optional, max 500 chars)...',
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.all(10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: (selectedOfficer == null || isAssigning)
                          ? null
                          : () => onAssignPressed(selectedOfficer!),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isAssigning
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Assign Officer',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModeratorTimelineWidget(
    Future<List<StatusEvent>>? future,
    VoidCallback onRetry,
  ) {
    if (future == null) return const SizedBox.shrink();

    return FutureBuilder<List<StatusEvent>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(12),
            child: const Center(child: CircularProgressIndicator.adaptive()),
          );
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Could not load status timeline.',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
                TextButton(onPressed: onRetry, child: const Text('RETRY')),
              ],
            ),
          );
        }

        final events = snapshot.data ?? [];
        if (events.isEmpty) {
          return const SizedBox.shrink();
        }

        return StatusTimeline(events: events);
      },
    );
  }

  Widget _buildPhotoDetailWidget(ModeratorComplaint complaint) {
    final photoName = complaint.photoName ?? 'Photo Evidence';
    final photoPath = complaint.photoPath;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _detailRow('Photo Evidence', photoName),
        if (photoPath != null && photoPath.isNotEmpty) ...[
          const SizedBox(height: 8),
          FutureBuilder<String?>(
            future: StorageService.createSignedUrl(photoPath, seconds: 300),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator.adaptive(),
                  ),
                );
              }

              final signedUrl = snapshot.data;
              if (snapshot.hasError || signedUrl == null || signedUrl.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Could not load photo ($photoName)',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16),
                            ),
                            child: Image.network(
                              signedUrl,
                              fit: BoxFit.contain,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    photoName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('CLOSE'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    signedUrl,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 220,
                        width: double.infinity,
                        color: Colors.grey.shade100,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.broken_image_outlined,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Could not load photo ($photoName)',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildVideoDetailWidget(ModeratorComplaint complaint) {
    final videoName = complaint.videoName ?? 'Video Evidence';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 110,
            child: Text(
              'Video Evidence',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    videoName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                if (complaint.videoPath != null &&
                    complaint.videoPath!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Video attached (playback not available yet)',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Moderator Dashboard',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh All',
              onPressed: _loadData,
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: [
              Tab(icon: Icon(Icons.inbox, size: 20), text: 'Complaints'),
              Tab(icon: Icon(Icons.public, size: 20), text: 'Published'),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: TabBarView(
                children: [_buildComplaintsTab(), _buildPublishedTab()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // TAB 1: COMPLAINTS
  Widget _buildComplaintsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: Column(
        children: [
          // STATUS FILTER CHIPS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: Colors.white,
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _statusFilters.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final status = _statusFilters[index];
                  final isSelected = status == _selectedStatusFilter;
                  return ChoiceChip(
                    label: Text(
                      status,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.navyDark,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.background,
                    onSelected: (_) {
                      setState(() {
                        _selectedStatusFilter = status;
                      });
                      _applyStatusFilter();
                    },
                  );
                },
              ),
            ),
          ),

          Expanded(child: _buildComplaintsListContent()),
        ],
      ),
    );
  }

  Widget _buildComplaintsListContent() {
    if (_isLoadingComplaints) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (_errorComplaints != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 50, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorComplaints!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredComplaints.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_outlined, size: 55, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              const Text(
                'No complaints match filter',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredComplaints.length,
      itemBuilder: (context, index) {
        final item = _filteredComplaints[index];
        final displayRef =
            (item.referenceCode != null && item.referenceCode!.isNotEmpty)
            ? item.referenceCode!
            : (item.complaintNumber != null
                  ? 'VCP-${item.complaintNumber}'
                  : item.id);

        final linked = _getLinkForComplaint(item.id);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 1,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showComplaintDetails(item),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            displayRef,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                          if (linked != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Published',
                                style: TextStyle(
                                  color: Colors.green.shade800,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      PriorityBadge(priority: item.priority),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '🏢 ${item.department}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.translatedText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey.shade700, height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _statusBgColor(item.status),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.status,
                              style: TextStyle(
                                color: _statusFgColor(item.status),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.access_time,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(item.createdAt),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.chevron_right, color: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Color _statusBgColor(String status) {
    switch (status) {
      case 'Resolved':
        return Colors.green.shade50;
      case 'In Progress':
        return Colors.blue.shade50;
      case 'Rejected':
        return Colors.red.shade50;
      default:
        return Colors.orange.shade50;
    }
  }

  Color _statusFgColor(String status) {
    switch (status) {
      case 'Resolved':
        return Colors.green.shade800;
      case 'In Progress':
        return Colors.blue.shade800;
      case 'Rejected':
        return Colors.red.shade800;
      default:
        return Colors.orange.shade800;
    }
  }

  // TAB 2: PUBLISHED
  Widget _buildPublishedTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: _buildPublishedListContent(),
    );
  }

  Widget _buildPublishedListContent() {
    if (_isLoadingPublished) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (_errorPublished != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 50, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorPublished!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_publishedSummaries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.public_off, size: 55, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              const Text(
                'No published summaries found',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _publishedSummaries.length,
      itemBuilder: (context, index) {
        final item = _publishedSummaries[index];
        final linked = _getLinkForPublicId(item.publicId);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item.publicReference,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 15,
                      ),
                    ),
                    PriorityBadge(priority: item.priority),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '🏢 ${item.department}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.summary,
                  style: TextStyle(color: Colors.grey.shade800, height: 1.3),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDate(item.publishedAt),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    Row(
                      children: [
                        if (linked != null) ...[
                          OutlinedButton.icon(
                            onPressed: () =>
                                _editPublishedSummary(item, linked),
                            icon: const Icon(
                              Icons.edit,
                              color: AppColors.primary,
                              size: 16,
                            ),
                            label: const Text(
                              'Edit',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        OutlinedButton.icon(
                          onPressed: () => _unpublishSummary(item),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 16,
                          ),
                          label: const Text(
                            'Unpublish',
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
