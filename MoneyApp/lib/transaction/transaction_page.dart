import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'add_transaction_page.dart';

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  DateTime _selectedMonth = DateTime.now();
//ลบธุรกรรม
  Future<void> _deleteTransaction(
    String txId,
    Map<String, dynamic> data,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final amount = (data['amount'] ?? 0).toDouble();
    final type = data['type'] ?? 'expense';
    final walletId = data['walletId'];

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        DocumentReference walletRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('wallets')
            .doc(walletId);
        DocumentSnapshot walletSnap = await transaction.get(walletRef);
        if (walletSnap.exists) {
          double balance = (walletSnap['balance'] ?? 0).toDouble();
          balance = (type == 'income' || type == 'transfer_in')
              ? balance - amount
              : balance + amount;
          transaction.update(walletRef, {'balance': balance});
        }
        //สร้างที่อยู่เอกสารที่จะลบ
        DocumentReference txRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('transactions')
            .doc(txId);
        transaction.delete(txRef);
      });
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('ลบรายการสำเร็จ')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
    }
  }
//เมื่อกดตรงรายการธุรกรรม
  void _showTransactionMenu(String txId, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: const Text('แก้ไขรายการ'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddTransactionPage(
                        transactionId: txId,
                        initialData: data,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('ลบรายการ'),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmDialog(txId, data);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirmDialog(String txId, Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: const Text('ต้องการลบรายการนี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteTransaction(txId, data);
            },
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
//ฟังก์ชันเลือกเดือนธุรกรรม
  Future<void> _selectMonth(BuildContext context) async {
    showDialog(
      context: context,
      builder: (ctx) {
        int tempYear = _selectedMonth.year;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setDialogState(() => tempYear--),
                  ),
                  Text(
                    '$tempYear',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setDialogState(() => tempYear++),
                  ),
                ],
              ),
              //ตารางเดือน
              content: SizedBox(
                width: 300,
                height: 250,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                  ),
                  itemCount: 12,
                  //ลูปสร้างปุ่มเดือน
                  itemBuilder: (context, index) {
                    final monthName = DateFormat(
                      'MMM',
                      'th_TH',
                    ).format(DateTime(2024, index + 1));
                    final isSelected =
                        _selectedMonth.month == index + 1 &&
                        _selectedMonth.year == tempYear;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedMonth = DateTime(tempYear, index + 1);
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.amber[700]
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? Colors.amber[700]!
                                : Colors.grey[300]!,
                          ),
                        ),
                        child: Text(
                          monthName,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('กรุณาล็อกอิน'));
    
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,//คีย์บอร์ดเด้งตอนค้นหา
                decoration: const InputDecoration(
                  hintText: 'ค้นหาหมวดหมู่หรือโน้ต...',
                  border: InputBorder.none,
                ),
                style: const TextStyle(color: Colors.black87),
                onChanged: (val) =>
                    setState(() => _searchQuery = val.toLowerCase()),
              )
            : const Text(
                'ธุรกรรม',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
        backgroundColor: Colors.amber[300],
        elevation: 0,
        actions: [
          if (!_isSearching)
            TextButton.icon(
              onPressed: () => _selectMonth(context),
              icon: const Icon(
                Icons.calendar_month,
                color: Colors.black87,
                size: 20,
              ),
              label: Text(
                DateFormat('MMM yyyy', 'th_TH').format(_selectedMonth),
                style: const TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            //ปุ่มค้นหา
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: Colors.black87,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = "";
                }
              });
            },
          ),
        ],
      ),
      backgroundColor: Colors.grey[50],
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('transactions')
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(
              child: Text(
                'ยังไม่มีประวัติธุรกรรม',
                style: TextStyle(color: Colors.grey),
              ),
            );
            //ดึงข้อมูลธุรกรรมมาเช็ค
          final allTransactions = snapshot.data!.docs;
          final transactions = allTransactions.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final date = (data['date'] as Timestamp).toDate();

            //กรองเดือน
            if (date.year != _selectedMonth.year ||
                date.month != _selectedMonth.month) {
              return false;
            }

            //กรองคำค้นหา
            final category = (data['category'] ?? data['note'] ?? "")
                .toString()
                .toLowerCase();
            final realNote = (data['realNote'] ?? "").toString().toLowerCase();
            return category.contains(_searchQuery) ||
                realNote.contains(_searchQuery);
          }).toList();

          if (transactions.isEmpty)
            return const Center(
              child: Text(
                'ไม่พบรายการที่ค้นหา',
                style: TextStyle(color: Colors.grey),
              ),
            );
          //จัดกลุ่มวันที่ของธุรกรรม
          Map<String, List<QueryDocumentSnapshot>> groupedTransactions = {};
          for (var doc in transactions) {
            final data = doc.data() as Map<String, dynamic>;
            final dateString = DateFormat(
              'dd MMM yyyy',
              'th_TH',
            ).format((data['date'] as Timestamp).toDate());
            if (!groupedTransactions.containsKey(dateString))
              groupedTransactions[dateString] = [];
            groupedTransactions[dateString]!.add(doc);
          }
          //สร้างกล่อง
          final dateKeys = groupedTransactions.keys.toList();
          return ListView.builder(
            itemCount: dateKeys.length,//สร้างตามจำนวน
            itemBuilder: (context, index) {
              final dateString = dateKeys[index];
              final dailyList = groupedTransactions[dateString]!;
              double dailyTotal = 0;
              for (var doc in dailyList) {
                final data = doc.data() as Map<String, dynamic>;
                final amount = (data['amount'] ?? 0).toDouble();
                if (data['type'] == 'income' || data['type'] == 'transfer_in')
                  dailyTotal += amount;
                else
                  dailyTotal -= amount;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dateString,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${dailyTotal > 0 ? '+' : ''}${dailyTotal.toInt()} ฿',
                          style: TextStyle(
                            color: dailyTotal >= 0
                                ? Colors.green[700]
                                : Colors.red[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Column(
                      children: dailyList.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final isIncome =
                            data['type'] == 'income' ||
                            data['type'] == 'transfer_in';
                        final amount = data['amount'];
                        final category =
                            data['category'] ?? data['note'] ?? 'อื่นๆ';
                        final realNote = data['realNote'] ?? '';
                        final timeString = DateFormat(
                          'HH:mm',
                        ).format((data['date'] as Timestamp).toDate());

                        return ListTile(
                          onTap: () => _showTransactionMenu(doc.id, data),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isIncome
                                  ? Colors.green[50]
                                  : Colors.red[50],//พื้นหลังไอคอน
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isIncome
                                  ? Icons.account_balance_wallet
                                  : Icons.shopping_bag,
                              color: isIncome ? Colors.green : Colors.redAccent,
                            ),
                          ),
                          title: Text(
                            realNote.isNotEmpty ? realNote : category,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            realNote.isNotEmpty
                                ? '$category • $timeString'
                                : timeString,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            '${isIncome ? '+' : '-'}$amount',
                            style: TextStyle(
                              color: isIncome ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
