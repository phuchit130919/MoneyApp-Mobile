import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'transaction/add_transaction_page.dart';

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  Future<void> _selectMonth(BuildContext context) async {
    int currentYear = DateTime.now().year;
    List<int> years = List.generate(10, (index) => (currentYear - 5) + index);
    //ฟังก์ชันเลือกเดือนมุมขวาบน
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('เลือกเดือนและปี'),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: 12,
              itemBuilder: (context, index) {
                DateTime monthDate = DateTime(_focusedDay.year, index + 1);
                return ListTile(
                  title: Text(DateFormat('MMMM', 'th_TH').format(monthDate)),
                  onTap: () {
                    setState(() {
                      _focusedDay = DateTime(_focusedDay.year, index + 1, 1);
                      _selectedDay = _focusedDay;
                    });
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  String _getCategoryIcon(String categoryName, String type) {
    if (type == 'transfer_in' || type == 'transfer_out') return '🔄';

    final Map<String, String> icons = {
      'อาหาร': '🍜',
      'กาแฟ': '☕',
      'เดินทาง': '🚌',
      'ช้อปปิ้ง': '🛍️',
      'บิลค่าน้ำไฟ': '🧾',
      'ของใช้ในบ้าน': '🧴',
      'บันเทิง': '🎬',
      'สุขภาพ': '💊',
      'เติมน้ำมัน': '⛽',
      'สัตว์เลี้ยง': '🐶',
      'ทำบุญ': '🙏',
      'อื่นๆ': '📦',
      'เงินเดือน': '💰',
      'ธุรกิจ/ขายของ': '📈',
      'โบนัส': '🎁',
      'เงินคืน': '💸',
    };

    return icons[categoryName] ?? '📝';
  }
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
        content: const Text(
          'คุณแน่ใจหรือไม่ว่าต้องการลบรายการนี้? ยอดเงินในกระเป๋าจะถูกปรับปรุงอัตโนมัติ',
        ),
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
  //ฟังก์ชันกราฟวงกลมรายงาน
  void _showReportSummary(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    DateTime tempMonth = _focusedDay;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 10),

                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'สรุปรายงาน',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: () => setModalState(
                                () => tempMonth = DateTime(
                                  tempMonth.year,
                                  tempMonth.month - 1,
                                ),
                              ),
                            ),
                            Text(
                              DateFormat(
                                'MMMM yyyy',
                                'th_TH',
                              ).format(tempMonth),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              onPressed: () => setModalState(
                                () => tempMonth = DateTime(
                                  tempMonth.year,
                                  tempMonth.month + 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(),

                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('transactions')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData)
                          return const Center(
                            child: CircularProgressIndicator(),
                          );

                        double totalIncome = 0;
                        double totalExpense = 0;
                        Map<String, double> categorySums = {};

                        for (var doc in snapshot.data!.docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final date = (data['date'] as Timestamp).toDate();
                          final amount = (data['amount'] ?? 0).toDouble();
                          final type = data['type'] as String;
                          final category =
                              data['category'] ?? data['note'] ?? 'อื่นๆ';
                         //เช็คปีเดือนที่userเปิด
                          if (date.year == tempMonth.year &&
                              date.month == tempMonth.month) {
                            if (type == 'income') {
                              totalIncome += amount;
                            } else if (type == 'expense') {
                              totalExpense += amount;
                              //กรณีหมวดหมู่เดียวกันรวมยอด
                              categorySums[category] =
                                  (categorySums[category] ?? 0) + amount;
                            }
                          }
                        }

                        if (totalExpense == 0 && totalIncome == 0) {
                          return const Center(
                            child: Text(
                              'ไม่มีข้อมูลในเดือนนี้',
                              style: TextStyle(color: Colors.grey),
                            ),
                          );
                        }
                        //สีแต่ละหมวดในกราฟ
                        List<PieChartSectionData> modalPieSections = [];
                        final categoryColors = {
                          'อาหาร': Colors.amber,
                          'กาแฟ': Colors.brown,
                          'เดินทาง': Colors.blue,
                          'ช้อปปิ้ง': Colors.pink,
                          'บิลค่าน้ำไฟ': Colors.cyan,
                          'ของใช้ในบ้าน': Colors.green,
                          'บันเทิง': Colors.indigo,
                          'สุขภาพ': Colors.red,
                          'เติมน้ำมัน': Colors.orange,
                          'สัตว์เลี้ยง': Colors.deepOrange,
                          'ทำบุญ': Colors.purple,
                          'อื่นๆ': Colors.grey,
                        };
                        //วนข้อมูล
                        categorySums.forEach((cat, sum) {
                          if (sum > 0) {
                            modalPieSections.add(
                              PieChartSectionData(
                                value: sum,
                                title: sum > (totalExpense * 0.15) ? cat : '',
                                color: categoryColors[cat] ?? Colors.blueGrey,
                                radius: 60,
                                titleStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            );
                          }
                        });

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 220,
                                child: PieChart(
                                  PieChartData(
                                    sections: modalPieSections,
                                    centerSpaceRadius: 50,
                                    sectionsSpace: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 30),

                              Row(
                                children: [
                                  Expanded(
                                    child: _buildSummaryCard(
                                      'รายจ่าย',
                                      totalExpense,
                                      Colors.red[50]!,
                                      Colors.red,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildSummaryCard(
                                      'รายรับ',
                                      totalIncome,
                                      Colors.green[50]!,
                                      Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 30),

                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'รายละเอียดหมวดหมู่',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...categorySums.entries.map(
                                (e) => ListTile(
                                  leading: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color:
                                          categoryColors[e.key] ??
                                          Colors.blueGrey,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  title: Text(e.key),
                                  trailing: Text(
                                    '${NumberFormat.currency(locale: 'th_TH', symbol: '', decimalDigits: 0).format(e.value)} ฿',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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
  //หน้าจอหลัก
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('กรุณาล็อกอิน'));

    final formatCurrency = NumberFormat.currency(
      locale: 'th_TH',
      symbol: '',
      decimalDigits: 0,
    );

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );

        final transactions = snapshot.data?.docs ?? [];
        double totalIncome = 0;
        double totalExpense = 0;
        List<QueryDocumentSnapshot> dailyTransactions = [];


        for (var doc in transactions) {
          final data = doc.data() as Map<String, dynamic>;
          final date = (data['date'] as Timestamp).toDate();
          final amount = (data['amount'] ?? 0).toDouble();
          final type = data['type'] as String;

          if (date.year == _focusedDay.year &&
              date.month == _focusedDay.month) {
            if (type == 'income') {
              totalIncome += amount;
            } else if (type == 'expense') {
              totalExpense += amount;

            }
          }

          if (isSameDay(date, _selectedDay)) {
            dailyTransactions.add(doc);
          }
        }

         //แถบบน
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'ภาพรวม',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.amber[300],
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.analytics_outlined,
                  color: Colors.black87,
                ),
                tooltip: 'สรุปรายงาน',
                onPressed: () {
                  _showReportSummary(context);
                },
              ),
              //ปุ่มเดือนขวาบน
              TextButton.icon(
                onPressed: () => _selectMonth(context),
                icon: const Icon(Icons.calendar_month, color: Colors.black87),
                label: Text(
                  DateFormat('MMMM yyyy', 'th_TH').format(_focusedDay),
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.grey[50],
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'รายจ่ายรวม',
                        totalExpense,
                        Colors.red[50]!,
                        Colors.red,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'รายรับรวม',
                        totalIncome,
                        Colors.green[50]!,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'คงเหลือ',
                        totalIncome - totalExpense,
                        Colors.blue[50]!,
                        Colors.blue[900]!,
                      ),
                    ),
                  ],
                ),
              ),
              //ปฎิทินใหญ่
              Container(
                color: Colors.white,
                child: TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  calendarFormat: CalendarFormat.month,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    headerPadding: EdgeInsets.symmetric(vertical: 8.0),
                  ),
                  //สีวงกลมวันที่เลือก
                  calendarStyle: CalendarStyle(
                    selectedDecoration: BoxDecoration(
                      color: const Color.fromARGB(255, 255, 193, 7),
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: Colors.amber[200],
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),

              const Divider(height: 1),

              Expanded(
                child: dailyTransactions.isEmpty
                    ? Center(
                        child: Text(
                          'ไม่มีรายการวันที่ ${DateFormat('dd/MM/yyyy').format(_selectedDay!)}',
                          style: TextStyle(color: Colors.grey[400]),
                        ),
                      )
                    : ListView.builder(
                        itemCount: dailyTransactions.length,
                        itemBuilder: (context, index) {
                          final data =
                              dailyTransactions[index].data()
                                  as Map<String, dynamic>;
                          final tType = data['type'] ?? 'expense';
                          final note = data['note'] ?? 'ไม่ระบุ';
                          final amount = data['amount'] ?? 0;

                          final timeString = DateFormat(
                            'HH:mm น.',
                          ).format((data['date'] as Timestamp).toDate());

                          final emojiIcon = _getCategoryIcon(note, tType);

                          bool isIncome =
                              (tType == 'income' || tType == 'transfer_in');
                          Color itemColor = isIncome
                              ? Colors.green
                              : Colors.red;
                          if (tType == 'transfer_in' || tType == 'transfer_out')
                            itemColor = Colors.grey[700]!;

                          return Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              onTap: () => _showTransactionMenu(
                                dailyTransactions[index].id,
                                data,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: itemColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  emojiIcon,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                              title: Text(
                                data['realNote'] != null &&
                                        data['realNote'].toString().isNotEmpty
                                    ? data['realNote']
                                    : note,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    timeString,
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (data['realNote'] != null &&
                                      data['realNote'].toString().isNotEmpty)
                                    Text(
                                      note,
                                      style: TextStyle(
                                        color: Colors.amber[800],
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: Text(
                                '${isIncome ? '+' : '-'}${formatCurrency.format(amount)} ฿',
                                style: TextStyle(
                                  color: itemColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard(
    String title,
    double amount,
    Color bgColor,
    Color textColor,
  ) {
    final formatCurrency = NumberFormat.currency(
      locale: 'th_TH',
      symbol: '',
      decimalDigits: 0,
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5),
        ],
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: Colors.grey[700], fontSize: 11)),
          Text(
            '${formatCurrency.format(amount)} ฿',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
