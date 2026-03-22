import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';

final addressesProvider = FutureProvider<List<Address>>((ref) async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return [];
  final response = await Supabase.instance.client
      .from('addresses')
      .select()
      .eq('user_id', user.id)
      .order('is_default', ascending: false);
  return (response as List).map((e) => Address.fromJson(e)).toList();
});

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes adresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddressForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
        backgroundColor: const Color(0xFF6C63FF),
      ),
      body: addressesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (addresses) => addresses.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_off_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('Aucune adresse enregistrée', style: TextStyle(color: Colors.grey, fontSize: 16)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: addresses.length,
                itemBuilder: (_, i) => _AddressTile(
                  address: addresses[i],
                  onDelete: () async {
                    await Supabase.instance.client.from('addresses').delete().eq('id', addresses[i].id);
                    ref.invalidate(addressesProvider);
                  },
                ),
              ),
      ),
    );
  }

  void _showAddressForm(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddressForm(onSaved: () => ref.invalidate(addressesProvider)),
    );
  }
}

class _AddressTile extends StatelessWidget {
  final Address address;
  final VoidCallback onDelete;

  const _AddressTile({required this.address, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: address.isDefault ? Border.all(color: const Color(0xFF6C63FF), width: 2) : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.location_on_outlined, color: Color(0xFF6C63FF)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(address.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C63FF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Défaut', style: TextStyle(color: Colors.white, fontSize: 10)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(address.fullName, style: const TextStyle(fontSize: 13)),
                Text(address.formatted, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _AddressForm extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _AddressForm({required this.onSaved});

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _addr1Ctrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nouvelle adresse', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nom complet'), validator: (v) => v!.isEmpty ? 'Requis' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Téléphone'), keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextFormField(controller: _addr1Ctrl, decoration: const InputDecoration(labelText: 'Adresse'), validator: (v) => v!.isEmpty ? 'Requis' : null),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(flex: 2, child: TextFormField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'Ville'), validator: (v) => v!.isEmpty ? 'Requis' : null)),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _postalCtrl, decoration: const InputDecoration(labelText: 'Code postal'), keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Requis' : null)),
            ]),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSaving ? null : () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _isSaving = true);
                final user = Supabase.instance.client.auth.currentUser!;
                await Supabase.instance.client.from('addresses').insert({
                  'user_id': user.id,
                  'full_name': _nameCtrl.text,
                  'phone': _phoneCtrl.text,
                  'address_line1': _addr1Ctrl.text,
                  'city': _cityCtrl.text,
                  'postal_code': _postalCtrl.text,
                });
                widget.onSaved();
                if (mounted) Navigator.pop(context);
              },
              child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Sauvegarder'),
            ),
          ],
        ),
      ),
    );
  }
}
