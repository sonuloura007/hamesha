import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// 1. PASTE YOUR FIREBASE WEB CONFIG VALUES HERE:
const FirebaseOptions firebaseConfig = FirebaseOptions(
  apiKey: "YOUR_FIREBASE_API_KEY",
  appId: "YOUR_FIREBASE_APP_ID",
  messagingSenderId: "YOUR_MESSAGING_SENDER_ID",
  projectId: "YOUR_FIREBASE_PROJECT_ID",
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseConfig);
  runApp(const HomeServeApp());
}

class HomeServeApp extends StatelessWidget {
  const HomeServeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HomeServe Live',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF111827)),
        useMaterial3: true,
      ),
      home: const RoleRouterScreen(),
    );
  }
}

class ServiceItem {
  final String id;
  final String category;
  final String title;
  final int price;
  final String duration;

  const ServiceItem({
    required this.id,
    required this.category,
    required this.title,
    required this.price,
    required this.duration,
  });
}

// --- MAIN SHELL WITH ROLE SWITCHER ---
class RoleRouterScreen extends StatefulWidget {
  const RoleRouterScreen({super.key});

  @override
  State<RoleRouterScreen> createState() => _RoleRouterScreenState();
}

class _RoleRouterScreenState extends State<RoleRouterScreen> {
  int _role = 0; // 0 = Customer, 1 = Partner

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        foregroundColor: Colors.white,
        title: Text(_role == 0 ? 'HomeServe' : 'Partner Console'),
        actions: [
          SegmentedButton<int>(
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.white12,
              foregroundColor: Colors.white,
              selectedBackgroundColor: Colors.white,
              selectedForegroundColor: Colors.black,
            ),
            segments: const [
              ButtonSegment(value: 0, label: Text('Customer')),
              ButtonSegment(value: 1, label: Text('Partner')),
            ],
            selected: {_role},
            onSelectionChanged: (s) => setState(() => _role = s.first),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _role == 0 ? const CustomerHome() : const PartnerDashboard(),
    );
  }
}

