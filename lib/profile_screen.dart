import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? userDataStr = prefs.getString('user_data');

    if (userDataStr != null) {
      setState(() {
        _userData = jsonDecode(userDataStr);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('โปรไฟล์'), automaticallyImplyLeading: false),
      body: _userData == null
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  SizedBox(height: 20),
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.teal,
                    child: Icon(Icons.person, size: 60, color: Colors.white),
                  ),
                  SizedBox(height: 20),
                  Text(
                    _userData!['name'],
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    _userData!['email'],
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                  SizedBox(height: 10),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.teal[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'พยาบาล',
                      style: TextStyle(
                        color: Colors.teal[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(height: 40),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.badge, color: Colors.teal),
                          title: Text('รหัสพนักงาน'),
                          subtitle: Text(
                            'N${_userData!['id'].toString().padLeft(4, '0')}',
                          ),
                        ),
                        Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.work, color: Colors.teal),
                          title: Text('ตำแหน่ง'),
                          subtitle: Text('พยาบาลวิชาชีพ'),
                        ),
                        Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.email, color: Colors.teal),
                          title: Text('อีเมล'),
                          subtitle: Text(_userData!['email']),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.notifications,
                            color: Colors.blue,
                          ),
                          title: Text('การแจ้งเตือน'),
                          trailing: Icon(Icons.chevron_right),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'ฟีเจอร์นี้จะเพิ่มในเวอร์ชันต่อไป',
                                ),
                                backgroundColor: Colors.blue,
                              ),
                            );
                          },
                        ),
                        Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.help, color: Colors.green),
                          title: Text('ช่วยเหลือ'),
                          trailing: Icon(Icons.chevron_right),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text('ช่วยเหลือ'),
                                content: Text(
                                  'หากมีปัญหาในการใช้งาน กรุณาติดต่อ:\n\n'
                                  '📞 โทร: 02-xxx-xxxx\n'
                                  '✉️ อีเมล: support@hospital.com\n'
                                  '🕒 เวลาทำการ: 08:00-17:00 น.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text('ปิด'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        Divider(height: 1),
                        ListTile(
                          leading: Icon(Icons.info, color: Colors.purple),
                          title: Text('เกี่ยวกับแอป'),
                          trailing: Icon(Icons.chevron_right),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text('เกี่ยวกับแอป'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('แอพพยาบาล v1.0.0'),
                                    SizedBox(height: 8),
                                    Text('ระบบจัดการเวรพยาบาล'),
                                    SizedBox(height: 8),
                                    Text('พัฒนาโดย: โรงพยาบาล ABC'),
                                    SizedBox(height: 8),
                                    Text('© 2025 All rights reserved'),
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
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('ออกจากระบบ'),
                            content: Text('คุณต้องการออกจากระบบใช่หรือไม่?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text('ยกเลิก'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _logout();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text('ออกจากระบบ'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: Icon(Icons.logout),
                      label: Text('ออกจากระบบ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
