import 'package:flutter/material.dart';
import '../core/network/network_info.dart';
import '../data/datasources/local/local_database_service.dart';
import '../data/datasources/remote/frankfurter_api_service.dart';
import '../data/repositories/splitpay_repository_impl.dart';
import 'expense_detail_screen.dart';
import 'register_expense_screen.dart';

typedef GastoMap = Map<String, dynamic>;

class GroupDetailScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String currency;
  final List<String> members;

  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    this.currency = 'COP',
    this.members = const [],
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  final _repo = SplitPayRepositoryImpl(
    localDb: LocalDatabaseService(),
    networkInfo: NetworkInfo(),
  );
  final _api = FrankfurterApiService();

  List<GastoMap> _expenses = [];
  late List<String> _members;
  final Map<String, double> _ratesToGroupCurrency = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _members = List<String>.from(widget.members);
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _loading = true);
    final items = await _repo.getExpensesByGroup(widget.groupId);
    final memberSet = <String>{..._members};
    final currencies = <String>{};

    for (final e in items) {
      final isSettlement = e['type']?.toString() == 'settlement';
      if (isSettlement) {
        final fromP = e['from_member']?.toString() ?? '';
        final toP = e['to_member']?.toString() ?? '';
        if (fromP.isNotEmpty) memberSet.add(fromP);
        if (toP.isNotEmpty) memberSet.add(toP);
      } else {
        final payer = e['paid_by']?.toString() ?? '';
        if (payer.isNotEmpty) memberSet.add(payer);
        if (e['participants'] is List) {
          for (final p in (e['participants'] as List)) {
            if (p.toString().isNotEmpty) memberSet.add(p.toString());
          }
        }
      }
      final curr = e['currency']?.toString() ?? widget.currency;
      currencies.add(curr);
    }

    for (final curr in currencies) {
      if (curr == widget.currency) {
        _ratesToGroupCurrency[curr] = 1.0;
      } else {
        final res = await _api.getExchangeRate(from: curr, to: widget.currency);
        _ratesToGroupCurrency[curr] = res.rate;
      }
    }

    if (!mounted) return;
    setState(() {
      _expenses = items;
      _members = memberSet.toList();
      _loading = false;
    });
  }

  Future<void> _addMemberDialog() async {
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Agregar integrante', style: TextStyle(fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Nombre del integrante',
            prefixIcon: Icon(Icons.person_add_rounded),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C3FE8), foregroundColor: Colors.white),
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty && !_members.contains(name)) {
                setState(() => _members.add(name));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSettlementDialog({String? preselectedFrom, String? preselectedTo, double? suggestedAmount}) async {
    if (_members.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Necesitas al menos 2 integrantes para registrar un abono.')),
      );
      return;
    }

    String fromMember = (preselectedFrom != null && _members.contains(preselectedFrom))
        ? preselectedFrom
        : _members.first;
    String toMember = (preselectedTo != null && _members.contains(preselectedTo) && preselectedTo != fromMember)
        ? preselectedTo
        : _members.firstWhere((m) => m != fromMember);
    String currency = widget.currency;

    final amountCtrl = TextEditingController(
      text: (suggestedAmount != null && suggestedAmount > 0)
          ? (widget.currency == 'COP' ? suggestedAmount.toStringAsFixed(0) : suggestedAmount.toStringAsFixed(2))
          : '',
    );

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Registrar abono entre integrantes', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Este abono se descuenta directamente de lo que debe quien paga a quien recibe.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF777687)),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: fromMember,
                  decoration: const InputDecoration(
                    labelText: '¿Quién abona?',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  items: _members
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setDialogState(() {
                      fromMember = v;
                      if (toMember == fromMember) {
                        toMember = _members.firstWhere((m) => m != fromMember);
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: toMember,
                  decoration: const InputDecoration(
                    labelText: '¿A quién le abona?',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  items: _members
                      .where((m) => m != fromMember)
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => toMember = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto del abono',
                    hintText: 'Ej. 100',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: currency,
                  decoration: const InputDecoration(
                    labelText: 'Moneda',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'COP', child: Text('Peso colombiano (COP)')),
                    DropdownMenuItem(value: 'USD', child: Text('Dólar (USD)')),
                    DropdownMenuItem(value: 'EUR', child: Text('Euro (EUR)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => currency = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E8B62), foregroundColor: Colors.white),
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
                if (amt <= 0 || fromMember == toMember) return;
                Navigator.pop(ctx);

                final now = DateTime.now();
                final formattedDate =
                    '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

                await _repo.addExpense(widget.groupId, {
                  'id': 'set_${now.millisecondsSinceEpoch}',
                  'group_id': widget.groupId,
                  'type': 'settlement',
                  'description': 'Abono de $fromMember a $toMember',
                  'amount': amt,
                  'currency': currency,
                  'from_member': fromMember,
                  'to_member': toMember,
                  'paid_by': fromMember,
                  'date': formattedDate,
                  'participants': [fromMember, toMember],
                  'created_at': now.toIso8601String(),
                  'synced': 1,
                });

                await _loadExpenses();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Abono de $fromMember a $toMember registrado.')),
                  );
                }
              },
              child: const Text('Guardar abono'),
            ),
          ],
        ),
      ),
    );
  }

  List<GastoMap> _calculateSettlements(Map<String, double> netBalances) {
    final List<GastoMap> debtors = [];
    final List<GastoMap> creditors = [];

    netBalances.forEach((person, balance) {
      if (balance < -0.01) {
        debtors.add({'name': person, 'amount': -balance});
      } else if (balance > 0.01) {
        creditors.add({'name': person, 'amount': balance});
      }
    });

    final List<GastoMap> settlements = [];
    int i = 0;
    int j = 0;
    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final pay = (debtor['amount'] as double) < (creditor['amount'] as double)
          ? (debtor['amount'] as double)
          : (creditor['amount'] as double);

      if (pay > 0.01) {
        settlements.add({
          'from': debtor['name'],
          'to': creditor['name'],
          'amount': pay,
        });
      }

      debtor['amount'] = (debtor['amount'] as double) - pay;
      creditor['amount'] = (creditor['amount'] as double) - pay;

      if ((debtor['amount'] as double) <= 0.01) i++;
      if ((creditor['amount'] as double) <= 0.01) j++;
    }
    return settlements;
  }

  String _formatMoney(double value) {
    return widget.currency == 'COP' ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    double totalExpenses = 0;
    final Map<String, double> paidByPerson = {for (final m in _members) m: 0.0};
    final Map<String, double> owedShareByPerson = {for (final m in _members) m: 0.0};
    final Map<String, double> settlementDeltaByPerson = {for (final m in _members) m: 0.0};

    // Desglose de cada gasto para mostrar cuánto toca a cada participante hacia quien pagó
    final List<GastoMap> perExpenseBreakdown = [];

    for (final e in _expenses) {
      final rawAmt = (e['amount'] as num?)?.toDouble() ?? 0.0;
      final curr = e['currency']?.toString() ?? widget.currency;
      final rate = _ratesToGroupCurrency[curr] ?? 1.0;
      final amtInGroupCurrency = rawAmt * rate;
      final isSettlement = e['type']?.toString() == 'settlement';

      if (isSettlement) {
        final fromP = e['from_member']?.toString() ?? '';
        final toP = e['to_member']?.toString() ?? '';
        if (fromP.isNotEmpty) {
          settlementDeltaByPerson[fromP] = (settlementDeltaByPerson[fromP] ?? 0.0) + amtInGroupCurrency;
        }
        if (toP.isNotEmpty) {
          settlementDeltaByPerson[toP] = (settlementDeltaByPerson[toP] ?? 0.0) - amtInGroupCurrency;
        }
      } else {
        final payer = e['paid_by']?.toString() ?? '';
        final title = e['description']?.toString() ?? 'Gasto';
        final parts = (e['participants'] is List && (e['participants'] as List).isNotEmpty)
            ? (e['participants'] as List).map((x) => x.toString()).toList()
            : _members;

        totalExpenses += amtInGroupCurrency;

        if (payer.isNotEmpty) {
          paidByPerson[payer] = (paidByPerson[payer] ?? 0.0) + amtInGroupCurrency;
        }

        if (parts.isNotEmpty) {
          final splitAmount = amtInGroupCurrency / parts.length;
          final List<String> lines = [];
          for (final p in parts) {
            owedShareByPerson[p] = (owedShareByPerson[p] ?? 0.0) + splitAmount;
            if (payer.isNotEmpty && p != payer) {
              final amtStr = curr == 'COP' ? splitAmount.toStringAsFixed(0) : splitAmount.toStringAsFixed(2);
              lines.add('$p le corresponde \$$amtStr $curr hacia $payer');
            }
          }
          perExpenseBreakdown.add({
            'title': title,
            'payer': payer,
            'lines': lines,
          });
        }
      }
    }

    final Map<String, double> netBalances = {
      for (final m in _members)
        m: (paidByPerson[m] ?? 0.0) - (owedShareByPerson[m] ?? 0.0) + (settlementDeltaByPerson[m] ?? 0.0),
    };
    final settlements = _calculateSettlements(netBalances);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25243A),
        elevation: 0,
        title: Text(widget.groupName, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Registrar abono',
            icon: const Icon(Icons.handshake_outlined),
            onPressed: () => _showSettlementDialog(),
          ),
          IconButton(
            tooltip: 'Agregar integrante',
            icon: const Icon(Icons.person_add_alt_1_rounded),
            onPressed: _addMemberDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8050EA), Color(0xFF5D31D2)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(17),
                              ),
                              child: const Icon(Icons.groups_rounded, color: Colors.white, size: 31),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.groupName,
                                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${_members.length} integrantes • Gastos: \$${_formatMoney(totalExpenses)} ${widget.currency}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Gastos y abonos',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF25243A)),
                          ),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => _showSettlementDialog(),
                                icon: const Icon(Icons.handshake_outlined, color: Color(0xFF2E8B62)),
                                label: const Text('Abonar', style: TextStyle(color: Color(0xFF2E8B62), fontWeight: FontWeight.w700)),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  final updatedMembers = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RegisterExpenseScreen(
                                        groupId: widget.groupId,
                                        groupName: widget.groupName,
                                        defaultCurrency: widget.currency,
                                        initialMembers: _members,
                                      ),
                                    ),
                                  );
                                  if (updatedMembers is List<String>) {
                                    setState(() => _members = updatedMembers);
                                  }
                                  _loadExpenses();
                                },
                                icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF6C3FE8)),
                                label: const Text('Nuevo gasto', style: TextStyle(color: Color(0xFF6C3FE8), fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_expenses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE8E6F0)),
                          ),
                          child: const Center(
                            child: Text('Aún no hay movimientos en este viaje. Toca "Nuevo gasto" o "Abonar".'),
                          ),
                        )
                      else
                        ..._expenses.map((e) {
                          final isSettlement = e['type']?.toString() == 'settlement';
                          final title = e['description']?.toString() ?? 'Movimiento';
                          final date = e['date']?.toString() ?? '';
                          final amt = (e['amount'] as num?)?.toDouble() ?? 0.0;
                          final curr = e['currency']?.toString() ?? widget.currency;

                          if (isSettlement) {
                            final fromP = e['from_member']?.toString() ?? '';
                            final toP = e['to_member']?.toString() ?? '';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3FBF7),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: const Color(0xFFC8EBD9)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDDF4E9),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.handshake_rounded, color: Color(0xFF2E8B62)),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Abono: $fromP → $toP', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF25243A))),
                                        const SizedBox(height: 3),
                                        Text('Descuenta deuda entre integrantes • $date', style: const TextStyle(fontSize: 12, color: Color(0xFF2E8B62))),
                                      ],
                                    ),
                                  ),
                                  Text('\$${amt.toStringAsFixed(0)} $curr', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF2E8B62))),
                                ],
                              ),
                            );
                          }

                          final payer = e['paid_by']?.toString() ?? '';
                          final parts = (e['participants'] is List && (e['participants'] as List).isNotEmpty)
                              ? (e['participants'] as List).map((x) => x.toString()).toList()
                              : _members;
                          final perPerson = parts.isNotEmpty ? amt / parts.length : amt;
                          final perPersonStr = curr == 'COP' ? perPerson.toStringAsFixed(0) : perPerson.toStringAsFixed(2);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ExpenseDetailScreen(
                                        description: title,
                                        amount: '\$${amt.toStringAsFixed(0)}',
                                        currency: curr,
                                        date: date,
                                        payer: payer,
                                        participants: parts,
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: const Color(0xFFE8E6F0)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF0E8FF),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF66518F)),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF25243A))),
                                            const SizedBox(height: 3),
                                            Text('Pagó: $payer • $date', style: const TextStyle(fontSize: 12, color: Color(0xFF777687))),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Dividido entre ${parts.length}: \$$perPersonStr $curr c/u',
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF6C3FE8), fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text('\$${amt.toStringAsFixed(0)} $curr', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF9B9AA7)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),

                      if (perExpenseBreakdown.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const Text(
                          'Detalle por gasto: cuánto toca a cada uno',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF25243A)),
                        ),
                        const SizedBox(height: 10),
                        ...perExpenseBreakdown.map((item) {
                          final lines = (item['lines'] as List?)?.map((x) => x.toString()).toList() ?? <String>[];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE8E6F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item['title']} (Pagó ${item['payer']})',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF25243A)),
                                ),
                                const SizedBox(height: 6),
                                if (lines.isEmpty)
                                  const Text('Solo participó quien pagó.', style: TextStyle(fontSize: 12.5, color: Color(0xFF777687)))
                                else
                                  ...lines.map((line) => Padding(
                                        padding: const EdgeInsets.only(bottom: 3),
                                        child: Text('• $line', style: const TextStyle(fontSize: 13, color: Color(0xFF4A495A))),
                                      )),
                              ],
                            ),
                          );
                        }),
                      ],

                      if (settlements.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const Text(
                          'Total consolidado: ¿quién le paga a quién?',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF25243A)),
                        ),
                        const SizedBox(height: 10),
                        ...settlements.map((s) {
                          final fromName = s['from'].toString();
                          final toName = s['to'].toString();
                          final amountVal = s['amount'] as double;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4EFFF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFD9CCFF)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.swap_horiz_rounded, color: Color(0xFF6C3FE8)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(color: Color(0xFF25243A), fontSize: 14),
                                      children: [
                                        TextSpan(text: '$fromName ', style: const TextStyle(fontWeight: FontWeight.w800)),
                                        const TextSpan(text: 'le debe pagar a '),
                                        TextSpan(text: toName, style: const TextStyle(fontWeight: FontWeight.w800)),
                                      ],
                                    ),
                                  ),
                                ),
                                Text(
                                  '\$${_formatMoney(amountVal)} ${widget.currency}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF6C3FE8), fontSize: 15),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () => _showSettlementDialog(
                                    preselectedFrom: fromName,
                                    preselectedTo: toName,
                                    suggestedAmount: amountVal,
                                  ),
                                  child: const Text('Abonar', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF6C3FE8))),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Integrantes y balance',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF25243A)),
                          ),
                          TextButton.icon(
                            onPressed: _addMemberDialog,
                            icon: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF6C3FE8)),
                            label: const Text('Agregar', style: TextStyle(color: Color(0xFF6C3FE8), fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_members.isEmpty)
                        const Text('Agrega los integrantes del viaje para dividir los gastos.')
                      else
                        ..._members.map((m) {
                          final paid = paidByPerson[m] ?? 0.0;
                          final share = owedShareByPerson[m] ?? 0.0;
                          final net = netBalances[m] ?? 0.0;
                          final isPositive = net >= -0.01;
                          final statusColor = net.abs() <= 0.01
                              ? const Color(0xFF777687)
                              : (isPositive ? const Color(0xFF2E8B62) : const Color(0xFFC63E55));
                          final statusLabel = net.abs() <= 0.01
                              ? 'Al día'
                              : (isPositive
                                  ? 'Le deben \$${_formatMoney(net)}'
                                  : 'Debe \$${_formatMoney(-net)}');

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE8E6F0)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: const Color(0xFFEDE7FF),
                                  foregroundColor: const Color(0xFF6C3FE8),
                                  child: Text(m.substring(0, 1).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(m, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF25243A), fontSize: 15)),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Pagó: \$${_formatMoney(paid)} • Su parte: \$${_formatMoney(share)}',
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF777687)),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(fontWeight: FontWeight.w800, color: statusColor, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
