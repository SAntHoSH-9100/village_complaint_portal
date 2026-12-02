import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/assignment_info.dart';
import '../models/complaint_model.dart';
import '../models/public_complaint_summary.dart';
import '../models/status_event.dart';
import '../services/assignment_service.dart';
import '../services/auth_service.dart';
import '../services/complaint_repository.dart';
import '../services/storage_service.dart';
import '../services/timeline_service.dart';
import '../widgets/priority_badge.dart';
import '../widgets/status_timeline.dart';
import 'raise_complaint_screen.dart';

class ComplaintHistoryScreen extends StatefulWidget {
  final int initialTabIndex;

  const ComplaintHistoryScreen({super.key, this.initialTabIndex = 0});

  @override
  State<ComplaintHistoryScreen> createState() => _ComplaintHistoryScreenState();
}

class _ComplaintHistoryScreenState extends State<ComplaintHistoryScreen> {
  // TAB 1: MY COMPLAINTS STATE
  List<ComplaintModel> _myComplaints = [];
  List<ComplaintModel> _filteredMyComplaints = [];
  bool _isLoadingMy = true;
  String? _errorMy;

  String _searchQueryMy = '';
  String _selectedDeptMy = 'All';

  // TAB 2: VILLAGE COMPLAINTS STATE
  List<PublicComplaintSummary> _villageComplaints = [];
  bool _isLoadingVillage = true;
  String? _errorVillage;

