import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'wallet_detail_page.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final List<String> _categories = ['ทั้งหมด', 'เงินสด', 'บัญชีธนาคาร', 'บัตรเครดิต', 'เงินออม'];
  int _selectedIndex = 0;

  void _showAddWalletBottomSheet(BuildContext context, {String? walletId, String? name, String? type, double? balance}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AddWalletSheet(
          walletId: walletId,
          initialName: name,
          initialType: type,
          initialBalance: balance,
        );
      },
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
        title: const Text('กระเป๋าเงิน', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.amber[300],
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              onPressed: () => _showAddWalletBottomSheet(context),
              icon: const Icon(Icons.add, color: Colors.black87, size: 18),
              label: const Text('เพิ่ม', style: TextStyle(color: Colors.black87)),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
        ],
      ),
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          Container(
            color: Colors.white,
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    margin: const EdgeInsets.only(left: 10, top: 8, bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.lightGreen[400] : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _categories[index],
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[500],
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('wallets')
                  .orderBy('createdAt')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text('ยังไม่มีกระเป๋าเงิน\nกดปุ่ม "เพิ่ม" ด้านบนมุมขวาได้เลย', 
                      textAlign: TextAlign.center, 
                      style: TextStyle(color: Colors.grey[500])
                    )
                  );
                }

                String selectedCategoryName = _categories[_selectedIndex];

                final filteredWallets = snapshot.data!.docs.where((doc) {
                  if (selectedCategoryName == 'ทั้งหมด') return true;
                  final data = doc.data() as Map<String, dynamic>;
                  final walletType = data['type'] ?? 'เงินสด'; 
                  return walletType == selectedCategoryName;
                }).toList();

                if (filteredWallets.isEmpty) {
                  return Center(
                    child: Text('ไม่มีข้อมูลในหมวด "$selectedCategoryName"', 
                      style: TextStyle(color: Colors.grey[500])
                    )
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(15),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 1.3,
                  ),
                  itemCount: filteredWallets.length,
                  itemBuilder: (context, index) {
                    final doc = filteredWallets[index];
                    final data = doc.data() as Map<String, dynamic>;
                    
                    final id = doc.id;
                    final name = data['name'] ?? 'ไม่มีชื่อ';
                    final type = data['type'] ?? 'เงินสด';
                    final balance = (data['balance'] ?? 0).toDouble();
                    
                    return _buildWalletCard(context, id, name, type, balance);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(BuildContext context, String id, String name, String type, double balance) {
    final formatCurrency = NumberFormat.currency(locale: 'th_TH', symbol: '', decimalDigits: 0);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WalletDetailPage(
              walletId: id,
              name: name,
              type: type,
              currentBalance: balance,
            ),
          ),
        );
      },
      onLongPress: () {
        _showAddWalletBottomSheet(context, walletId: id, name: name, type: type, balance: balance);
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, spreadRadius: 2)
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Icons.account_balance_wallet, color: Colors.amber[600], size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(color: Colors.grey[600], fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  '${formatCurrency.format(balance)} ฿', 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class AddWalletSheet extends StatefulWidget {
  final String? walletId;
  final String? initialName;
  final String? initialType;
  final double? initialBalance;

  const AddWalletSheet({
    super.key, 
    this.walletId, 
    this.initialName, 
    this.initialType, 
    this.initialBalance
  });

  @override
  State<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<AddWalletSheet> {
  final List<String> _walletTypes = ['เงินสด', 'บัญชีธนาคาร', 'บัตรเครดิต', 'เงินออม'];
  String _selectedType = 'เงินสด';
  late TextEditingController _nameController;
  final TextEditingController _balanceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType ?? 'เงินสด';
    _nameController = TextEditingController(text: widget.initialName ?? _selectedType);
    if (widget.initialBalance != null) {
      _balanceController.text = widget.initialBalance!.toInt().toString();
    }
  }

  @override
  Widget build(BuildContext context) {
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
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _walletTypes.length,
              itemBuilder: (context, index) {
                final type = _walletTypes[index];
                final isSelected = _selectedType == type;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedType = type;
                      _nameController.text = type;
                    });
                  },
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.amber[300] : Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      type,
                      style: TextStyle(
                        color: isSelected ? Colors.black87 : Colors.grey[600],
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 25),
          Text('ชื่อกระเป๋า', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.amber[400]!, width: 2)),
            ),
          ),
          const SizedBox(height: 20),
          Text('จำนวนเงินเริ่มต้น', style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            controller: _balanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: 'เช่น 10,000',
              hintStyle: TextStyle(color: Colors.grey[400]),
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey[300]!)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.amber[400]!, width: 2)),
            ),
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[700],
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final user = FirebaseAuth.instance.currentUser;
                final name = _nameController.text.trim();
                final balance = double.tryParse(_balanceController.text) ?? 0.0;

                if (user != null && name.isNotEmpty) {
                  final data = {
                    'name': name,
                    'type': _selectedType,
                    'balance': balance,
                  };

                  if (widget.walletId != null) {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('wallets')
                        .doc(widget.walletId)
                        .update(data);
                  } else {
                    data['createdAt'] = Timestamp.now() as Object;
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('wallets')
                        .add(data);
                  }
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: Text(widget.walletId != null ? 'บันทึกการแก้ไข' : 'บันทึก', style: const TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}