import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'login_screen.dart';

class LeaveRequestScreen extends StatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  _LeaveRequestScreenState createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends State<LeaveRequestScreen> {
  List<dynamic> _leaveRequests = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  final _reasonController = TextEditingController();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLeaveRequests();
  }

  Future<String?> _getToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  DateTime? parseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadLeaveRequests() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final token = await _getToken();
      if (token == null) {
        _logout();
        return;
      }

      final res = await http.get(
        Uri.parse('http://10.0.2.2:3000/api/leaves'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (res.statusCode != 200) throw Exception("ไม่สามารถโหลดคำขอลาได้");

      final data = jsonDecode(res.body);

      final mapped = (data as List).map((l) {
        DateTime? startDate;
        DateTime? endDate;

        if (l['shiftAssignment'] != null) {
          startDate = parseDate(l['shiftAssignment']['startTime']);
          endDate = parseDate(l['shiftAssignment']['endTime']);
        }

        startDate ??= parseDate(l['requestedAt']);
        endDate ??= parseDate(l['requestedAt']);

        return {...l, 'startDate': startDate, 'endDate': endDate};
      }).toList();

      setState(() {
        _leaveRequests = mapped;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _submitLeaveRequest({int? assignedShiftId}) async {
    final reason = _reasonController.text.trim();
    final startDate = _startDateController.text.trim();
    final endDate = _endDateController.text.trim();

    if (reason.isEmpty || startDate.isEmpty || endDate.isEmpty) {
      setState(() {
        _error = "กรุณากรอกวันที่เริ่ม วันที่สิ้นสุด และเหตุผล";
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final token = await _getToken();
      if (token == null) {
        _logout();
        return;
      }

      int? shiftAssignmentId = assignedShiftId;

      // Fetch my schedule
      final scheduleRes = await http.get(
        Uri.parse(
          'http://10.0.2.2:3000/api/shifts/my-schedule?startDate=$startDate&endDate=$endDate',
        ),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (scheduleRes.statusCode != 200) throw Exception("ไม่สามารถโหลดเวรได้");

      final schedule = jsonDecode(scheduleRes.body) as List;

      if (schedule.isNotEmpty && shiftAssignmentId == null) {
        final start = parseDate(startDate);

        final matchedShift = schedule.cast<Map<String, dynamic>>().firstWhere((
          shift,
        ) {
          final shiftDate = parseDate(shift['date']);
          return shiftDate != null &&
              start != null &&
              shiftDate.year == start.year &&
              shiftDate.month == start.month &&
              shiftDate.day == start.day;
        }, orElse: () => {});

        shiftAssignmentId = matchedShift.isNotEmpty ? matchedShift['id'] : null;
      }

      // Build request body
      final body = {
        'reason': reason,
        if (shiftAssignmentId != null) 'shiftAssignmentId': shiftAssignmentId,
      };

      final res = await http.post(
        Uri.parse('http://10.0.2.2:3000/api/leaves'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (res.statusCode != 201) {
        final data = jsonDecode(res.body);
        throw Exception(data['error'] ?? "สร้างคำขอลาไม่สำเร็จ");
      }

      _reasonController.clear();
      _startDateController.clear();
      _endDateController.clear();

      Navigator.pop(context);
      _showSuccess('ส่งคำขอลาเรียบร้อยแล้ว');
      _loadLeaveRequests();
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  void _logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  void _showNewLeaveRequestDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('ขออนุมัติลา'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // วันที่เริ่ม
              TextField(
                controller: _startDateController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'วันที่เริ่ม',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                onTap: () async {
                  DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate:
                        parseDate(_startDateController.text) ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (pickedDate != null) {
                    setState(() {
                      _startDateController.text = pickedDate
                          .toIso8601String()
                          .split('T')[0];
                    });
                  }
                },
              ),
              SizedBox(height: 8),
              // วันที่สิ้นสุด
              TextField(
                controller: _endDateController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'วันที่สิ้นสุด',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                onTap: () async {
                  DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate:
                        parseDate(_endDateController.text) ??
                        parseDate(_startDateController.text) ??
                        DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (pickedDate != null) {
                    setState(() {
                      _endDateController.text = pickedDate
                          .toIso8601String()
                          .split('T')[0];
                    });
                  }
                },
              ),
              SizedBox(height: 8),
              // เหตุผลการลา
              TextField(
                controller: _reasonController,
                decoration: InputDecoration(
                  labelText: 'เหตุผลการขอลา',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _reasonController.clear();
                _startDateController.clear();
                _endDateController.clear();
                Navigator.pop(context);
              },
              child: Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: _isSubmitting ? null : () => _submitLeaveRequest(),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: _isSubmitting
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text('ส่งคำขอ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      case 'PENDING':
      default:
        return Colors.orange;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'APPROVED':
        return 'อนุมัติ';
      case 'REJECTED':
        return 'ไม่อนุมัติ';
      case 'PENDING':
      default:
        return 'รอพิจารณา';
    }
  }

  Widget _buildLeaveCard(dynamic leave) {
    final startDate = leave['startDate'] as DateTime?;
    final endDate = leave['endDate'] as DateTime?;
    final formattedStart = startDate != null
        ? DateFormat('dd/MM/yyyy').format(startDate)
        : '-';
    final formattedEnd = endDate != null
        ? DateFormat('dd/MM/yyyy').format(endDate)
        : '-';

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getStatusColor(leave['status']),
          child: Icon(Icons.event_busy, color: Colors.white),
        ),
        title: Text(leave['reason'] ?? '-'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('วันที่: $formattedStart - $formattedEnd'),
            Text(
              'สถานะ: ${_getStatusText(leave['status'])}',
              style: TextStyle(
                color: _getStatusColor(leave['status']),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('คำขอลา'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadLeaveRequests),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : _leaveRequests.isEmpty
          ? Center(child: Text('ยังไม่มีคำขอลา'))
          : ListView.builder(
              itemCount: _leaveRequests.length,
              itemBuilder: (context, index) =>
                  _buildLeaveCard(_leaveRequests[index]),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewLeaveRequestDialog,
        backgroundColor: Colors.teal,
        child: Icon(Icons.add),
      ),
    );
  }
}
