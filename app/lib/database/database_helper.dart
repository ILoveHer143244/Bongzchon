import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the SQLite database stored on the phone and creates the tables.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const fileName = 'bongzchon.db';
  static const version = 1;

  /// Tests swap these to use an in-memory database.
  DatabaseFactory? factoryOverride;
  String? pathOverride;

  Database? _db;
  Future<Database>? _opening;

  DatabaseFactory get _factory => factoryOverride ?? databaseFactory;

  Future<Database> get database async {
    final db = _db;
    if (db != null && db.isOpen) return db;
    _opening ??= _open();
    try {
      _db = await _opening;
    } finally {
      _opening = null;
    }
    return _db!;
  }

  /// Full path of the database file.
  Future<String> get path async =>
      pathOverride ?? p.join(await _factory.getDatabasesPath(), fileName);

  Future<Database> _open() async => _factory.openDatabase(
        await path,
        options: OpenDatabaseOptions(
          version: version,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) => createSchema(db),
        ),
      );

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) await db.close();
  }

  static const tableNames = [
    'customers',
    'orders',
    'order_desserts',
    'payments',
    'pig_deliveries',
    'cooking_timers',
  ];

  static Future<void> createSchema(DatabaseExecutor db) async {
    const statements = [
      '''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )''',
      '''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
        needed_at TEXT NOT NULL,
        fulfillment TEXT NOT NULL,
        delivery_address TEXT NOT NULL DEFAULT '',
        delivery_fee REAL NOT NULL DEFAULT 0,
        pig_source TEXT NOT NULL,
        pig_weight_kg REAL,
        lechon_qty INTEGER NOT NULL DEFAULT 1,
        lechon_price REAL NOT NULL DEFAULT 0,
        organ_style TEXT NOT NULL,
        package_price INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'pending',
        total_amount REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        completed_at TEXT
      )''',
      'CREATE INDEX idx_orders_needed_at ON orders(needed_at)',
      'CREATE INDEX idx_orders_status ON orders(status)',
      'CREATE INDEX idx_orders_customer ON orders(customer_id)',
      '''
      CREATE TABLE order_desserts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        dessert TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL DEFAULT 0
      )''',
      'CREATE INDEX idx_order_desserts_order ON order_desserts(order_id)',
      '''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        amount REAL NOT NULL,
        paid_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT ''
      )''',
      'CREATE INDEX idx_payments_order ON payments(order_id)',
      '''
      CREATE TABLE pig_deliveries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE RESTRICT,
        order_id INTEGER REFERENCES orders(id) ON DELETE SET NULL,
        delivered_by TEXT NOT NULL,
        delivered_at TEXT NOT NULL,
        weight_kg REAL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )''',
      'CREATE INDEX idx_pig_deliveries_order ON pig_deliveries(order_id)',
      '''
      CREATE TABLE cooking_timers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
        order_id INTEGER REFERENCES orders(id) ON DELETE SET NULL,
        label TEXT NOT NULL DEFAULT '',
        duration_minutes INTEGER NOT NULL,
        scheduled_start TEXT,
        started_at TEXT,
        ends_at TEXT,
        remaining_seconds INTEGER,
        status TEXT NOT NULL,
        finished_at TEXT,
        created_at TEXT NOT NULL
      )''',
    ];
    for (final sql in statements) {
      await db.execute(sql);
    }
  }
}
