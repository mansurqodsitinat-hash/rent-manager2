import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RentApp());
}

class Device {
  final int? id;
  String name;
  String serial;
  String status;

  Device({this.id, required this.name, required this.serial, this.status = 'available'});

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'serial': serial,
    'status': status,
  };

  factory Device.fromMap(Map<String, dynamic> m) => Device(
    id: m['id'],
    name: m['name'],
    serial: m['serial'],
    status: m['status'],
  );
}

class DB {
  static final DB instance = DB._();
  DB._();
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/rent_manager.db';
    return openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('''
        CREATE TABLE devices(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT,
          serial TEXT,
          status TEXT
        )
      ''');
    });
  }

  Future<int> insert(String table, Map<String, dynamic> data) async =>
      (await database).insert(table, data);

  Future<List<Map<String, dynamic>>> query(String table) async =>
      (await database).query(table, orderBy: 'id DESC');

  Future<int> update(String table, Map<String, dynamic> data, int id) async =>
      (await database).update(table, data, where: 'id=?', whereArgs: [id]);

  Future<int> delete(String table, int id) async =>
      (await database).delete(table, where: 'id=?', whereArgs: [id]);
}

class RentApp extends StatelessWidget {
  const RentApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مدیریت اجاره',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [Locale('fa', 'IR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final _pages = const [
    DashboardScreen(),
    DevicesScreen(),
    CustomersScreen(),
    RentalsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'داشبورد'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'دستگاه‌ها'),
          NavigationDestination(icon: Icon(Icons.people), label: 'مشتریان'),
          NavigationDestination(icon: Icon(Icons.description), label: 'قراردادها'),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('داشبورد')),
      body: const Center(child: Text('به اپلیکیشن مدیریت اجاره خوش آمدید')),
    );
  }
}

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});
  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  List<Device> _devices = [];

  @override
  void initState() {
    super.initState();
    _load();
  }class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مشتریان')),
      body: const Center(child: Text('لیست مشتریان (به‌زودی)')),
    );
  }
}

class RentalsScreen extends StatelessWidget {
  const RentalsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قراردادها')),
      body: const Center(child: Text('لیست قراردادها (به‌زودی)')),
    );
  }
}Future<void> _load() async {
    final rows = await DB.instance.query('devices');
    setState(() {
      _devices = rows.map((e) => Device.fromMap(e)).toList();
    });
  }

  Future<void> _addEdit([Device? device]) async {
    final nameCtrl = TextEditingController(text: device?.name);
    final serialCtrl = TextEditingController(text: device?.serial);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(device == null ? 'افزودن دستگاه' : 'ویرایش دستگاه'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'نام دستگاه'),
            ),
            TextField(
              controller: serialCtrl,
              decoration: const InputDecoration(labelText: 'سریال'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.isNotEmpty) {
      if (device == null) {
        await DB.instance.insert('devices', {
          'name': nameCtrl.text,
          'serial': serialCtrl.text,
          'status': 'available',
        });
      } else {
        await DB.instance.update(
          'devices',
          {
            'name': nameCtrl.text,
            'serial': serialCtrl.text,
            'status': device.status,
          },
          device.id!,
        );
      }
      _load();
    }
  }

  Future<void> _delete(Device device) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف دستگاه'),
        content: Text('«${device.name}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('خیر'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('بله'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await DB.instance.delete('devices', device.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دستگاه‌ها')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addEdit(),
        child: const Icon(Icons.add),
      ),
      body: _devices.isEmpty
          ? const Center(child: Text('دستگاهی ثبت نشده'))
          : ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (context, i) {
                final d = _devices[i];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.inventory_2,
                      color: d.status == 'available' ? Colors.green : Colors.orange,
                    ),
                    title: Text(d.name),
                    subtitle: Text('سریال: ${d.serial}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _addEdit(d),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _delete(d),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}Future<void> _load() async {
    final rows = await DB.instance.query('devices');
    setState(() {
      _devices = rows.map((e) => Device.fromMap(e)).toList();
    });
  }

  Future<void> _addEdit([Device? device]) async {
    final nameCtrl = TextEditingController(text: device?.name);
    final serialCtrl = TextEditingController(text: device?.serial);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(device == null ? 'افزودن دستگاه' : 'ویرایش دستگاه'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'نام دستگاه'),
            ),
            TextField(
              controller: serialCtrl,
              decoration: const InputDecoration(labelText: 'سریال'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    if (saved == true && nameCtrl.text.isNotEmpty) {
      if (device == null) {
        await DB.instance.insert('devices', {
          'name': nameCtrl.text,
          'serial': serialCtrl.text,
          'status': 'available',
        });
      } else {
        await DB.instance.update(
          'devices',
          {
            'name': nameCtrl.text,
            'serial': serialCtrl.text,
            'status': device.status,
          },
          device.id!,
        );
      }
      _load();
    }
  }

  Future<void> _delete(Device device) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف دستگاه'),
        content: Text('«${device.name}» حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('خیر'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('بله'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await DB.instance.delete('devices', device.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دستگاه‌ها')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addEdit(),
        child: const Icon(Icons.add),
      ),
      body: _devices.isEmpty
          ? const Center(child: Text('دستگاهی ثبت نشده'))
          : ListView.builder(
              itemCount: _devices.length,
              itemBuilder: (context, i) {
                final d = _devices[i];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.inventory_2,
                      color: d.status == 'available' ? Colors.green : Colors.orange,
                    ),
                    title: Text(d.name),
                    subtitle: Text('سریال: ${d.serial}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _addEdit(d),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _delete(d),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
