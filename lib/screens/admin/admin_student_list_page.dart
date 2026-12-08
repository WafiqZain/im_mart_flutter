import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:im_mart_new/models/admin_student.dart';
import 'package:im_mart_new/services/admin_student_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminStudentListPage extends StatefulWidget {
  const AdminStudentListPage({
    super.key,
    required this.status,
  });

  final String status;

  @override
  State<AdminStudentListPage> createState() => _AdminStudentListPageState();
}

class _AdminStudentListPageState extends State<AdminStudentListPage> {
  final _studentService = AdminStudentService();
  final _searchController = TextEditingController();

  List<AdminStudent> _students = const [];
  bool _loading = true;
  bool _showSearch = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _title => switch (widget.status) {
        'pending' => 'Pending Approvals',
        'approved' => 'Approved Students',
        'rejected' => 'Rejected Students',
        _ => 'Students',
      };

  Color get _statusColor => switch (widget.status) {
        'pending' => Colors.orange,
        'approved' => Colors.green,
        'rejected' => Colors.red,
        _ => AppTheme.adminPrimary,
      };

  IconData get _statusIcon => switch (widget.status) {
        'pending' => Icons.pending_actions,
        'approved' => Icons.check_circle,
        'rejected' => Icons.cancel,
        _ => Icons.person,
      };

