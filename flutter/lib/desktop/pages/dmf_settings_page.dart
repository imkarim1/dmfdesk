// DMFDesk: the settings screen from the mockup.
//
// One security decision lives here: the fixed password. It is off by default,
// it is the only way to accept a connection without the consent tap, and the
// one-time password stays on either way. Turning it on switches the approve
// mode to 'password' so the fixed password can connect unattended; the one-time
// password still waits for the tap (see dmf_needs_consent in
// src/server/connection.rs). Turning it off returns the device to the
// one-time password only and leaves the approve mode alone: approve mode
// 'click' would let a connection in with no password at all.

import 'package:flutter/material.dart';

import '../../common.dart';
import '../../consts.dart';
import '../../models/platform_model.dart';
import '../../models/server_model.dart';
import 'desktop_setting_page.dart';
import 'dmf_home_page.dart' show DmfPalette;

class DmfSettingsPage extends StatefulWidget {
  const DmfSettingsPage({Key? key}) : super(key: key);

  @override
  State<DmfSettingsPage> createState() => _DmfSettingsPageState();
}

class _DmfSettingsPageState extends State<DmfSettingsPage> {
  bool _permPasswordSet = false;
  bool _fixedOn = false;
  bool _daemonUp = true;
  String _approveMode = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final set =
        (await bind.mainGetCommon(key: "permanent-password-set")) == "true";
    final method = await bind.mainGetOption(key: kOptionVerificationMethod);
    final approve = await bind.mainGetOption(key: kOptionApproveMode);
    final daemonUp =
        bind.mainIsInstalled() && bind.mainIsInstalledDaemon(prompt: false);
    if (!mounted) return;
    setState(() {
      _permPasswordSet = set;
      _approveMode = approve;
      _daemonUp = daemonUp;
      // Never show the fixed password as on unless one is actually set: the
      // default verification method is 'both passwords' even with no password.
      _fixedOn = set &&
          (method == kUseBothPasswords || method == kUsePermanentPassword);
      _loading = false;
    });
  }

  /// A device left in approve mode 'click' accepts a connection without any
  /// password, so this screen has to be able to put it back on its own.
  bool get _needsRepair => _approveMode == 'click' && !_permPasswordSet;

  Future<void> _repair() async {
    await gFFI.serverModel.setApproveMode('both');
    await gFFI.serverModel.updatePasswordModel();
    await _load();
  }

  Future<void> _apply(bool on) async {
    final model = gFFI.serverModel;
    if (on) {
      await model.setVerificationMethod(kUseBothPasswords);
      await model.setApproveMode('password');
    } else {
      await model.setVerificationMethod(kUseTemporaryPassword);
    }
    await model.updatePasswordModel();
    await _load();
  }

  void _toggle(bool on) {
    if (on && !_permPasswordSet) {
      _askPassword();
      return;
    }
    _apply(on);
  }

  void _askPassword() {
    gFFI.dialogManager.show((setState, close, context) {
      return _DmfPasswordDialog(
        onClose: close,
        onSaved: () {
          _apply(true);
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = DmfPalette.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: p.bg,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: p.border),
                          ),
                          child: Icon(Icons.chevron_right_rounded,
                              size: 20, color: p.ink),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('الإعدادات',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: p.ink)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_loading)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: p.accent),
                        ),
                      ),
                    )
                  else ...[
                    if (!_daemonUp) ...[
                      _serviceLine(p),
                      const SizedBox(height: 12),
                    ],
                    if (_needsRepair) ...[
                      _repairCard(p),
                      const SizedBox(height: 12),
                    ],
                    _card(p, [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('كلمة مرور ثابتة',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: p.ink)),
                                const SizedBox(height: 4),
                                Text(
                                  'بتخلي الجهاز يقبل اتصال بالكلمة اللي انت بتحددها من غير ما توافق كل مرة. الكلمة المؤقتة بتفضل شغالة زي ما هي.',
                                  style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.75,
                                      color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: _fixedOn,
                            activeColor: p.accent,
                            onChanged: _toggle,
                          ),
                        ],
                      ),
                      if (_fixedOn) ...[
                        Divider(height: 26, color: p.border),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('كلمة المرور الثابتة',
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink)),
                                  const SizedBox(height: 2),
                                  Text(
                                    _permPasswordSet
                                        ? 'متعيّنة. 8 حروف على الأقل، وفيها حرف كبير وحرف صغير ورقم.'
                                        : 'لسه مش متعيّنة. 8 حروف على الأقل، وفيها حرف كبير وحرف صغير ورقم.',
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.7,
                                        color: p.muted),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _askPassword,
                              child: Text(
                                _permPasswordSet ? 'تغيير' : 'تعيين',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.accent),
                              ),
                            ),
                          ],
                        ),
                      ],
                      Divider(height: 26, color: p.border),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('كلمة المرور المؤقتة',
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.ink)),
                                const SizedBox(height: 2),
                                Text(
                                  'شغالة دايماً، بتتغير لوحدها، وبتشتغل مرة واحدة بس. الجلسة اللي بتتفتح بيها محتاجة موافقتك.',
                                  style: TextStyle(
                                      fontSize: 12,
                                      height: 1.7,
                                      color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: p.ok.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('مفعّلة',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: p.ok)),
                          ),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.warnBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.warn.withOpacity(0.35)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 17, color: p.warnInk),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'قبل ما تشغّلها ',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: p.warnInk),
                                  ),
                                  TextSpan(
                                    text:
                                        'أي حد معاه رقم الجهاز وكلمة المرور الثابتة يقدر يدخل من غير ما توافق. سيبها مقفولة إلا لو انت محتاج تدخل الجهاز وانت مش قدامه.',
                                    style: TextStyle(color: p.warnInk),
                                  ),
                                ],
                              ),
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.maybePop(context);
                        if (DesktopSettingPage.tabKeys.isNotEmpty) {
                          DesktopSettingPage.switch2page(SettingsTabKey.safety);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 15),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          children: [
                            Text('باقي الإعدادات',
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.ink)),
                            const Spacer(),
                            Icon(Icons.chevron_left_rounded,
                                size: 20, color: p.muted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _serviceLine(DmfPalette p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.warnBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.warn, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.power_settings_new_rounded,
                  size: 17, color: p.warnInk),
              const SizedBox(width: 8),
              Text('الخدمة مش شغالة',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.warnInk)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'من غير الخدمة مفيش حاجة تقدر تحفظ كلمة المرور. سطّبها من الزرار ده.',
            style: TextStyle(fontSize: 12.5, height: 1.8, color: p.warnInk),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                if (bind.mainIsInstalled()) {
                  bind.mainIsInstalledDaemon(prompt: true);
                } else {
                  bind.mainGotoInstall();
                }
                _load();
              },
              style: TextButton.styleFrom(
                backgroundColor: p.warn,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('سطّب',
                  style:
                      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _repairCard(DmfPalette p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.warnBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.warn, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_open_rounded, size: 17, color: p.warnInk),
              const SizedBox(width: 8),
              Text('الجهاز مفتوح من غير كلمة مرور',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.warnInk)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'الوضع اتغيّر قبل كده، ودلوقتي الجهاز بيقبل اتصال بموافقتك بس من غير كلمة مرور. رجّعه للوضع الآمن عشان الكلمة المؤقتة ترجع تشتغل.',
            style: TextStyle(fontSize: 12.5, height: 1.8, color: p.warnInk),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _repair,
              style: TextButton.styleFrom(
                backgroundColor: p.warn,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('رجّع الوضع الآمن',
                  style:
                      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(DmfPalette p, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Sets the fixed password. Arabic, and the rules are on screen before typing,
/// because the stock dialog states them only after the password is rejected.
class _DmfPasswordDialog extends StatefulWidget {
  const _DmfPasswordDialog({required this.onClose, required this.onSaved});

  final VoidCallback onClose;
  final VoidCallback onSaved;

  @override
  State<_DmfPasswordDialog> createState() => _DmfPasswordDialogState();
}

class _DmfPasswordDialogState extends State<_DmfPasswordDialog> {
  final _pwd = TextEditingController();
  final _confirm = TextEditingController();
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _pwd.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _ruleProblem(String v) {
    if (v.length < 8) return 'لازم 8 حروف على الأقل.';
    if (!v.contains(RegExp(r'[A-Z]'))) return 'لازم فيها حرف كبير، زي A.';
    if (!v.contains(RegExp(r'[a-z]'))) return 'لازم فيها حرف صغير، زي a.';
    if (!v.contains(RegExp(r'[0-9]'))) return 'لازم فيها رقم، زي 1.';
    return null;
  }

  Future<void> _submit() async {
    if (_busy) return;
    final pass = _pwd.text.trim();
    final problem = _ruleProblem(pass);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (_confirm.text.trim() != pass) {
      setState(() => _error = 'التأكيد مش زي الكلمة.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    final ok = await bind.mainSetPermanentPasswordWithResult(password: pass);
    // The setter can return false even when the password was stored: on Windows
    // the local sync after the service accepts the write can fail, and a missed
    // acknowledgement looks the same. Trust the stored state over the flag.
    final nowSet =
        (await bind.mainGetCommon(key: "permanent-password-set")) == "true";
    if (!mounted) return;
    if (!ok && !nowSet) {
      final daemonUp =
          bind.mainIsInstalled() && bind.mainIsInstalledDaemon(prompt: false);
      setState(() {
        _busy = false;
        _error = daemonUp
            ? 'مقدرتش أحفظ الكلمة، جرّب تاني.'
            : 'الخدمة مش شغالة، ومفيش حاجة تقدر تحفظ الكلمة من غيرها. سطّب البرنامج من الشاشة الرئيسية الأول.';
      });
      return;
    }
    if (!ok && nowSet) showToast('الكلمة اتحفظت');
    widget.onSaved();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DmfPalette.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: CustomAlertDialog(
        title: Text('كلمة المرور الثابتة',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: p.ink)),
        content: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '8 حروف على الأقل، وفيها حرف كبير وحرف صغير ورقم.',
                style: TextStyle(fontSize: 12.5, height: 1.7, color: p.muted),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pwd,
                autofocus: true,
                obscureText: true,
                maxLength: bind.mainMaxEncryptLen(),
                decoration: const InputDecoration(
                  labelText: 'الكلمة',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirm,
                obscureText: true,
                maxLength: bind.mainMaxEncryptLen(),
                decoration: const InputDecoration(
                  labelText: 'تأكيد الكلمة',
                  counterText: '',
                ),
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  _error,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.danger),
                ),
              ],
            ],
          ),
        ),
        actions: [
          dialogButton('إلغاء', onPressed: widget.onClose, isOutline: true),
          dialogButton('حفظ', onPressed: _busy ? null : _submit),
        ],
        onSubmit: _busy ? null : _submit,
        onCancel: widget.onClose,
      ),
    );
  }
}
