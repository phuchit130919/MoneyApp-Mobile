import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _clearUserData(String uid) async {
    final batch = FirebaseFirestore.instance.batch();
    
    final txSnap = await FirebaseFirestore.instance.collection('users').doc(uid).collection('transactions').get();
    for (var doc in txSnap.docs) {
      batch.delete(doc.reference);
    }

    final walletSnap = await FirebaseFirestore.instance.collection('users').doc(uid).collection('wallets').get();
    for (var doc in walletSnap.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  Future<void> _resetAccount(BuildContext context, User user) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ยืนยันการรีเซ็ตบัญชี', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text('ข้อมูลรายรับ-รายจ่าย และกระเป๋าเงินทั้งหมดจะถูกลบอย่างถาวร\nคุณแน่ใจหรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              
              showDialog(context: context, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));
              
              await _clearUserData(user.uid);
              
              if (context.mounted) {
                Navigator.pop(context);                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('รีเซ็ตข้อมูลเรียบร้อยแล้ว')));
              }
            },
            child: const Text('ยืนยันการรีเซ็ต', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context, User user) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ลบบัญชีผู้ใช้', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text('บัญชีผู้ใช้ ข้อมูลรายรับ-รายจ่าย และกระเป๋าเงินทั้งหมดจะถูกลบอย่างถาวร ไม่สามารถกู้คืนได้\nคุณแน่ใจหรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              showDialog(context: context, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator()));
              
              try {
                await _clearUserData(user.uid);
                await user.delete();
                
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ลบบัญชีเรียบร้อยแล้ว')));
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('กรุณา "ออกจากระบบ" แล้วล็อกอินเข้ามาใหม่เพื่อยืนยันการลบบัญชี')));
                }
              }
            },
            child: const Text('ลบบัญชีถาวร', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _editDisplayName(BuildContext context, User user) async {
    final controller = TextEditingController(text: user.displayName);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('แก้ไขชื่อผู้ใช้'),
        content: TextField(controller: controller, decoration: const InputDecoration(hintText: 'ชื่อของคุณ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก')),
          ElevatedButton(
            onPressed: () async {
              await user.updateDisplayName(controller.text.trim());
              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('อัปเดตชื่อเรียบร้อย')));
              }
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text('กรุณาล็อกอิน'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('บัญชีผู้ใช้งาน', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.amber[300],
        elevation: 0,
      ),
      backgroundColor: Colors.grey[50],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('ข้อมูลบัญชี', style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.amber[100], shape: BoxShape.circle),
                      child: Icon(Icons.person, color: Colors.amber[800]),
                    ),
                    title: const Text('ชื่อผู้ใช้', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(user.displayName ?? 'ยังไม่ได้ระบุชื่อ', style: TextStyle(color: Colors.grey[600])),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () => _editDisplayName(context, user),
                  ),
                  const Divider(height: 1, indent: 70),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.amber[100], shape: BoxShape.circle),
                      child: Icon(Icons.email, color: Colors.amber[800]),
                    ),
                    title: const Text('อีเมล', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(user.email ?? 'ไม่พบอีเมล', style: TextStyle(color: Colors.grey[600])),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('การตั้งค่า', style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.refresh, color: Colors.orange),
                    title: const Text('รีเซ็ตบัญชี (ลบข้อมูลทั้งหมด)'),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () => _resetAccount(context, user),
                  ),
                  const Divider(height: 1, indent: 20, endIndent: 20),
                  
                  ListTile(
                    leading: const Icon(Icons.delete_forever, color: Colors.red),
                    title: const Text('ลบบัญชีผู้ใช้งาน', style: TextStyle(color: Colors.red)),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () => _deleteAccount(context, user),
                  ),
                  const Divider(height: 1, indent: 20, endIndent: 20),
                  
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.grey),
                    title: const Text('ออกจากระบบ'),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            
            Center(
              child: Text('เวอร์ชัน 1.0.0', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            )
          ],
        ),
      ),
    );
  }
}