  List<AdminStudent> get _filteredStudents {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _students;

    return _students.where((student) {
      return student.fullName.toLowerCase().contains(query) ||
          student.email.toLowerCase().contains(query) ||
          student.studentId.toLowerCase().contains(query) ||
          student.phoneNumber.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final students = await _studentService.loadStudents(widget.status);
      if (!mounted) return;
      setState(() => _students = students);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not load student registrations: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approve(AdminStudent student) async {
    final confirmed = await _showConfirmation(
      title: 'Approve Student',
      message:
          'Allow ${student.fullName} to sign in and use the IM Mart marketplace?',
      confirmLabel: 'APPROVE',
      confirmColor: Colors.green,
    );
    if (!confirmed) return;

    await _runAction(
      action: () => _studentService.approve(student.id),
      successMessage: '${student.fullName} has been approved.',
    );
  }

  Future<void> _reject(AdminStudent student, {bool revoke = false}) async {
    final reasonController = TextEditingController(
      text: revoke ? 'Marketplace access revoked by administrator.' : '',
    );

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(revoke ? 'Revoke Student Access' : 'Reject Registration'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                revoke
                    ? '${student.fullName} will no longer be allowed to sign in normally.'
                    : 'Reject the registration submitted by ${student.fullName}.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'Reason shown when the student attempts to sign in',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                reasonController.text.trim(),
              ),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text(revoke ? 'REVOKE ACCESS' : 'REJECT'),
            ),
          ],
        );
      },
    );

    reasonController.dispose();
    if (reason == null) return;

    await _runAction(
      action: () => _studentService.reject(student.id, reason: reason),
      successMessage: revoke
          ? '${student.fullName}\'s access has been revoked.'
          : '${student.fullName}\'s registration has been rejected.',
    );
  }

  Future<void> _returnToPending(AdminStudent student) async {
    final confirmed = await _showConfirmation(
      title: 'Return to Pending',
      message:
          'Move ${student.fullName} back to the pending approval list?',
      confirmLabel: 'RETURN TO PENDING',
      confirmColor: Colors.orange,
    );
    if (!confirmed) return;

    await _runAction(
      action: () => _studentService.returnToPending(student.id),
      successMessage: '${student.fullName} was returned to pending review.',
    );
  }

  Future<bool> _showConfirmation({
    required String title,
    required String message,
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor,
                  ),
                  child: Text(confirmLabel),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _runAction({
    required Future<void> Function() action,
    required String successMessage,
  }) async {
    _showLoadingDialog();
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      _showMessage(successMessage);
      await _loadStudents();
    } on Exception catch (error) {
      if (!mounted) return;
      Navigator.pop(context);
      _showMessage('Action failed: $error', isError: true);
    }
  }

  void _showLoadingDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final students = _filteredStudents;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        backgroundColor: _statusColor,
        actions: [
          IconButton(
            tooltip: 'Search',
            onPressed: () => setState(() => _showSearch = !_showSearch),
            icon: Icon(_showSearch ? Icons.close : Icons.search),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadStudents,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStudents,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_showSearch) ...[
              TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Search students',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 100),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildErrorView()
            else if (students.isEmpty)
              _buildEmptyView()
            else
              ...students.map(_buildStudentCard),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 72, color: Colors.red),
          const SizedBox(height: 16),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadStudents,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    final isSearching = _searchController.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Icon(_statusIcon, size: 80, color: _statusColor.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            isSearching ? 'No matching students' : 'No ${widget.status} students',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _statusColor.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.status == 'pending' && !isSearching
                ? 'Verified registrations awaiting review will appear here.'
                : 'Student registrations will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(AdminStudent student) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _statusColor.withOpacity(0.15),
                  child: Text(
                    student.initial,
                    style: TextStyle(
                      color: _statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.fullName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        student.studentId.isEmpty
                            ? student.email
                            : student.studentId,
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                _buildStatusBadge(student),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow(Icons.email, student.email),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.phone,
              student.phoneNumber.isEmpty ? 'No phone number' : student.phoneNumber,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              student.emailVerified ? Icons.verified : Icons.mark_email_unread,
              student.emailVerified
                  ? 'College email verified'
                  : 'College email not verified',
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.calendar_today,
              'Registered: ${_formatDate(student.createdAt)}',
            ),
            if (student.rejectionReason?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Reason: ${student.rejectionReason}',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _buildActions(student),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(AdminStudent student) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _statusColor.withOpacity(0.3)),
      ),
      child: Text(
        student.approvalStatus.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: _statusColor,
        ),
      ),
    );
  }

  Widget _buildActions(AdminStudent student) {
    if (widget.status == 'pending') {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _approve(student),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Approve'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _reject(student),
              icon: const Icon(Icons.close, size: 18),
              label: const Text('Reject'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            ),
          ),
        ],
      );
    }

    if (widget.status == 'approved') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _reject(student, revoke: true),
              icon: const Icon(Icons.block, size: 18),
              label: const Text('Revoke Access'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _buildWhatsAppButton(student)),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: student.emailVerified ? () => _approve(student) : null,
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Approve'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _returnToPending(student),
            icon: const Icon(Icons.history, size: 18),
            label: const Text('Pending'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: _buildWhatsAppButton(student, compact: true)),
      ],
    );
  }

  Widget _buildWhatsAppButton(
    AdminStudent student, {
    bool compact = false,
  }) {
    return ElevatedButton.icon(
      onPressed: student.phoneNumber.trim().isEmpty
          ? null
          : () => _showWhatsAppOptions(student),
      icon: const FaIcon(FontAwesomeIcons.whatsapp, size: 17),
      label: Text(compact ? 'WhatsApp' : 'Send WhatsApp'),
      style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day}/${local.month}/${local.year} '
        '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
  }

  void _showWhatsAppOptions(AdminStudent student) {
    final messages = <Map<String, String>>[];
    if (student.approvalStatus == 'approved') {
      messages.add({
        'label': 'Approval Notification',
        'message':
            'Dear ${student.fullName},\n\nYour IM Mart registration has been approved. You may now log in and use the marketplace.\n\nThank you.',
      });
    } else {
      messages.addAll([
        {
          'label': 'Incorrect Information',
          'message':
              'Dear ${student.fullName},\n\nYour IM Mart registration was rejected because the information provided could not be verified. Please contact the administrator if you need assistance.\n\nThank you.',
        },
        {
          'label': 'Duplicate Registration',
          'message':
              'Dear ${student.fullName},\n\nYour IM Mart registration was rejected because the student information appears to have been used previously. Please contact the administrator.\n\nThank you.',
        },
      ]);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    FaIcon(
                      FontAwesomeIcons.whatsapp,
                      color: Colors.green,
                      size: 28,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Select WhatsApp Message',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(student.fullName),
                const Divider(height: 24),
                ...messages.map(
                  (preset) => ListTile(
                    leading: const FaIcon(
                      FontAwesomeIcons.whatsapp,
                      color: Colors.green,
                      size: 20,
                    ),
                    title: Text(preset['label']!),
                    subtitle: Text(
                      preset['message']!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _launchWhatsApp(
                        student.phoneNumber,
                        preset['message']!,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _showCustomMessageDialog(student);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text('Write Custom Message'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCustomMessageDialog(AdminStudent student) {
    final controller = TextEditingController(
      text: 'Dear ${student.fullName},\n\n',
    );

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Custom WhatsApp Message'),
          content: TextField(
            controller: controller,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'Type your message here...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final message = controller.text.trim();
                Navigator.pop(dialogContext);
                if (message.isNotEmpty) {
                  _launchWhatsApp(student.phoneNumber, message);
                }
              },
              icon: const FaIcon(FontAwesomeIcons.whatsapp, size: 17),
              label: const Text('Send'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
          ],
        );
      },
    ).whenComplete(controller.dispose);
  }

  Future<void> _launchWhatsApp(String phoneNumber, String message) async {
    var formattedPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (formattedPhone.startsWith('0')) {
      formattedPhone = '60${formattedPhone.substring(1)}';
    } else if (!formattedPhone.startsWith('60')) {
      formattedPhone = '60$formattedPhone';
    }

    final uri = Uri.parse(
      'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        _showMessage('Could not open WhatsApp.', isError: true);
      }
    } on Exception {
      if (mounted) _showMessage('Could not open WhatsApp.', isError: true);
    }
  }
}
