import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/network/network_info.dart';
import 'core/notifications/notification_service.dart';
import 'core/storage/secure_storage_service.dart';
import 'data/datasources/local/local_database_service.dart';
import 'data/datasources/remote/auth_remote_datasource.dart';
import 'data/datasources/remote/frankfurter_api_service.dart';
import 'data/repositories/splitpay_repository_impl.dart';
import 'firebase_options.dart';
import 'screens/group_detail_screen.dart';
import 'screens/register_expense_screen.dart';

typedef GrupoMap = Map<String, dynamic>;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  await NotificationService.initialize();
  runApp(const SplitPayApp());
}

class SplitPayApp extends StatelessWidget {
  const SplitPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Split Pay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF7F7FB),
        colorSchemeSeed: const Color(0xFF6C3FE8),
        useMaterial3: true,
      ),
      home: const AuthGateScreen(),
    );
  }
}

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});
  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  final _secureStorage = SecureStorageService();
  bool _loading = true;
  bool _loggedIn = false;
  String _role = 'admin';

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final session = await _secureStorage.getSession();
    if (!mounted) return;
    setState(() {
      _loggedIn = session['token'] != null && session['token']!.isNotEmpty;
      _role = session['role'] ?? 'admin';
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_loggedIn) {
      return SummaryHomeScreen(
        role: _role,
        onLogout: () async {
          await AuthRemoteDatasource().logout();
          _checkSession();
        },
      );
    }
    return StyledLoginScreen(onAuthSuccess: _checkSession);
  }
}

class StyledLoginScreen extends StatefulWidget {
  final VoidCallback onAuthSuccess;
  const StyledLoginScreen({super.key, required this.onAuthSuccess});
  @override
  State<StyledLoginScreen> createState() => _StyledLoginScreenState();
}

