import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final List<Transaction> transactions;
  final String userName;
  final Uint8List? profileImage;
  final Future<void> Function(String name) onChangeName;
  final Future<void> Function() onPickPhoto;
  final Future<void> Function() onRemovePhoto;
  final VoidCallback onOpenHome;
  final Future<void> Function() onReset;

  const ProfileScreen({
    super.key,
    required this.transactions,
    required this.userName,
    required this.profileImage,
    required this.onChangeName,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    required this.onOpenHome,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final currency = appCurrency();
    final income = transactions
        .where((tx) => tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final expense = transactions
        .where((tx) => !tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: TText('Profil')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          key: const Key('pick_profile_photo'),
                          onTap: () => onPickPhoto(),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(
                                  child: profileImage == null
                                      ? Center(
                                          child: TText(
                                            userName.trim().isEmpty
                                                ? 'P'
                                                : userName
                                                      .trim()
                                                      .substring(0, 1)
                                                      .toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        )
                                      : Image.memory(
                                          profileImage!,
                                          key: const Key(
                                            'profile_avatar_image',
                                          ),
                                          width: 64,
                                          height: 64,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Center(
                                            child: TText(
                                              userName.trim().isEmpty
                                                  ? 'P'
                                                  : userName
                                                        .trim()
                                                        .substring(0, 1)
                                                        .toUpperCase(),
                                              style: const TextStyle(
                                                fontSize: 26,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              Positioned(
                                right: -1,
                                bottom: -1,
                                child: Container(
                                  width: 23,
                                  height: 23,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.photo_camera_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TText(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              TText(
                                'Pengelola uang bulanan',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('edit_name_button'),
                          onPressed: () => _showEditName(context),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: TText('Ubah'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            backgroundColor: AppColors.primaryTint,
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: TText(
                            'Lokal',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('pick_profile_photo_button'),
                        onPressed: () => onPickPhoto(),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: TText(
                          profileImage == null
                              ? 'Unggah Foto Profil'
                              : 'Ubah Foto Profil',
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: cardShadow,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Transaksi',
                        value: '${transactions.length}',
                        color: AppColors.primary,
                      ),
                    ),
                    const _VerticalDivider(),
                    Expanded(
                      child: _MiniStat(
                        label: 'Masuk',
                        value: currency.format(income),
                        color: AppColors.income,
                      ),
                    ),
                    const _VerticalDivider(),
                    Expanded(
                      child: _MiniStat(
                        label: 'Keluar',
                        value: currency.format(expense),
                        color: AppColors.expense,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      title: TText('Bahasa'),
                      subtitle: TText('Pilih bahasa antarmuka'),
                    ),
                    _LanguageOption(
                      key: const Key('language_indonesian'),
                      label: 'Bahasa Indonesia',
                      locale: const Locale('id'),
                    ),
                    const Divider(height: 1, indent: 16, color: AppColors.border),
                    _LanguageOption(
                      key: const Key('language_english'),
                      label: 'English',
                      locale: const Locale('en'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    _MenuTile(
                      icon: Icons.edit_outlined,
                      title: 'Ubah Nama',
                      onTap: () => _showEditName(context),
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.border,
                    ),
                    if (profileImage != null) ...[
                      _MenuTile(
                        icon: Icons.no_photography_outlined,
                        title: 'Hapus Foto Profil',
                        color: AppColors.expense,
                        onTap: () => onRemovePhoto(),
                      ),
                      const Divider(
                        height: 1,
                        indent: 56,
                        color: AppColors.border,
                      ),
                    ],
                    _MenuTile(
                      icon: Icons.home_outlined,
                      title: 'Kembali ke Beranda',
                      onTap: onOpenHome,
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.border,
                    ),
                    _MenuTile(
                      icon: Icons.delete_outline_rounded,
                      title: 'Hapus Semua Data',
                      color: AppColors.expense,
                      onTap: () => onReset(),
                    ),
                    const Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.border,
                    ),
                    _MenuTile(
                      icon: Icons.info_outline_rounded,
                      title: 'Tentang Aplikasi',
                      onTap: () => _showAbout(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: TText(
                  'Catatan Uang • v2.0.0',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditName(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: userName),
    );
    if (result == null) return;
    await onChangeName(result);
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: TText('Tentang Aplikasi'),
        content: TText(
          'Aplikasi sederhana untuk mencatat uang masuk dan keluar bulanan. '
          'Setiap uang masuk menambah saldo, lalu pengeluaran akan '
          'menguranginya secara otomatis.\n\nSemua data disimpan secara lokal '
          'di perangkat Anda dan tidak dikirim ke mana pun.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: TText('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initialName;

  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama tidak boleh kosong');
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: TText('Ubah Nama'),
      content: TextField(
        key: const Key('name_field'),
        controller: _controller,
        autofocus: true,
        maxLength: 30,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          labelText: t('Nama'),
          hintText: t('Contoh: Andi'),
          errorText: _error,
          counterText: '',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: TText('Batal'),
        ),
        FilledButton(
          key: const Key('save_name_button'),
          onPressed: _save,
          child: TText('Simpan'),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: TText(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 3),
        TText(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: AppColors.border);
  }
}

class _LanguageOption extends StatelessWidget {
  final String label;
  final Locale locale;

  const _LanguageOption({
    super.key,
    required this.label,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final selected = AppLanguage.instance.locale == locale;
    return ListTile(
      onTap: () => AppLanguage.instance.setLocale(locale),
      title: TText(label),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
          : const Icon(Icons.circle_outlined, color: AppColors.textSecondary),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? color;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tileColor = color ?? AppColors.textPrimary;
    return ListTile(
      onTap: onTap,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tileColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 19, color: tileColor),
      ),
      title: TText(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: tileColor,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
      ),
    );
  }
}
