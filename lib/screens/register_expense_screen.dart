import 'package:flutter/material.dart';
import '../core/network/network_info.dart';
import '../data/datasources/local/local_database_service.dart';
import '../data/repositories/splitpay_repository_impl.dart';

class RegisterExpenseScreen extends StatefulWidget {
  final String? groupId;
  final String? groupName;
  final String defaultCurrency;
  final List<String> initialMembers;

  const RegisterExpenseScreen({
    super.key,
    this.groupId,
    this.groupName,
    this.defaultCurrency = 'COP',
    this.initialMembers = const [],
  });

  @override
  State<RegisterExpenseScreen> createState() => _RegisterExpenseScreenState();
}

class _RegisterExpenseScreenState extends State<RegisterExpenseScreen> {
  final _repo = SplitPayRepositoryImpl(
    localDb: LocalDatabaseService(),
    networkInfo: NetworkInfo(),
  );
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _newMemberController = TextEditingController();

  late String _selectedCurrency;
  String? _selectedPayer;
  String _selectedDate = '05/12/2026';
  bool _saving = false;

  late List<String> _participants;
  late Set<String> _selectedParticipants;

  @override
  void initState() {
    super.initState();
    _selectedCurrency = widget.defaultCurrency;
    _participants = List<String>.from(widget.initialMembers);
    _selectedParticipants = Set<String>.from(_participants);
    if (_participants.isNotEmpty) {
      _selectedPayer = _participants.first;
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _newMemberController.dispose();
    super.dispose();
  }

  void _addParticipant() {
    final name = _newMemberController.text.trim();
    if (name.isEmpty) return;
    if (!_participants.contains(name)) {
      setState(() {
        _participants.add(name);
        _selectedParticipants.add(name);
        _selectedPayer ??= name;
        _newMemberController.clear();
      });
    }
  }

  Future<void> _selectDate() async {
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (selectedDate == null) return;
    setState(() {
      _selectedDate =
          '${selectedDate.day.toString().padLeft(2, '0')}/'
          '${selectedDate.month.toString().padLeft(2, '0')}/'
          '${selectedDate.year}';
    });
  }

  Future<void> _saveExpense() async {
    final desc = _descriptionController.text.trim();
    final amount = double.tryParse(_amountController.text.trim().replaceAll(',', '.')) ?? 0.0;

    if (desc.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa una descripción y un valor mayor a 0.')),
      );
      return;
    }
    if (_selectedPayer == null || _selectedParticipants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos un integrante y selecciona quién pagó.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final gid = widget.groupId ?? 'general';
      await _repo.addExpense(gid, {
        'id': 'exp_${DateTime.now().millisecondsSinceEpoch}',
        'group_id': gid,
        'description': desc,
        'amount': amount,
        'currency': _selectedCurrency,
        'paid_by': _selectedPayer!,
        'date': _selectedDate,
        'participants': _selectedParticipants.toList(),
        'created_at': DateTime.now().toIso8601String(),
        'synced': 1,
      });

      if (!mounted) return;
      Navigator.pop(context, _participants);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF25243A),
        elevation: 0,
        title: Text(
          widget.groupName != null ? 'Gasto en ${widget.groupName}' : 'Registrar gasto',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              children: [
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE8E6F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Información del gasto',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF25243A)),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _descriptionController,
                          decoration: InputDecoration(
                            labelText: 'Descripción',
                            hintText: 'Ej. Transporte o Alimentación',
                            prefixIcon: const Icon(Icons.receipt_long_outlined),
                            filled: true,
                            fillColor: const Color(0xFFF8F7FC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _amountController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Valor',
                            hintText: '120000',
                            prefixIcon: const Icon(Icons.attach_money_rounded),
                            filled: true,
                            fillColor: const Color(0xFFF8F7FC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: _selectedCurrency,
                          decoration: InputDecoration(
                            labelText: 'Moneda',
                            prefixIcon: const Icon(Icons.payments_outlined),
                            filled: true,
                            fillColor: const Color(0xFFF8F7FC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'COP', child: Text('Peso colombiano (COP)')),
                            DropdownMenuItem(value: 'USD', child: Text('Dólar estadounidense (USD)')),
                            DropdownMenuItem(value: 'EUR', child: Text('Euro (EUR)')),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _selectedCurrency = value);
                          },
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          onTap: _selectDate,
                          borderRadius: BorderRadius.circular(15),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Fecha',
                              prefixIcon: const Icon(Icons.calendar_today_outlined),
                              filled: true,
                              fillColor: const Color(0xFFF8F7FC),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                            ),
                            child: Text(_selectedDate, style: const TextStyle(color: Color(0xFF25243A), fontSize: 16)),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Integrantes del gasto',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF25243A)),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newMemberController,
                                onSubmitted: (_) => _addParticipant(),
                                decoration: InputDecoration(
                                  hintText: 'Nombre del integrante...',
                                  prefixIcon: const Icon(Icons.person_add_alt_1_rounded),
                                  filled: true,
                                  fillColor: const Color(0xFFF8F7FC),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _addParticipant,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6C3FE8),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: const Text('Agregar'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_participants.isNotEmpty) ...[
                          const Text(
                            '¿Quién pagó?',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF25243A)),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _participants.contains(_selectedPayer) ? _selectedPayer : _participants.first,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                              filled: true,
                              fillColor: const Color(0xFFF8F7FC),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                            ),
                            items: _participants.map((person) => DropdownMenuItem(value: person, child: Text(person))).toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => _selectedPayer = value);
                            },
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            '¿Entre quiénes se divide?',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF25243A)),
                          ),
                          ..._participants.map((person) {
                            return CheckboxListTile(
                              value: _selectedParticipants.contains(person),
                              onChanged: (selected) {
                                setState(() {
                                  if (selected == true) {
                                    _selectedParticipants.add(person);
                                  } else {
                                    _selectedParticipants.remove(person);
                                  }
                                });
                              },
                              title: Text(person),
                              secondary: IconButton(
                                icon: const Icon(Icons.close, size: 18, color: Color(0xFF888796)),
                                onPressed: () {
                                  setState(() {
                                    _participants.remove(person);
                                    _selectedParticipants.remove(person);
                                    if (_selectedPayer == person) {
                                      _selectedPayer = _participants.isNotEmpty ? _participants.first : null;
                                    }
                                  });
                                },
                              ),
                              contentPadding: EdgeInsets.zero,
                              activeColor: const Color(0xFF6C3FE8),
                              controlAffinity: ListTileControlAffinity.leading,
                            );
                          }),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _saveExpense,
                            icon: const Icon(Icons.check_circle_outline_rounded),
                            label: Text(
                              _saving ? 'Guardando...' : 'Guardar gasto',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C3FE8),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                        ),
                      ],
                    ),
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