class _StyledLoginScreenState extends State<StyledLoginScreen> {
  final _auth = AuthRemoteDatasource();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _isRegister = false;
  String _selectedRole = 'admin';
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isRegister) {
        await _auth.register(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
          role: _selectedRole,
        );
      } else {
        await _auth.login(email: _emailCtrl.text, password: _passCtrl.text);
      }
      widget.onAuthSuccess();
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8A5CF6), Color(0xFF5D32D6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 42),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Split Pay', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Color(0xFF25243A))),
                  const SizedBox(height: 6),
                  const Text('Organiza tus gastos compartidos', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Color(0xFF777687))),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFE9E7F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(_isRegister ? 'Crear cuenta' : 'Iniciar sesión', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF25243A))),
                        const SizedBox(height: 20),
                        if (_isRegister) ...[
                          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nombre completo', prefixIcon: Icon(Icons.person_outline_rounded))),
                          const SizedBox(height: 14),
                        ],
                        TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.email_outlined))),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passCtrl,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                          ),
                        ),
                        if (_isRegister) ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            value: _selectedRole,
                            decoration: const InputDecoration(labelText: 'Rol', prefixIcon: Icon(Icons.admin_panel_settings_outlined)),
                            items: const [
                              DropdownMenuItem(value: 'admin', child: Text('Administrador (admin)')),
                              DropdownMenuItem(value: 'miembro', child: Text('Miembro')),
                            ],
                            onChanged: (v) => setState(() => _selectedRole = v ?? 'admin'),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(_error!, style: const TextStyle(color: Color(0xFFC63E55))),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _busy ? null : _submit,
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C3FE8), foregroundColor: Colors.white),
                            child: _busy ? const CircularProgressIndicator(color: Colors.white) : Text(_isRegister ? 'Registrarme' : 'Ingresar'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _isRegister = !_isRegister),
                          child: Text(_isRegister ? '¿Ya tienes cuenta? Inicia sesión' : '¿No tienes cuenta? Regístrate aquí'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SummaryHomeScreen extends StatefulWidget {
  final String role;
  final VoidCallback onLogout;
  const SummaryHomeScreen({super.key, required this.role, required this.onLogout});
  @override
  State<SummaryHomeScreen> createState() => _SummaryHomeScreenState();
}

class _SummaryHomeScreenState extends State<SummaryHomeScreen> {
  final _repo = SplitPayRepositoryImpl(localDb: LocalDatabaseService(), networkInfo: NetworkInfo());
  final _api = FrankfurterApiService();
  List<GrupoMap> _groups = [];
  String _targetCurrency = 'COP';
  final Map<String, double> _liveRates = {};
  bool _isLiveApi = false;
  bool _loading = true;

  final List<String> _baseCurrencies = ['USD', 'EUR', 'CHF', 'GBP', 'MXN'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final target = prefs.getString('default_currency') ?? 'COP';

    final Map<String, double> fetchedRates = {};
    bool anyLive = false;

    for (final base in _baseCurrencies) {
      if (base == target) {
        fetchedRates[base] = 1.0;
      } else {
        final res = await _api.getExchangeRate(from: base, to: target);
        fetchedRates[base] = res.rate;
        if (res.rate > 0) anyLive = true;
      }
    }

    List<GrupoMap> groups = [];
    try {
      groups = await _repo.getGroups();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _targetCurrency = target;
      _liveRates
        ..clear()
        ..addAll(fetchedRates);
      _isLiveApi = anyLive;
      _groups = groups;
      _loading = false;
    });
  }

  Future<void> _changeCurrency(String newCurrency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_currency', newCurrency);
    await _loadData();
  }

  Future<void> _showCreateGroupDialog() async {
    final nameCtrl = TextEditingController();
    final memberCtrl = TextEditingController();
    String groupCurrency = 'COP';
    final List<String> members = [];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Crear nuevo viaje / grupo', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del viaje o grupo',
                    hintText: 'Ej. Paseo a Guatapé',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: groupCurrency,
                  decoration: const InputDecoration(labelText: 'Moneda', prefixIcon: Icon(Icons.payments_outlined)),
                  items: const [
                    DropdownMenuItem(value: 'COP', child: Text('Peso colombiano (COP)')),
                    DropdownMenuItem(value: 'USD', child: Text('Dólar (USD)')),
                    DropdownMenuItem(value: 'EUR', child: Text('Euro (EUR)')),
                    DropdownMenuItem(value: 'CHF', child: Text('Franco suizo (CHF)')),
                  ],
                  onChanged: (v) => setDialogState(() => groupCurrency = v ?? 'COP'),
                ),
                const SizedBox(height: 14),
                const Text('Integrantes del grupo:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: memberCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Ej. Anderson',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C3FE8), foregroundColor: Colors.white),
                      onPressed: () {
                        final m = memberCtrl.text.trim();
                        if (m.isNotEmpty && !members.contains(m)) {
                          setDialogState(() {
                            members.add(m);
                            memberCtrl.clear();
                          });
                        }
                      },
                      child: const Text('Agregar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: members
                      .map((m) => Chip(
                            label: Text(m),
                            onDeleted: () => setDialogState(() => members.remove(m)),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C3FE8), foregroundColor: Colors.white),
              onPressed: () async {
                final title = nameCtrl.text.trim();
                if (title.isEmpty) return;
                final newGroup = <String, dynamic>{
                  'id': 'grp_${DateTime.now().millisecondsSinceEpoch}',
                  'name': title,
                  'currency': groupCurrency,
                  'members': List<String>.from(members),
                  'created_at': DateTime.now().toIso8601String(),
                };
                Navigator.pop(ctx);
                setState(() => _groups.insert(0, newGroup));
                try {
                  await _repo.createGroup(newGroup);
                } catch (_) {}
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Viaje "$title" creado correctamente.')),
                  );
                }
              },
              child: const Text('Guardar viaje'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25243A),
        elevation: 0,
        title: Text('Resumen (${widget.role})', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          DropdownButton<String>(
            value: _targetCurrency,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'COP', child: Text('COP', style: TextStyle(fontWeight: FontWeight.w700))),
              DropdownMenuItem(value: 'USD', child: Text('USD', style: TextStyle(fontWeight: FontWeight.w700))),
              DropdownMenuItem(value: 'EUR', child: Text('EUR', style: TextStyle(fontWeight: FontWeight.w700))),
              DropdownMenuItem(value: 'CHF', child: Text('CHF', style: TextStyle(fontWeight: FontWeight.w700))),
            ],
            onChanged: (v) { if (v != null) _changeCurrency(v); },
          ),
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: widget.onLogout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
                  children: [
                    const Text('¡Hola! 👋', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Color(0xFF25243A))),
                    const SizedBox(height: 12),

                    // Tarjeta de tasas en vivo con nombre explícito de Frankfurter API
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE8E6F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDE7FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.currency_exchange_rounded, size: 15, color: Color(0xFF6C3FE8)),
                                    SizedBox(width: 6),
                                    Text(
                                      'Frankfurter API (api.frankfurter.app)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF6C3FE8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _isLiveApi ? const Color(0xFFEAF8F1) : const Color(0xFFFFF4E5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _isLiveApi ? '● EN VIVO' : '● RESPALDO',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: _isLiveApi ? const Color(0xFF2E8B62) : const Color(0xFFB26A00),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Actualizar tasas',
                                icon: const Icon(Icons.refresh_rounded, size: 20, color: Color(0xFF6C3FE8)),
                                onPressed: _loadData,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _baseCurrencies.map((base) {
                              final rate = _liveRates[base] ?? 1.0;
                              final formatted = _targetCurrency == 'COP'
                                  ? rate.toStringAsFixed(0)
                                  : rate.toStringAsFixed(3);
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F7FB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE8E6F0)),
                                ),
                                child: Text(
                                  '1 $base = $formatted $_targetCurrency',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF25243A),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF8050EA), Color(0xFF5D31D2)]),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Grupos activos', style: TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text('${_groups.length} viajes registrados', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          const Text('Toca un grupo para ver gastos e integrantes', style: TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Mis grupos', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF25243A))),
                        if (widget.role == 'admin')
                          TextButton.icon(
                            onPressed: _showCreateGroupDialog,
                            icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF6C3FE8)),
                            label: const Text('Crear grupo', style: TextStyle(color: Color(0xFF6C3FE8), fontWeight: FontWeight.w700)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ..._groups.map((g) {
                      final id = g['id']?.toString() ?? 'general';
                      final name = g['name']?.toString() ?? 'Grupo';
                      final currency = g['currency']?.toString() ?? 'COP';
                      final members = (g['members'] is List)
                          ? (g['members'] as List).map((e) => e.toString()).toList()
                          : <String>[];

                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE8E7EF))),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Color(0xFFF0E8FF), child: Icon(Icons.groups_rounded, color: Color(0xFF5E4C8D))),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${members.length} integrantes • Moneda: $currency'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GroupDetailScreen(
                                groupId: id,
                                groupName: name,
                                currency: currency,
                                members: members,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF6C3FE8),
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RegisterExpenseScreen(
              groupId: _groups.isNotEmpty ? _groups.first['id']?.toString() : 'general',
              groupName: _groups.isNotEmpty ? _groups.first['name']?.toString() : 'General',
              defaultCurrency: _targetCurrency,
              initialMembers: (_groups.isNotEmpty && _groups.first['members'] is List)
                  ? (_groups.first['members'] as List).map((e) => e.toString()).toList()
                  : <String>[],
            ),
          ),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Registrar gasto', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

