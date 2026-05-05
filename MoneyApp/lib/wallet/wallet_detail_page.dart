import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:money_app/transaction/add_transaction_page.dart';

class WalletDetailPage extends StatelessWidget {
  final String walletId;
  final String name;
  final String type;
  final double currentBalance;

  const WalletDetailPage({
    super.key,
    required this.walletId,
    required this.name,
    required this.type,
    required this.currentBalance,
  });

  void _showTransferSheet(BuildContext context) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    String? selectedTargetWalletId;
    String? selectedTargetWalletName;
    final user = FirebaseAuth.instance.currentUser;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20, right: 20, top: 20
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('โอนเงินไปกระเป๋าอื่น', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 20),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).collection('wallets').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const CircularProgressIndicator();
                      var otherWallets = snapshot.data!.docs.where((doc) => doc.id != walletId).toList();
                      if (otherWallets.isEmpty) return const Text('ไม่มีกระเป๋าอื่นให้โอนไปได้', style: TextStyle(color: Colors.red));

                      return DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'เลือกกระเป๋าปลายทาง', border: OutlineInputBorder()),
                        value: selectedTargetWalletId,
                        items: otherWallets.map((wallet) {
                          return DropdownMenuItem<String>(
                            value: wallet.id,
                            child: Text(wallet['name']),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setModalState(() {
                            selectedTargetWalletId = value;
                            selectedTargetWalletName = otherWallets.firstWhere((w) => w.id == value)['name'];
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 15),
                  TextField(controller: amountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'จำนวนเงิน (บาท)', border: OutlineInputBorder())),
                  const SizedBox(height: 15),
                  TextField(controller: noteController, decoration: const InputDecoration(labelText: 'บันทึกช่วยจำ', border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700], padding: const EdgeInsets.symmetric(vertical: 15)),
                      onPressed: () async {
                        final amount = double.tryParse(amountController.text) ?? 0;
                        if (selectedTargetWalletId != null && amount > 0) {
                          await FirebaseFirestore.instance.runTransaction((transaction) async {
                            DocumentReference sourceRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('wallets').doc(walletId);
                            DocumentReference targetRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('wallets').doc(selectedTargetWalletId);
                            
                            DocumentSnapshot sourceSnap = await transaction.get(sourceRef);
                            DocumentSnapshot targetSnap = await transaction.get(targetRef);
                            
                            double sourceBal = (sourceSnap['balance'] ?? 0).toDouble();
                            double targetBal = (targetSnap['balance'] ?? 0).toDouble();

                            transaction.update(sourceRef, {'balance': sourceBal - amount});
                            transaction.update(targetRef, {'balance': targetBal + amount});

                            DocumentReference txOutRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('transactions').doc();
                            DocumentReference txInRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('transactions').doc();

                            transaction.set(txOutRef, {
                              'amount': amount, 'type': 'transfer_out', 'walletId': walletId,
                              'note': noteController.text.isEmpty ? 'โอนไป ${selectedTargetWalletName!}' : noteController.text,
                              'date': Timestamp.now(),
                            });
                            transaction.set(txInRef, {
                              'amount': amount, 'type': 'transfer_in', 'walletId': selectedTargetWalletId,
                              'note': noteController.text.isEmpty ? 'รับโอนจาก $name' : noteController.text,
                              'date': Timestamp.now(),
                            });
                          });
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('โอนเงินไป $selectedTargetWalletName สำเร็จ!')));
                          }
                        }
                      },
                      child: const Text('ยืนยันการโอน', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              )
              );
            }
          );
        },
      );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final formatCurrency = NumberFormat.currency(locale: 'th_TH', symbol: '', decimalDigits: 0);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('รายละเอียด', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close, color: Colors.black87), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () => _showDeleteWalletDialog(context),
          ),
        ],
      ),
      body: user == null ? const SizedBox() : Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.amber[100], shape: BoxShape.circle), child: Icon(Icons.account_balance, color: Colors.amber[800])),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.lightBlue[50], borderRadius: BorderRadius.circular(10)), child: Text(type, style: TextStyle(fontSize: 12, color: Colors.lightBlue[800]))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Text('ยอดคงเหลือ', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(user.uid).collection('wallets').doc(walletId).snapshots(),
                  builder: (context, snapshot) {
                    double displayBalance = currentBalance;
                    if (snapshot.hasData && snapshot.data!.exists) displayBalance = (snapshot.data!['balance'] ?? 0).toDouble();
                    return Text('${formatCurrency.format(displayBalance)} บาท', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87));
                  },
                ),
              ],
            ),
          ),
          
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(user.uid).collection('transactions').where('walletId', isEqualTo: walletId).orderBy('date', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                final transactions = snapshot.data?.docs ?? [];
                
                double sumExpense = 0, sumIncome = 0, sumTransferOut = 0;
                for(var doc in transactions) {
                  final data = doc.data() as Map<String, dynamic>;
                  final amt = (data['amount'] ?? 0).toDouble();
                  if(data['type'] == 'expense') sumExpense += amt;
                  else if(data['type'] == 'income') sumIncome += amt;
                  else if(data['type'] == 'transfer_out') sumTransferOut += amt;
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          Expanded(child: _buildSummaryBox('รายจ่าย', sumExpense, Colors.red[50]!, Colors.red)), const SizedBox(width: 8),
                          Expanded(child: _buildSummaryBox('รายรับ', sumIncome, Colors.green[50]!, Colors.green)), const SizedBox(width: 8),
                          Expanded(child: _buildSummaryBox('โอนเงินออก', sumTransferOut, Colors.grey[100]!, Colors.grey[700]!)),
                        ],
                      ),
                    ),
                    Container(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), child: Text('ธุรกรรมล่าสุด', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold))),
                    Expanded(
                      child: transactions.isEmpty 
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.pets, size: 50, color: Colors.grey[300]), const SizedBox(height: 10), Text('ไม่มีธุรกรรม', style: TextStyle(color: Colors.grey[400]))]))
                      : ListView.builder(
                          itemCount: transactions.length,
                          itemBuilder: (context, index) {
                            final data = transactions[index].data() as Map<String, dynamic>;
                            final tType = data['type'];
                            final dateString = DateFormat('dd MMM').format((data['date'] as Timestamp).toDate());
                            
                            IconData iconData; Color iconColor; String prefix = '';
                            if (tType == 'income' || tType == 'transfer_in') { iconData = tType == 'income' ? Icons.add_circle : Icons.arrow_downward; iconColor = Colors.green; prefix = '+'; } 
                            else { iconData = tType == 'expense' ? Icons.remove_circle : Icons.arrow_upward; iconColor = tType == 'expense' ? Colors.red : Colors.grey[700]!; prefix = '-'; }
                            
                            return ListTile(
                              leading: Icon(iconData, color: iconColor),
                              title: Text(data['note'] ?? ''),
                              subtitle: Text(dateString),
                              trailing: Text('$prefix${formatCurrency.format(data['amount'])} ฿', style: TextStyle(color: iconColor, fontWeight: FontWeight.bold)),
                            );
                          },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          
          Container(
            padding: const EdgeInsets.all(15),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => AddTransactionPage(
                        initialType: 'expense',
                        initialWalletId: walletId,
                      )));
                    },
                    icon: const Icon(Icons.remove, color: Colors.red, size: 18),
                    label: const Text('รายจ่าย', style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.red[200]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => AddTransactionPage(
                        initialType: 'income',
                        initialWalletId: walletId,
                      )));
                    },
                    icon: const Icon(Icons.add, color: Colors.green, size: 18),
                    label: const Text('รายรับ', style: TextStyle(color: Colors.green)),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.green[200]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showTransferSheet(context), 
                    icon: const Icon(Icons.swap_horiz, color: Colors.grey, size: 18),
                    label: const Text('โอนเงิน', style: TextStyle(color: Colors.grey)),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.grey[300]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteWalletDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ยืนยันการลบกระเป๋า'),
        content: const Text('การลบกระเป๋าจะลบประวัติธุรกรรมทั้งหมดของกระเป๋านี้ด้วย คุณแน่ใจหรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ยกเลิก')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _deleteWallet(context);
            },
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteWallet(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      
      // 1. ลบรายการธุรกรรมทั้งหมดของกระเป๋านี้
      final txDocs = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .where('walletId', isEqualTo: walletId)
          .get();
      
      for (var doc in txDocs.docs) {
        batch.delete(doc.reference);
      }

      // 2. ลบกระเป๋าเงิน
      final walletRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wallets')
          .doc(walletId);
      batch.delete(walletRef);

      await batch.commit();

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ลบกระเป๋าเงินสำเร็จ')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('เกิดข้อผิดพลาด: $e')));
      }
    }
  }

  Widget _buildSummaryBox(String title, double amount, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          const SizedBox(height: 5),
          Text('${NumberFormat.currency(locale: 'th_TH', symbol: '', decimalDigits: 0).format(amount)} ฿', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }
}