// --- CUSTOMER EXPERIENCE ---
class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _tab = 0;
  final List<ServiceItem> _cart = [];
  final _addressCtrl = TextEditingController(text: 'House 14, Sector 14');
  final _nameCtrl = TextEditingController(text: 'Rohan Verma');
  String _slot = 'Today, 5:00 PM';

  final List<ServiceItem> _services = const [
    ServiceItem(id: 'ac1', category: 'Appliances', title: 'Foam-Jet AC Service', price: 599, duration: '45 mins'),
    ServiceItem(id: 'cl1', category: 'Cleaning', title: 'Full Bathroom Deep Clean', price: 449, duration: '60 mins'),
    ServiceItem(id: 'hm1', category: 'TaskRabbit', title: 'Furniture Assembly (1 Hr)', price: 349, duration: '60 mins'),
    ServiceItem(id: 'el1', category: 'Electrician', title: 'Fan / Switchboard Repair', price: 199, duration: '30 mins'),
    ServiceItem(id: 'pl1', category: 'Plumber', title: 'Tap & Leak Fix', price: 249, duration: '40 mins'),
  ];

  int get _total => _cart.fold(0, (sum, e) => sum + e.price);

  Future<void> _placeBooking() async {
    if (_cart.isEmpty) return;
    final otp = (1000 + Random().nextInt(9000)).toString();
    final bookingId = 'UC-${10000 + Random().nextInt(89999)}';

    await FirebaseFirestore.instance.collection('bookings').doc(bookingId).set({
      'bookingId': bookingId,
      'customerName': _nameCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'slot': _slot,
      'services': _cart.map((e) => e.title).toList(),
      'totalAmount': _total,
      'startOtp': otp,
      'status': 'searching', // searching -> accepted -> in_progress -> completed
      'createdAt': FieldValue.serverTimestamp(),
    });

    setState(() {
      _cart.clear();
      _tab = 1;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking live! Any Partner phone can accept it now.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Book Services')),
                  selected: _tab == 0,
                  onSelected: (_) => setState(() => _tab = 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Live Bookings')),
                  selected: _tab == 1,
                  onSelected: (_) => setState(() => _tab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _tab == 0 ? _buildCatalog() : _buildLiveBookings()),
        if (_tab == 0 && _cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF111827),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${_cart.length} item(s) • ₹$_total',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ElevatedButton(onPressed: _placeBooking, child: const Text('Confirm Booking')),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCatalog() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Your Name', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _addressCtrl,
          decoration: const InputDecoration(
            labelText: 'Service Address',
            prefixIcon: Icon(Icons.location_on),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _slot,
          decoration: const InputDecoration(labelText: 'Time Slot', border: OutlineInputBorder()),
          items: ['Today, 5:00 PM', 'Today, 7:00 PM', 'Tomorrow, 10:00 AM', 'Tomorrow, 2:00 PM']
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) => setState(() => _slot = v!),
        ),
        const SizedBox(height: 16),
        ..._services.map((s) {
          final added = _cart.contains(s);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${s.category} • ${s.duration}\n₹${s.price}'),
              isThreeLine: true,
              trailing: FilledButton.tonal(
                onPressed: () => setState(() => added ? _cart.remove(s) : _cart.add(s)),
                child: Text(added ? 'Remove' : 'Add'),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLiveBookings() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('No bookings found.'));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (ctx, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            final services = (data['services'] as List).join(', ');
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(data['bookingId'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Chip(label: Text((data['status'] ?? '').toString().toUpperCase())),
                      ],
                    ),
                    Text(services, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    Text('Slot: ${data['slot']} • ${data['address']}'),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total: ₹${data['totalAmount']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(6)),
                          child: Text('Start OTP: ${data['startOtp']}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// --- PARTNER (PROVIDER) EXPERIENCE ---
class PartnerDashboard extends StatefulWidget {
  const PartnerDashboard({super.key});

  @override
  State<PartnerDashboard> createState() => _PartnerDashboardState();
}

class _PartnerDashboardState extends State<PartnerDashboard> {
  bool _online = true;

  Future<void> _updateStatus(String docId, String status) async {
    await FirebaseFirestore.instance.collection('bookings').doc(docId).update({'status': status});
  }

  void _promptOtp(String docId, String expectedOtp) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Customer Start OTP'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(hintText: 'Ask customer for 4-digit OTP'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim() == expectedOtp) {
                _updateStatus(docId, 'in_progress');
                Navigator.pop(ctx);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incorrect OTP')));
              }
            },
            child: const Text('Start Job'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Partner Duty Status', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(_online ? 'Online — Receiving live jobs' : 'Offline'),
          value: _online,
          onChanged: (v) => setState(() => _online = v),
        ),
        const Divider(),
        Expanded(
          child: !_online
              ? const Center(child: Text('Switch Online to see incoming requests.'))
              : StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) return const Center(child: Text('No jobs available right now.'));

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (ctx, i) {
                        final doc = docs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final status = data['status'] ?? 'searching';
                        final services = (data['services'] as List).join(', ');

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$services • ₹${data['totalAmount']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text('Customer: ${data['customerName']} • ${data['slot']}'),
                                Text('Address: ${data['address']}'),
                                const SizedBox(height: 12),
                                if (status == 'searching')
                                  ElevatedButton(
                                    onPressed: () => _updateStatus(doc.id, 'accepted'),
                                    child: const Text('Accept Job'),
                                  ),
                                if (status == 'accepted')
                                  ElevatedButton(
                                    onPressed: () => _promptOtp(doc.id, data['startOtp']),
                                    child: const Text('Arrived & Enter OTP'),
                                  ),
                                if (status == 'in_progress')
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green, foregroundColor: Colors.white),
                                    onPressed: () => _updateStatus(doc.id, 'completed'),
                                    child: const Text('Complete Job'),
                                  ),
                                if (status == 'completed')
                                  const Text('✓ Job Completed',
                                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
