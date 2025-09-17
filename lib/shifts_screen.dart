import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'login_screen.dart';

class ShiftsScreen extends StatefulWidget {
  const ShiftsScreen({super.key});

  @override
  _ShiftsScreenState createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends State<ShiftsScreen> {
  List<dynamic> _shifts = [];
  bool _isLoading = true;
  DateTime _selectedWeek = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token == null) {
        _logout();
        return;
      }

      DateTime weekStart = _selectedWeek.subtract(
        Duration(days: _selectedWeek.weekday - 1),
      );
      DateTime weekEnd = weekStart.add(Duration(days: 6));

      final response = await http.get(
        Uri.parse(
          'http://10.0.2.2:3000/api/shifts/my-schedule'
          '?startDate=${weekStart.toIso8601String()}'
          '&endDate=${weekEnd.toIso8601String()}',
        ),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          _shifts = jsonDecode(response.body);
          _isLoading = false;
        });
      } else if (response.statusCode == 401) {
        _logout();
      } else {
        _showError('ไม่สามารถโหลดข้อมูลเวรได้');
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      _showError('เกิดข้อผิดพลาดในการเชื่อมต่อ');
      setState(() {
        _isLoading = false;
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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  List<String> _getWeekDays() {
    DateTime weekStart = _selectedWeek.subtract(
      Duration(days: _selectedWeek.weekday - 1),
    );
    return List.generate(7, (index) {
      DateTime day = weekStart.add(Duration(days: index));
      return DateFormat('E dd/MM', 'th').format(day);
    });
  }

  Widget _buildShiftCard(dynamic shift) {
    DateTime shiftDate = DateTime.parse(shift['shift']['date']);
    String formattedDate = DateFormat('dd/MM/yyyy', 'th').format(shiftDate);
    String startTime = DateFormat(
      'HH:mm',
      'th',
    ).format(DateTime.parse(shift['shift']['startTime']));
    String endTime = DateFormat(
      'HH:mm',
      'th',
    ).format(DateTime.parse(shift['shift']['endTime']));

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.teal,
          child: Icon(Icons.schedule, color: Colors.white),
        ),
        title: Text(
          shift['shift']['shiftName'] ?? 'เวรงาน',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('วันที่: $formattedDate'),
            Text('เวลา: $startTime - $endTime'),
            if (shift['shift']['location'] != null)
              Text('สถานที่: ${shift['shift']['location']}'),
          ],
        ),
        trailing: Icon(Icons.chevron_right),
        onTap: () {
          _showShiftDetails(shift);
        },
      ),
    );
  }

  void _showShiftDetails(dynamic shift) {
    DateTime shiftDate = DateTime.parse(shift['shift']['date']);
    String formattedDate = DateFormat('dd MMMM yyyy', 'th').format(shiftDate);
    String startTime = DateFormat(
      'HH:mm',
      'th',
    ).format(DateTime.parse(shift['shift']['startTime']));
    String endTime = DateFormat(
      'HH:mm',
      'th',
    ).format(DateTime.parse(shift['shift']['endTime']));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('รายละเอียดเวร'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'เวร: ${shift['shift']['shiftName'] ?? 'ไม่ระบุ'}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('วันที่: $formattedDate'),
            Text('เวลา: $startTime - $endTime'),
            if (shift['shift']['location'] != null)
              Text('สถานที่: ${shift['shift']['location']}'),
            if (shift['shift']['notes'] != null)
              Text('หมายเหตุ: ${shift['shift']['notes']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('ปิด'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('เวรของฉัน'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadShifts),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _selectedWeek = _selectedWeek.subtract(Duration(days: 7));
                    });
                    _loadShifts();
                  },
                ),
                Text(
                  'สัปดาห์ที่ ${DateFormat('dd MMM yyyy', 'th').format(_selectedWeek)}',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _selectedWeek = _selectedWeek.add(Duration(days: 7));
                    });
                    _loadShifts();
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 60,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 7,
              itemBuilder: (context, index) {
                DateTime weekStart = _selectedWeek.subtract(
                  Duration(days: _selectedWeek.weekday - 1),
                );
                DateTime day = weekStart.add(Duration(days: index));
                bool hasShift = _shifts.any((shift) {
                  DateTime shiftDate = DateTime.parse(shift['shift']['date']);
                  return shiftDate.day == day.day &&
                      shiftDate.month == day.month &&
                      shiftDate.year == day.year;
                });

                return Container(
                  width: 50,
                  margin: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  decoration: BoxDecoration(
                    color: hasShift ? Colors.teal : Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'][index],
                        style: TextStyle(
                          color: hasShift ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${day.day}',
                        style: TextStyle(
                          color: hasShift ? Colors.white : Colors.black,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _shifts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.schedule, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'ไม่มีเวรในสัปดาห์นี้',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _shifts.length,
                    itemBuilder: (context, index) {
                      return _buildShiftCard(_shifts[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
