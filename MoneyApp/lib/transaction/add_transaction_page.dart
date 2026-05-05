import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AddTransactionPage extends StatefulWidget {
  final String? initialType;
  final String? initialWalletId;
  final String? transactionId;
  final Map<String, dynamic>? initialData;

  const AddTransactionPage({
    super.key,
    this.initialType,
    this.initialWalletId,
    this.transactionId,
    this.initialData,
  });

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  late String _transactionType;
  String? _selectedWalletId;
  DateTime _selectedDate = DateTime.now();
  late String _selectedCategory;

  final List<Map<String, String>> _expenseCategories = [
    {'name': 'อาหาร', 'icon': '🍜'},
    {'name': 'กาแฟ', 'icon': '☕'},
    {'name': 'เครื่องดื่ม', 'icon': '🍹'},
    {'name': 'ค่าเดินทาง', 'icon': '🚌'},
    {'name': 'แท็กซี่', 'icon': '🚕'},
    {'name': 'ช้อปปิ้ง', 'icon': '🛍️'},
    {'name': 'น้ำมันรถ', 'icon': '⛽'},
    {'name': 'ค่าจอดรถ', 'icon': '🅿️'},
    {'name': 'สังสรรค์', 'icon': '🍻'},
    {'name': 'ดูหนัง', 'icon': '🍿'},
    {'name': 'ค่าเช่า', 'icon': '🏠'},
    {'name': 'ค่าน้ำไฟ', 'icon': '⚡'},
    {'name': 'ค่าโทรศัพท์', 'icon': '📱'},
    {'name': 'ผ่อนรถ', 'icon': '🚗'},
    {'name': 'เงินออม', 'icon': '🐷'},
    {'name': 'ส่งเงินให้พ่อแม่', 'icon': '👨‍👩‍👧‍👦'},
    {'name': 'ประกัน', 'icon': '🛡️'},
    {'name': 'บันเทิง', 'icon': '🎮'},
    {'name': 'ผ่อนจ่าย', 'icon': '💳'},
    {'name': 'เสื้อผ้า', 'icon': '👕'},
    {'name': 'ค่าหมอ', 'icon': '🏥'},
    {'name': 'การศึกษา', 'icon': '📚'},
    {'name': 'อุปกรณ์งาน', 'icon': '💻'},
    {'name': 'ของใช้บ้าน', 'icon': '🧹'},
    {'name': 'เครื่องสำอาง', 'icon': '💄'},
    {'name': 'ความงาม', 'icon': '💇‍♀️'},
    {'name': 'ของขวัญ', 'icon': '🎁'},
    {'name': 'สัตว์เลี้ยง', 'icon': '🐶'},
    {'name': 'ฟิตเนส', 'icon': '🏋️'},
    {'name': 'ท่องเที่ยว', 'icon': '🧳'},
    {'name': 'หนังสือ', 'icon': '📖'},
    {'name': 'ทำบุญ', 'icon': '🙏'},
    {'name': 'ดอกเบี้ย', 'icon': '📉'},
    {'name': 'ฉุกเฉิน', 'icon': '🚨'},
    {'name': 'หวย', 'icon': '🎫'},
    {'name': 'อื่นๆ', 'icon': '📦'},
  ];

  final List<Map<String, String>> _incomeCategories = [
    {'name': 'เงินเดือน', 'icon': '💰'},
    {'name': 'ธุรกิจ/ขายของ', 'icon': '📈'},
    {'name': 'โบนัส', 'icon': '🎁'},
    {'name': 'เงินคืน', 'icon': '💸'},
    {'name': 'อื่นๆ', 'icon': '📦'},
  ];
  //แก้ไขธุรกรรม
  @override
  void initState() {
    super.initState();
    if (widget.transactionId != null && widget.initialData != null) {
      final data = widget.initialData!;
      _transactionType = data['type'] ?? 'expense';
      _amountController.text = (data['amount'] ?? 0).toString();
      _selectedWalletId = data['walletId'];
      _selectedDate = (data['date'] as Timestamp).toDate();
      _selectedCategory = data['category'] ?? (data['note'] ?? '');
      _noteController.text = data['realNote'] ?? '';
    } else {
      _transactionType = widget.initialType ?? 'expense';
      _selectedWalletId = widget.initialWalletId;
      _selectedCategory = _transactionType == 'expense'
          ? _expenseCategories[0]['name']!
          : _incomeCategories[0]['name']!;
    }
  }

  //ปุ่มวันที่
  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate, //วันที่เลือกปัจจุบัน
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.amber[700]!,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        final now = DateTime.now();
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
          now.second,
        );
      });
    }
  }

  //ฟังก์ชันบันทึกธุรกรรม
  Future<void> _saveTransaction() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    //แปลงเงินเป็นdouble
    final double? amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกจำนวนเงินให้ถูกต้อง')),
      );
      return;
    }

    if (_selectedWalletId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('กรุณาเลือกกระเป๋าเงิน')));
      return;
    }

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        //อ่าน
        DocumentReference newWalletRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('wallets')
            .doc(_selectedWalletId);
        //ดึง
        DocumentSnapshot newWalletSnap = await transaction.get(newWalletRef);
        if (!newWalletSnap.exists) throw Exception("ไม่พบกระเป๋าเงิน");
        //แก้ไขธุรกรรม
        if (widget.transactionId != null && widget.initialData != null) {
          final oldData = widget.initialData!;
          final oldWalletId = oldData['walletId'];
          final oldAmount = (oldData['amount'] ?? 0).toDouble();
          final oldType = oldData['type'] ?? 'expense';
        //ไม่เปลี่ยนกระเป๋า
          if (oldWalletId == _selectedWalletId) {
            double balance = (newWalletSnap['balance'] ?? 0).toDouble();
            balance = (oldType == 'income')
                ? balance - oldAmount
                : balance + oldAmount;
            balance = (_transactionType == 'income')
                ? balance + amount
                : balance - amount;
            transaction.update(newWalletRef, {'balance': balance});
            //เปลี่ยนกระเป๋า
          } else {
            DocumentReference oldWalletRef = FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .collection('wallets')
                .doc(oldWalletId);
           //ดึงข้อมูลกระเป๋าเก่า
            DocumentSnapshot oldWalletSnap = await transaction.get(
              oldWalletRef,
            );
          //ตรวจกระเป๋าเก่า
            if (oldWalletSnap.exists) {
              double oldBalance = (oldWalletSnap['balance'] ?? 0).toDouble();
              //คำนวนเงินกระเป๋าเก่า
              oldBalance = (oldType == 'income')
                  ? oldBalance - oldAmount
                  : oldBalance + oldAmount;
              transaction.update(oldWalletRef, {'balance': oldBalance});
            }
            //คำนวนเงินกระเป๋าใหม่
            double newBalance = (newWalletSnap['balance'] ?? 0).toDouble();
            newBalance = (_transactionType == 'income')
                ? newBalance + amount
                : newBalance - amount;
            transaction.update(newWalletRef, {'balance': newBalance});
          }
          //บันทึกธุรกรรมใหม่
        } else {
          double currentBalance = (newWalletSnap['balance'] ?? 0).toDouble();
          double newBalance = _transactionType == 'income'
              ? currentBalance + amount
              : currentBalance - amount;
          transaction.update(newWalletRef, {'balance': newBalance});
        }
      
        DocumentReference txRef;
        //แก้ไขหรือเพิ่ม
        if (widget.transactionId != null) {
          txRef = FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('transactions')
              .doc(widget.transactionId);
        } else {   //สร้างใหม่
          txRef = FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('transactions')
              .doc();
        }
        //บันทึกลงFirebase
        transaction.set(txRef, {
          'amount': amount,
          'type': _transactionType,
          'walletId': _selectedWalletId,
          'category': _selectedCategory,
          'note': _selectedCategory,
          'realNote': _noteController.text.trim(),
          'date': Timestamp.fromDate(_selectedDate),
          'updatedAt': Timestamp.now(),
        }, SetOptions(merge: true));//เขียนทับ
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.transactionId != null ? 'แก้ไขสำเร็จ!' : 'บันทึกสำเร็จ!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
    }
  }
