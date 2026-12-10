// DMFDesk: the settings screen from the mockup.
//
// One security decision lives here: the fixed password. It is off by default,
// it is the only way to accept a connection without the consent tap, and the
// one-time password stays on either way. Turning it on switches the approve
// mode to 'password' so the fixed password can connect unattended; the one-time
// password still waits for the tap (see dmf_needs_consent in
// src/server/connection.rs). Turning it off returns the device to tap-only.

import 'package:flutter/material.dart';

import '../../common.dart';
import '../../models/platform_model.dart';
import '../../models/server_model.dart';
import 'desktop_home_page.dart' show setPasswordDialog;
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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final set =
        (await bind.mainGetCommon(key: "permanent-password-set")) == "true";
    final method = gFFI.serverModel.verificationMethod;
    if (!mounted) return;
    setState(() {
      _permPasswordSet = set;
      _fixedOn = method == kUseBothPasswords ||
          method == kUsePermanentPassword;
      _loading = false;
    });
  }

  Future<void> _apply(bool on) async {
    final model = gFFI.serverModel;
    await model.setVerificationMethod(
        on ? kUseBothPasswords : kUseTemporaryPassword);
    await model.setApproveMode(on ? 'password' : 'click');
    await model.updatePasswordModel();
    await _load();
  }

  void _toggle(bool on) {
    if (on && !_permPasswordSet) {
      setPasswordDialog(notEmptyCallback: () {
        _apply(true);
      });
      return;
    }
    _apply(on);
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
                                        : 'لسه مش متعيّنة.',
                                    style: TextStyle(
                                        fontSize: 12,
                                        height: 1.7,
                                        color: p.muted),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => setPasswordDialog(
                                  notEmptyCallback: () {
                                _load();
                              }),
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
