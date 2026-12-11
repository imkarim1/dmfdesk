// DMFDesk: single-column home screen.
//
// Arabic-first and RTL, with numbers kept LTR. Wrapped in a Material so the
// InkWell and TextField children have their ancestor. It replaces the stock two-pane
// home body (a narrow left pane holding the ID and password, a right pane
// holding the connection list) with one centered column: tabs on top, the
// two-mode switch, the device card with the ID and the one-time password, and
// the connect card. History sits one tap away in the second tab.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common.dart';
import '../../common/formatter/id_formatter.dart';
import '../../common/widgets/peer_tab_page.dart';
import '../../models/platform_model.dart';
import '../../models/server_model.dart';
import 'dmf_settings_page.dart';

class DmfHomePage extends StatefulWidget {
  const DmfHomePage({Key? key}) : super(key: key);

  @override
  State<DmfHomePage> createState() => _DmfHomePageState();
}

class _DmfHomePageState extends State<DmfHomePage> {
  final _connectCtrl = TextEditingController();

  /// 0 = الرئيسية, 1 = السجل
  int _tab = 0;

  /// false = محتاج مساعدة, true = بساعد حد
  bool _helping = false;

  @override
  void initState() {
    super.initState();
    // The card reads the one-time password once at startup, before the service
    // has published it, so re-read it here and keep trying while it comes up.
    _refreshPassword();
  }