//หน้าหลักธุรกรรม
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    List<Map<String, String>> currentCategories = _transactionType == 'expense'
        ? _expenseCategories
        : _incomeCategories;

    return Scaffold(
      //แถบข้างบนตอนกดเพิ่มหรือแก้ไขธุรกรรม
      appBar: AppBar(
        title: Text(
          widget.transactionId != null ? 'แก้ไขรายการ' : 'เพิ่มรายการใหม่',
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.amber[300],
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      backgroundColor: Colors.grey[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            //ปุ่มเลือกรายรับรายจ่าย
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'expense',
                  label: Text('รายจ่าย'),
                  icon: Icon(Icons.money_off),
                ),
                ButtonSegment(
                  value: 'income',
                  label: Text('รายรับ'),
                  icon: Icon(Icons.attach_money),
                ),
              ],
              selected: {_transactionType},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _transactionType = newSelection.first;
                  _selectedCategory = _transactionType == 'expense'
                      ? _expenseCategories[0]['name']!
                      : _incomeCategories[0]['name']!;
                });
              },
            ),
            //ช่องกรองจำนวนเงิน
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: TextField(
                //เชื่อมกับตัวแปรเก็บจำนวนเงิน
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.bold,
                  //สีจำนวนเงิน
                  color: _transactionType == 'income'
                      ? Colors.green[700]
                      : Colors.red[700],
                ),
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  labelText: 'จำนวนเงิน (บาท)',
                  labelStyle: const TextStyle(fontSize: 16, color: Colors.grey),
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.edit, color: Colors.grey[400]),
                ),
              ),
            ),
            const SizedBox(height: 20),
            //ปุ่มเลือกวันที่
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    //เมื่อกด
                    onTap: () => _pickDate(context),
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      //เนื้อหาในcolumn
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'วันที่',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month,
                                color: Colors.amber[700],
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  DateFormat('dd MMM yy').format(_selectedDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                //ช่องเลือกกระเป๋า
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: user == null
                        ? const SizedBox()
                        : StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .collection('wallets')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData)
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              var wallets = snapshot.data!.docs;
                              return DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  hint: Text(
                                    'กระเป๋า',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 14,
                                    ),
                                  ),
                                  value: _selectedWalletId,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: Colors.grey,
                                  ),
                                  //ลูปกระเป๋าทุกใบ
                                  items: wallets
                                      .map(
                                        (wallet) => DropdownMenuItem<String>(
                                          value: wallet.id,
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.account_balance_wallet,
                                                color: Colors.amber[600],
                                                size: 18,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  wallet['name'],
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) =>
                                      setState(() => _selectedWalletId = value),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            //หมวดหมู่
            Text(
              ' เลือกหมวดหมู่',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.8,
                ),
                //ลูปสร้างหมวดหมู่
                itemCount: currentCategories.length,
                itemBuilder: (context, index) {
                  final catName = currentCategories[index]['name']!;
                  final catIcon = currentCategories[index]['icon']!;
                  final isSelected = _selectedCategory == catName;
                  //ทำให้กดได้
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = catName);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.amber[100]
                            : Colors.transparent,//ใส
                        border: Border.all(
                          color: isSelected
                              ? Colors.amber[500]!
                              : Colors.grey[200]!,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(catIcon, style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 5),
                          Text(
                            catName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Colors.amber[900]
                                  : Colors.grey[700],
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 25),

            Text(
              ' บันทึกช่วยจำ',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  hintText: 'รายละเอียดเพิ่มเติม...',
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: _saveTransaction,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[700],
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
                shadowColor: Colors.amber.withOpacity(0.5),
              ),
              child: const Text(
                'บันทึกรายการ',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
