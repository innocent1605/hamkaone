import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu.dart';
import '../../models/staff_account.dart';

/// Kelola Akun Staf (Admin): tambah staf, ubah PIN, aktif/nonaktif.
class StaffPage extends StatelessWidget {
  const StaffPage({super.key});

  Future<void> _dialog(BuildContext context, {StaffAccount? staff}) async {
    final store = context.read<AppStore>();
    final c = context.hk;
    final name = TextEditingController();
    final pin = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: c.bg,
          title: Text(staff == null ? 'Tambah staf' : 'Ubah PIN ${staff.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (staff == null) HkTextField(label: 'Nama staf', controller: name),
              HkTextField(label: 'PIN (4 sampai 6 digit)', controller: pin, number: true, maxLength: 6),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: c.bad, fontSize: 13))),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            TextButton(
              onPressed: () {
                final e = staff == null ? store.addStaff(name.text, pin.text) : store.changePin(staff.id, pin.text);
                if (e != null) {
                  setS(() => error = e);
                  return;
                }
                Navigator.pop(ctx);
                toast(context, staff == null ? 'Staf ditambahkan' : 'PIN ${staff.name} diubah');
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    pin.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final c = context.hk;
    return hkPage(context, narrow: true, [
      PageHeader(
        title: 'Kelola Akun Staf',
        actions: [NeuIconButton(icon: Icons.person_add_alt, label: 'Tambah staf', onTap: () => _dialog(context))],
      ),
      for (final a in s.staff)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Opacity(
            opacity: a.active ? 1 : .65,
            child: NeuBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(a.name, style: hkText(context, size: 16, weight: FontWeight.w600))),
                      Tag(a.active ? 'Aktif' : 'Nonaktif', kind: a.active ? TagKind.ok : TagKind.bad),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('PIN ${'•' * a.pin.length} · Staf · Android / iOS', style: hkText(context, size: 13, muted: true)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: SoftButton('Ubah PIN', onPressed: () => _dialog(context, staff: a))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SoftButton(
                          a.active ? 'Nonaktifkan' : 'Aktifkan',
                          color: a.active ? c.bad : c.ok,
                          onPressed: () {
                            context.read<AppStore>().toggleStaff(a.id);
                            toast(context, '${a.name} ${a.active ? 'dinonaktifkan' : 'diaktifkan'}');
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
    ]);
  }
}