  /// Re-reads the ID and the one-time password from the server.
  Future<void> _refreshPassword() async {
    for (var i = 0; i < 5; i++) {
      await gFFI.serverModel.updatePasswordModel();
      final pwd = gFFI.serverModel.serverPasswd.text;
      if (pwd.isNotEmpty && pwd != translate('Generating ...')) break;
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  Future<void> _openSettings() async {
    final nav = Navigator.of(context);
    await nav.push(
      MaterialPageRoute(builder: (_) => const DmfSettingsPage()),
    );
    await _refreshPassword();
  }

  @override
  void dispose() {
    _connectCtrl.dispose();
    super.dispose();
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
                  _topBar(p),
                  const SizedBox(height: 16),
                  _serviceCard(p),
                  _sessionBanner(p),
                  _tabs(p),
                  const SizedBox(height: 14),
                  if (_tab == 0) ..._homeBody(p) else _history(p),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(DmfPalette p) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(
              colors: [Color(0xFF3E7BFF), Color(0xFF1F4FD8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: const Text(
            'D',
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'DMFDesk',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2),
        ),
        const Spacer(),
        _IconButton(
          p: p,
          icon: Icons.settings_outlined,
          tooltip: translate('Settings'),
          onTap: () {
            _openSettings();
          },
        ),
      ],
    );
  }


  /// Windows needs the background service for any password to work: without it
  /// the one-time password never reaches the window and a fixed password can
  /// not be saved at all. Say that in Arabic and offer the install.
  Widget _serviceCard(DmfPalette p) {
    if (!isWindows || bind.isDisableInstallation()) return const SizedBox.shrink();
    final installed = bind.mainIsInstalled();
    if (installed && bind.mainIsInstalledDaemon(prompt: false)) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
              Text(installed ? 'الخدمة مش شغالة' : 'DMFDesk مش متسطّب',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.warnInk)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            installed
                ? 'من غير الخدمة الجهاز مش بيقدر يستقبل اتصال، والكلمة المؤقتة مش بتظهر. شغّلها من الزرار ده.'
                : 'انت بتشغّل البرنامج من الفولدر على طول. لازم يتسطّب الأول عشان الخدمة تشتغل، وبعدها الكلمة المؤقتة بتظهر وتقدر تحط كلمة ثابتة.',
            style: TextStyle(fontSize: 12.5, height: 1.8, color: p.warnInk),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                if (installed) {
                  bind.mainIsInstalledDaemon(prompt: true);
                } else {
                  bind.mainGotoInstall();
                }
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

  /// شريط كهرماني بيظهر طول ما فيه جلسة داخلة على الجهاز ده.
  Widget _sessionBanner(DmfPalette p) {
    return AnimatedBuilder(
      animation: gFFI.serverModel,
      builder: (context, _) {
        final active = gFFI.serverModel.clients
            .where((c) => c.authorized && !c.isFileTransfer && !c.disconnected)
            .toList();
        if (active.isEmpty) return const SizedBox.shrink();
        final c = active.first;
        final who = c.name.isNotEmpty
            ? c.name
            : (c.peerId.isNotEmpty ? c.peerId : 'جهاز');
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: p.warnBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.warn, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: p.warn, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'جلسة شغالة',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.warnInk),
                    ),
                    Text(
                      '$who متصل بالجهاز دلوقتي',
                      style: TextStyle(fontSize: 12, color: p.warnInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => bind.cmCloseConnection(connId: c.id),
                style: TextButton.styleFrom(
                  foregroundColor: p.danger,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('إنهاء الجلسة',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabs(DmfPalette p) {
    Widget tab(String label, int index) {
      final active = _tab == index;
      return InkWell(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? p.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? p.ink : p.muted,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab('الرئيسية', 0),
        const SizedBox(width: 24),
        tab('السجل', 1),
      ],
    );
  }

  List<Widget> _homeBody(DmfPalette p) {
    final modeSwitch = _modeSwitch(p);
    final deviceCard = _deviceCard(p);
    final connectCard = _connectCard(p);
    return [
      modeSwitch,
      const SizedBox(height: 14),
      if (_helping) connectCard else deviceCard,
      const SizedBox(height: 14),
      if (_helping) deviceCard else connectCard,
      const SizedBox(height: 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_user_outlined, size: 15, color: p.muted),
          const SizedBox(width: 7),
          Text(
            'مش بيتشارك أي حاجة قبل ما توافق.',
            style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w600, color: p.muted),
          ),
        ],
      ),
    ];
  }

  Widget _modeSwitch(DmfPalette p) {
    Widget seg(String label, bool helping) {
      final active = _helping == helping;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _helping = helping),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? p.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      )
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: active ? p.ink : p.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          seg('محتاج مساعدة', false),
          const SizedBox(width: 4),
          seg('بساعد حد', true),
        ],
      ),
    );
  }

  Widget _deviceCard(DmfPalette p) {
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(
        builder: (context, model, _) {
          final id = formatID(model.serverId.text);
          final pwd = model.serverPasswd.text;
          final showOneTime = model.verificationMethod != kUsePermanentPassword;
          return _Card(
            p: p,
            children: [
              Row(
                children: [
                  Text('جهازك',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                  const Spacer(),
                  _Pill(p: p, color: p.ok, label: 'جاهز'),
                ],
              ),
              const SizedBox(height: 16),
              Text('رقم الجهاز',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.muted)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _IconButton(
                    p: p,
                    icon: Icons.copy_rounded,
                    tooltip: translate('Copy'),
                    soft: true,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: id));
                      showToast(translate('Copied'));
                    },
                  ),
                ],
              ),
              Divider(height: 28, color: p.border),
              Text('كلمة مرور مؤقتة',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.muted)),
              const SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        pwd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (showOneTime)
                    _IconButton(
                      p: p,
                      icon: Icons.copy_rounded,
                      tooltip: translate('Copy'),
                      soft: true,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: pwd));
                        showToast(translate('Copied'));
                      },
                    ),
                  if (showOneTime) const SizedBox(width: 6),
                  if (showOneTime)
                    _IconButton(
                      p: p,
                      icon: Icons.refresh_rounded,
                      tooltip: translate('Refresh Password'),
                      soft: true,
                      onTap: () async {
                        await bind.mainUpdateTemporaryPassword();
                        await gFFI.serverModel.updatePasswordModel();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'اللي هيساعدك محتاج الرقم والكلمة دول. الكلمة بتتغير لوحدها، وبتشتغل مرة واحدة بس.',
                style: TextStyle(
                    fontSize: 12.5, height: 1.8, color: p.muted),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _connectCard(DmfPalette p) {
    return _Card(
      p: p,
      children: [
        Text('اتصال بجهاز تاني',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
        const SizedBox(height: 14),
        TextField(
          controller: _connectCtrl,
          textAlign: TextAlign.right,
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: p.ink),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'اكتب رقم الجهاز',
            hintStyle: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: p.muted),
            filled: true,
            fillColor: p.soft,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            suffixIcon: Icon(Icons.tag, size: 18, color: p.muted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
          ),
          onSubmitted: (_) => _connect(),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _connect,
            style: ElevatedButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Center(
              child: Text('اتصال',
                  style: TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ],
    );
  }

  void _connect() {
    final id = formatID(_connectCtrl.text.trim());
    if (id.isEmpty) return;
    connect(context, id);
  }

  Widget _history(DmfPalette p) {
    return SizedBox(
      height: 430,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: const PeerTabPage(),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.p, required this.children});

  final DmfPalette p;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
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

class _Pill extends StatelessWidget {
  const _Pill({required this.p, required this.color, required this.label});

  final DmfPalette p;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.p,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.soft = false,
  });

  final DmfPalette p;
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: soft ? p.soft : p.surface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: soft ? Colors.transparent : p.border),
        ),
        child: Icon(icon, size: 17, color: p.muted),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Colours for the DMFDesk screens, light and dark.
class DmfPalette {
  const DmfPalette({
    required this.bg,
    required this.surface,
    required this.soft,
    required this.border,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.ok,
    required this.warn,
    required this.warnBg,
    required this.warnInk,
    required this.danger,
  });

  final Color bg;
  final Color surface;
  final Color soft;
  final Color border;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color ok;
  final Color warn;
  final Color warnBg;
  final Color warnInk;
  final Color danger;

  static DmfPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  static const _light = DmfPalette(
    bg: Color(0xFFF3F5FA),
    surface: Colors.white,
    soft: Color(0xFFF4F6FB),
    border: Color(0xFFE4E9F2),
    ink: Color(0xFF0F1729),
    muted: Color(0xFF68738C),
    accent: Color(0xFF2F6BFF),
    ok: Color(0xFF12B76A),
    warn: Color(0xFFF59E0B),
    warnBg: Color(0xFFFEF4E4),
    warnInk: Color(0xFF8A5A11),
    danger: Color(0xFFE5484D),
  );

  static const _dark = DmfPalette(
    bg: Color(0xFF0D1120),
    surface: Color(0xFF161C2E),
    soft: Color(0xFF1B2237),
    border: Color(0xFF242C43),
    ink: Color(0xFFEDF1FA),
    muted: Color(0xFF94A0BC),
    accent: Color(0xFF4C7DFF),
    ok: Color(0xFF2ED47A),
    warn: Color(0xFFFBBF24),
    warnBg: Color(0xFF2A2113),
    warnInk: Color(0xFFF0C98A),
    danger: Color(0xFFF2555A),
  );
}
