import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';
import '../state/captain_controller.dart';

class CaptainLoginScreen extends StatefulWidget {
  const CaptainLoginScreen({super.key});

  @override
  State<CaptainLoginScreen> createState() => _CaptainLoginScreenState();
}

class _CaptainLoginScreenState extends State<CaptainLoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String channel) async {
    final ctrl = context.read<CaptainController>();
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await ctrl.sendOtp(_phoneCtrl.text, channel);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
      if (err == null) _otpSent = true;
    });
  }

  Future<void> _verify() async {
    final ctrl = context.read<CaptainController>();
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await ctrl.verifyOtp(_otpCtrl.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  void _openBackendDialog() {
    final ctrl = context.read<CaptainController>();
    final urlCtrl = TextEditingController(text: ctrl.supabaseUrl);
    final keyCtrl = TextEditingController();
    String? modalErr;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Connect Supabase Cloud'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(labelText: 'Supabase Project URL'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: keyCtrl,
                decoration: const InputDecoration(labelText: 'Supabase Anon Key'),
              ),
              if (modalErr != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(modalErr!,
                      style: const TextStyle(color: AppTheme.dangerRed)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final err =
                    await ctrl.configureBackend(urlCtrl.text, keyCtrl.text);
                if (err != null) {
                  setModal(() => modalErr = err);
                } else if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Save & Connect'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CaptainController>();

    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.electric_rickshaw,
                            size: 18, color: AppTheme.charcoal),
                        SizedBox(width: 6),
                        Text(
                          'GoTurant Captain',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppTheme.charcoal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (!AppConfig.hasBuiltInBackend)
                    IconButton(
                      onPressed: _openBackendDialog,
                      icon: const Icon(Icons.settings, color: Colors.white),
                    ),
                  TextButton(
                    onPressed: ctrl.toggleLanguage,
                    child: Text(
                      ctrl.isHindi ? 'हिं | EN' : 'EN | हिं',
                      style: const TextStyle(
                          color: AppTheme.primaryYellow,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                ctrl.isHindi
                    ? 'कैप्टन पार्टनर लॉगिन'
                    : 'Captain Partner Login',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ctrl.isHindi
                    ? 'ई-रिक्शा, ऑटो, बाइक और कैब चलाकर रोज़ कमाएं'
                    : 'Drive E-Rickshaw, Auto, Bike or Cab & earn daily',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 22),

              if (!ctrl.isBackendConfigured)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow.withAlpha(35),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.primaryYellow),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cloud Backend Not Connected',
                        style: TextStyle(
                            color: AppTheme.primaryYellow,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _openBackendDialog,
                        child: const Text('Connect Supabase Now'),
                      ),
                    ],
                  ),
                ),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: ctrl.isDark ? AppTheme.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.primaryYellow.withAlpha(ctrl.isDark ? 120 : 0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('10-digit Mobile Number',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      enabled: !_otpSent,
                      decoration: const InputDecoration(
                        prefixText: '+91 ',
                        counterText: '',
                      ),
                    ),
                    if (!_otpSent) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.ecoGreen,
                            foregroundColor: Colors.white,
                          ),
                          onPressed:
                              _loading ? null : () => _send('whatsapp'),
                          icon: const Icon(Icons.chat),
                          label: const Text('Get OTP on WhatsApp'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : () => _send('sms'),
                          icon: const Icon(Icons.sms),
                          label: const Text('Get OTP on SMS'),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'OTP sent to ${ctrl.pendingPhone} via ${ctrl.otpChannel.toUpperCase()}',
                        style: const TextStyle(
                            color: AppTheme.ecoGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enter 6-digit OTP',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _otpCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          hintText: '6-digit OTP',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _verify,
                          child: Text(
                              _loading ? 'Verifying...' : 'Verify & Continue'),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (ctrl.resendSeconds > 0)
                            Text('Resend in ${ctrl.resendSeconds}s',
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.mutedText))
                          else
                            TextButton(
                              onPressed: _loading
                                  ? null
                                  : () => _send(ctrl.otpChannel),
                              child: const Text('Resend OTP'),
                            ),
                          if (ctrl.resendSeconds == 0)
                            TextButton(
                              onPressed: _loading
                                  ? null
                                  : () => _send(ctrl.otpChannel == 'whatsapp'
                                      ? 'sms'
                                      : 'whatsapp'),
                              child: Text(ctrl.otpChannel == 'whatsapp'
                                  ? 'Try via SMS'
                                  : 'Try on WhatsApp'),
                            ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () {
                            _otpCtrl.clear();
                            setState(() {
                              _otpSent = false;
                              _error = null;
                            });
                          },
                          child: const Text('Change Mobile Number'),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!,
                          style: const TextStyle(
                              color: AppTheme.dangerRed, fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