  final List<String> _departmentFilters = const [
    'All',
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
  void initState() {
    super.initState();
    _loadMyComplaints();
    _loadVillageComplaints();
  }

  Future<void> _loadMyComplaints() async {
    setState(() {
      _isLoadingMy = true;
      _errorMy = null;
    });

    try {
      final list = await ComplaintRepository.getMyComplaints();
      if (!mounted) return;

      setState(() {
        _myComplaints = list;
        _isLoadingMy = false;
      });
      _applyMyFilter();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingMy = false;
        _errorMy = 'Failed to load your complaints. Please try again.';
      });
    }
  }

  Future<void> _loadVillageComplaints() async {
    setState(() {
      _isLoadingVillage = true;
      _errorVillage = null;
    });

    try {
      final list = await ComplaintRepository.getVillageComplaints();
      if (!mounted) return;

      setState(() {
        _villageComplaints = list;
        _isLoadingVillage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingVillage = false;
        _errorVillage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _applyMyFilter() {
    setState(() {
      _filteredMyComplaints = _myComplaints.where((c) {
        final matchesSearch =
            _searchQueryMy.isEmpty ||
            c.id.toLowerCase().contains(_searchQueryMy.toLowerCase()) ||
            c.complaintText.toLowerCase().contains(
              _searchQueryMy.toLowerCase(),
            ) ||
            c.department.toLowerCase().contains(_searchQueryMy.toLowerCase());

        final matchesDept =
            _selectedDeptMy == 'All' || c.department == _selectedDeptMy;

        return matchesSearch && matchesDept;
      }).toList();
    });
  }

  Future<void> _retrySync(ComplaintModel complaint) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attempting sync with Supabase...')),
      );
      await ComplaintRepository.retrySyncComplaint(complaint);
      await _loadMyComplaints();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _navigateToRaiseComplaint() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const RaiseComplaintScreen()),
    );

    if (result == true && mounted) {
      _loadMyComplaints();
    }
  }

  void _showComplaintDetails(ComplaintModel complaint) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.9,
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
                      Text(
                        complaint.id,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navyDark,
                        ),
                      ),
                      PriorityBadge(priority: complaint.priority),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Divider(),
                  const SizedBox(height: 12),
                  _detailRow('Department', complaint.department),
                  _detailRow('Status', complaint.status),
                  _detailRow('Submitted On', _formatDate(complaint.timestamp)),
                  if (AuthService.isInitialized &&
                      AuthService.currentUser != null)
                    _buildCitizenAssignmentRow(complaint.id),
                  _detailRow('Language', complaint.language),
                  if (complaint.locationText != null)
                    _detailRow('Location', complaint.locationText!),
                  if (complaint.photoName != null ||
                      (complaint.photoPath != null &&
                          complaint.photoPath!.isNotEmpty))
                    _buildPhotoDetailWidget(complaint),
                  if (complaint.videoName != null ||
                      (complaint.videoPath != null &&
                          complaint.videoPath!.isNotEmpty))
                    _buildVideoDetailWidget(complaint),
                  if (AuthService.isInitialized &&
                      AuthService.currentUser != null) ...[
                    const SizedBox(height: 16),
                    _buildCitizenTimelineWidget(complaint.id),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Original Complaint (${complaint.language})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      complaint.complaintText,
                      style: const TextStyle(fontSize: 15, height: 1.4),
                    ),
                  ),
                  if (complaint.translatedText != complaint.complaintText) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'English Translation',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.navyDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        complaint.translatedText,
                        style: const TextStyle(fontSize: 15, height: 1.4),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'CLOSE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPublicSummaryDetails(PublicComplaintSummary item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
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
                      Text(
                        item.publicReference,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navyDark,
                        ),
                      ),
                      PriorityBadge(priority: item.priority),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Divider(),
                  const SizedBox(height: 12),
                  _detailRow('Department', item.department),
                  _detailRow('Status', item.status),
                  _detailRow('Published On', _formatDate(item.publishedAt)),
                  const SizedBox(height: 18),
                  const Text(
                    'Public Complaint Summary',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.navyDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      item.summary,
                      style: const TextStyle(fontSize: 15, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'CLOSE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCitizenAssignmentRow(String referenceCode) {
    return FutureBuilder<AssignmentInfo?>(
      future: AssignmentService.fetchByReference(referenceCode),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final assignment = snapshot.data;
        if (assignment == null) {
          return const SizedBox.shrink();
        }

        final deptText =
            (assignment.officerDepartment != null &&
                assignment.officerDepartment!.isNotEmpty)
            ? ' (${assignment.officerDepartment})'
            : '';

        return _detailRow('Handled by', '${assignment.officerName}$deptText');
      },
    );
  }

  Widget _buildCitizenTimelineWidget(String referenceCode) {
    return StatefulBuilder(
      builder: (context, setTimelineState) {
        return FutureBuilder<List<StatusEvent>>(
          future: TimelineService.fetchByReference(referenceCode),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                padding: const EdgeInsets.all(12),
                child: const Center(
                  child: CircularProgressIndicator.adaptive(),
                ),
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
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Could not load status timeline.',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setTimelineState(() {}),
                      child: const Text('RETRY'),
                    ),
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
      },
    );
  }

  Widget _buildPhotoDetailWidget(ComplaintModel complaint) {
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
                          'Photo evidence ($photoName)',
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
                                'Unable to load photo ($photoName)',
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

  Widget _buildVideoDetailWidget(ComplaintModel complaint) {
    final videoName = complaint.videoName ?? 'Video Evidence';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 120,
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
                      fontSize: 14,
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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
                fontSize: 14,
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
      initialIndex: widget.initialTabIndex,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Village Complaints',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () {
                _loadMyComplaints();
                _loadVillageComplaints();
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: [
              Tab(icon: Icon(Icons.person, size: 20), text: 'My Complaints'),
              Tab(
                icon: Icon(Icons.groups, size: 20),
                text: 'All Village Complaints',
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _navigateToRaiseComplaint,
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.edit_note, color: Colors.white),
          label: const Text(
            'Raise Complaint',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: TabBarView(
                children: [
                  _buildMyComplaintsTab(),
                  _buildVillageComplaintsTab(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // TAB 1: MY COMPLAINTS
  Widget _buildMyComplaintsTab() {
    final currentUser = AuthService.currentUser;

    return RefreshIndicator(
      onRefresh: _loadMyComplaints,
      child: Column(
        children: [
          if (currentUser == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.amber.shade100,
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.amber.shade900,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Signed out. Showing local device records. Sign in to sync personal complaints.',
                      style: TextStyle(
                        color: Colors.amber.shade900,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // SEARCH & FILTER
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  onChanged: (val) {
                    _searchQueryMy = val;
                    _applyMyFilter();
                  },
                  decoration: InputDecoration(
                    hintText: 'Search my complaints by ID or text...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                    ),
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _departmentFilters.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final dept = _departmentFilters[index];
                      final isSelected = dept == _selectedDeptMy;
                      return ChoiceChip(
                        label: Text(
                          dept,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.navyDark,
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
                            _selectedDeptMy = dept;
                          });
                          _applyMyFilter();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // LIST BODY
          Expanded(child: _buildMyListContent()),
        ],
      ),
    );
  }

  Widget _buildMyListContent() {
    if (_isLoadingMy) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (_errorMy != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 50, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMy!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadMyComplaints,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredMyComplaints.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _myComplaints.isEmpty ? Icons.inbox : Icons.search_off,
                size: 55,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 14),
              Text(
                _myComplaints.isEmpty
                    ? 'No personal complaints found'
                    : 'No complaints match filter',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _myComplaints.isEmpty
                    ? 'Tap "Raise Complaint" or use voice input on Home to file a grievance.'
                    : 'Try clearing your search query or department filter.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredMyComplaints.length,
      itemBuilder: (context, index) {
        final item = _filteredMyComplaints[index];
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
                            item.id,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _syncBadge(item.syncStatus),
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
                    item.complaintText,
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
                          const Icon(
                            Icons.language,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.language,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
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
                            _formatDate(item.timestamp),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      if (item.syncStatus == 'pending' ||
                          item.syncStatus == 'failed')
                        IconButton(
                          icon: const Icon(
                            Icons.sync,
                            color: Colors.orange,
                            size: 20,
                          ),
                          tooltip: 'Retry Sync',
                          onPressed: () => _retrySync(item),
                        )
                      else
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

  Widget _syncBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'synced':
        bg = Colors.green.shade50;
        fg = Colors.green.shade800;
        label = '☁️ Synced';
        break;
      case 'pending':
        bg = Colors.orange.shade50;
        fg = Colors.orange.shade800;
        label = '⏳ Sync Pending';
        break;
      case 'failed':
        bg = Colors.red.shade50;
        fg = Colors.red.shade800;
        label = '⚠️ Sync Failed';
        break;
      default:
        bg = Colors.grey.shade100;
        fg = Colors.grey.shade800;
        label = '📱 Local Only';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  // TAB 2: ALL VILLAGE COMPLAINTS
  Widget _buildVillageComplaintsTab() {
    return RefreshIndicator(
      onRefresh: _loadVillageComplaints,
      child: _buildVillageListContent(),
    );
  }

  Widget _buildVillageListContent() {
    if (_isLoadingVillage) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (_errorVillage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 55,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'Community Complaint Feed',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  _errorVillage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _loadVillageComplaints,
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text(
                  'Retry Community Feed',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_villageComplaints.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox, size: 55, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              const Text(
                'No community complaints posted yet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Grievances approved for public view will be listed here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _villageComplaints.length,
      itemBuilder: (context, index) {
        final item = _villageComplaints[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 1,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showPublicSummaryDetails(item),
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
                          const Icon(
                            Icons.access_time,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(item.publishedAt),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Public Summary',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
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
}
