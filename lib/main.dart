import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'core/network/network_info.dart';
import 'core/notifications/notification_service.dart';
import 'core/storage/local_preferences.dart';
import 'core/storage/secure_storage_service.dart';
import 'data/datasources/local/local_database_service.dart';
import 'data/datasources/remote/auth_remote_datasource.dart';
import 'data/datasources/remote/frankfurter_api_service.dart';
import 'data/repositories/splitpay_repository_impl.dart';

typedef RegistroUI = Map<String, dynamic>;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    await NotificationService.initialize();
  } catch (_) {}
  runApp(const SplitPayApp());
}

class SplitPayApp extends StatefulWidget {
  const SplitPayApp({super.key});

  @override
  State<SplitPayApp> createState() => _SplitPayAppState();
}

class _SplitPayAppState extends State<SplitPayApp> {
  final LocalPreferences _prefs = LocalPreferences();
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final dark = await _prefs.getDarkMode();
    if (mounted) setState(() => _isDark = dark);
  }

  void _toggleTheme(bool value) async {
    await _prefs.setDarkMode(value);
    setState(() => _isDark = value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SplitPay',
      debugShowCheckedModeBanner: false,
      theme: _isDark
          ? ThemeData.dark(useMaterial3: true)
          : ThemeData.light(useMaterial3: true),
      home: AuthGateScreen(onThemeChanged: _toggleTheme, isDark: _isDark),
    );
  }
}

class AuthGateScreen extends StatefulWidget {
  final ValueChanged<bool> onThemeChanged;
  final bool isDark;

  const AuthGateScreen({
    super.key,
    required this.onThemeChanged,
    required this.isDark,
  });

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _auth = AuthRemoteDatasource();
  final _secureStorage = SecureStorageService();

  bool _isRegister = false;
  bool _loading = false;
  String _selectedRole = 'admin';
  String? _error;
  RegistroUI? _currentUser;

  @override
  void initState() {
    super.initState();
    _checkSavedSession();
  }

  Future<void> _checkSavedSession() async {
    final session = await _secureStorage.getSession();
    if (session['token'] != null && mounted) {
      setState(() {
        _currentUser = {
          'email': session['email'] ?? '',
          'role': session['role'] ?? 'miembro',
          'name': (session['email'] ?? 'Usuario').split('@').first,
        };
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = _isRegister
          ? await _auth.register(
              name: _nameCtrl.text,
              email: _emailCtrl.text,
              password: _passCtrl.text,
              role: _selectedRole,
            )
          : await _auth.login(email: _emailCtrl.text, password: _passCtrl.text);
      if (mounted) setState(() => _currentUser = user);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser != null) {
      return HomeGroupsScreen(
        user: _currentUser!,
        isDark: widget.isDark,
        onThemeChanged: widget.onThemeChanged,
        onLogout: () async {
          await _auth.logout();
          if (mounted) setState(() => _currentUser = null);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isRegister ? 'Crear cuenta SplitPay' : 'Iniciar sesión — SplitPay',
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isRegister) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_isRegister) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Rol en el sistema',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'admin',
                        child: Text('Administrador (admin)'),
                      ),
                      DropdownMenuItem(
                        value: 'miembro',
                        child: Text('Miembro estándar (miembro)'),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => _selectedRole = val ?? 'admin'),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isRegister ? 'Registrarme' : 'Entrar'),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _isRegister = !_isRegister),
                  child: Text(
                    _isRegister
                        ? '¿Ya tienes cuenta? Inicia sesión'
                        : '¿No tienes cuenta? Regístrate',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeGroupsScreen extends StatefulWidget {
  final RegistroUI user;
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onLogout;

  const HomeGroupsScreen({
    super.key,
    required this.user,
    required this.isDark,
    required this.onThemeChanged,
    required this.onLogout,
  });

  @override
  State<HomeGroupsScreen> createState() => _HomeGroupsScreenState();
}

class _HomeGroupsScreenState extends State<HomeGroupsScreen> {
  final _networkInfo = NetworkInfo();
  late final SplitPayRepositoryImpl _repo;
  final _api = FrankfurterApiService();

  bool _isOnline = true;
  bool _loading = true;
  String? _error;
  List<RegistroUI> _groups = [];
  double? _usdToEurRate;

  @override
  void initState() {
    super.initState();
    _repo = SplitPayRepositoryImpl(
      networkInfo: _networkInfo,
      localDb: LocalDatabaseService(),
    );
    _networkInfo.onConnectivityChanged.listen((online) {
      if (mounted) {
        setState(() => _isOnline = online);
        if (online) _loadData();
      }
    });
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _isOnline = await _networkInfo.isConnected;
      final groups = await _repo.getGroups();
      double? rate;
      if (_isOnline) {
        final rateModel = await _api.getExchangeRate(from: 'USD', to: 'EUR');
        rate = rateModel.rate;
      }
      if (mounted) {
        setState(() {
          _groups = groups;
          _usdToEurRate = rate;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createGroupDialog() async {
    final nameCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo grupo compartido'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nombre del grupo (ej. Viaje Cartagena)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              try {
                await _repo.createGroup({
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'name': nameCtrl.text.trim(),
                  'currency': 'USD',
                  'total_amount': 0.0,
                  'updated_at': DateTime.now().toIso8601String(),
                });
                await NotificationService.showNotification(
                  id: 1,
                  title: 'Grupo creado',
                  body: 'Se creó el grupo ${nameCtrl.text.trim()} en SplitPay.',
                );
                _loadData();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.user['role'] == 'admin';
    return Scaffold(
      appBar: AppBar(
        title: Text('SplitPay (${widget.user['role']})'),
        actions: [
          IconButton(
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => widget.onThemeChanged(!widget.isDark),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          IconButton(icon: const Icon(Icons.logout), onPressed: widget.onLogout),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _createGroupDialog,
              icon: const Icon(Icons.group_add),
              label: const Text('Nuevo grupo'),
            )
          : null,
      body: Column(
        children: [
          if (!_isOnline)
            Container(
              width: double.infinity,
              color: Colors.red.shade700,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: const Text(
                'Sin conexión — Mostrando datos locales (SQLite). Escritura deshabilitada.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          if (_usdToEurRate != null)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.primaryContainer,
              padding: const EdgeInsets.all(10),
              child: Text(
                'Tasa en vivo (Frankfurter API): 1 USD = ${_usdToEurRate!.toStringAsFixed(4)} EUR',
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Error: $_error'),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadData,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    : _groups.isEmpty
                        ? const Center(
                            child: Text('No hay grupos registrados todavía.'),
                          )
                        : ListView.builder(
                            itemCount: _groups.length,
                            itemBuilder: (_, i) {
                              final g = _groups[i];
                              final total =
                                  (g['total_amount'] as num?)?.toDouble() ??
                                      0.0;
                              final eur = _usdToEurRate != null
                                  ? total * _usdToEurRate!
                                  : null;
                              return ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.receipt_long),
                                ),
                                title: Text(g['name'] ?? 'Grupo'),
                                subtitle: Text(
                                  eur != null
                                      ? 'Equivalente: €${eur.toStringAsFixed(2)} EUR'
                                      : 'Moneda: USD',
                                ),
                                trailing: Text(
                                  '\$${total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GroupExpensesScreen(
                                      group: g,
                                      repo: _repo,
                                      usdToEurRate: _usdToEurRate,
                                      onExpenseAdded: _loadData,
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
  }
}

class GroupExpensesScreen extends StatefulWidget {
  final RegistroUI group;
  final SplitPayRepositoryImpl repo;
  final double? usdToEurRate;
  final VoidCallback onExpenseAdded;

  const GroupExpensesScreen({
    super.key,
    required this.group,
    required this.repo,
    required this.usdToEurRate,
    required this.onExpenseAdded,
  });

  @override
  State<GroupExpensesScreen> createState() => _GroupExpensesScreenState();
}

class _GroupExpensesScreenState extends State<GroupExpensesScreen> {
  List<RegistroUI> _expenses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _loading = true);
    try {
      final list = await widget.repo.getExpensesByGroup(widget.group['id']);
      if (mounted) setState(() => _expenses = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addExpenseDialog() async {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar gasto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Descripción'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monto en USD'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
              if (descCtrl.text.trim().isEmpty || amount <= 0) return;
              Navigator.pop(ctx);
              try {
                await widget.repo.addExpense(widget.group['id'], {
                  'id': DateTime.now().millisecondsSinceEpoch.toString(),
                  'group_id': widget.group['id'],
                  'description': descCtrl.text.trim(),
                  'amount': amount,
                  'currency': 'USD',
                  'created_at': DateTime.now().toIso8601String(),
                });
                widget.onExpenseAdded();
                _loadExpenses();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.group['name'] ?? 'Gastos del grupo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExpenseDialog,
        icon: const Icon(Icons.add),
        label: const Text('Agregar gasto'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _expenses.isEmpty
              ? const Center(child: Text('No hay gastos registrados todavía.'))
              : ListView.builder(
                  itemCount: _expenses.length,
                  itemBuilder: (_, i) {
                    final exp = _expenses[i];
                    final amount = (exp['amount'] as num?)?.toDouble() ?? 0.0;
                    final eur = widget.usdToEurRate != null
                        ? amount * widget.usdToEurRate!
                        : null;
                    return ListTile(
                      leading: const Icon(Icons.attach_money),
                      title: Text(exp['description'] ?? ''),
                      subtitle: Text(
                        eur != null
                            ? 'Equivalente: €${eur.toStringAsFixed(2)} EUR'
                            : 'USD',
                      ),
                      trailing: Text(
                        '\$${amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
    );
  }
}
