import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/logout_confirm.dart';
import '../services/permission_service.dart';
import '../state/captain_controller.dart';

class CaptainEarningsScreen extends StatefulWidget {
  const CaptainEarningsScreen({super.key});

  @override
  State<CaptainEarningsScreen> createState() => _CaptainEarningsScreenState();
}

class _CaptainEarningsScreenState extends State<CaptainEarningsScreen> {
  final TextEditingController _withdrawCtrl = TextEditingController(text: '200');
  final TextEditingController _customRechargeCtrl = TextEditingController();
  final TextEditingController _utrAmountCtrl = TextEditingController();
  final TextEditingController _utrCtrl = TextEditingController();
  String _withdrawMethod = 'upi';
  bool _submittingUtr = false;

  @override
  void dispose() {
    _withdrawCtrl.dispose();
    _customRechargeCtrl.dispose();
    _utrAmountCtrl.dispose();
    _utrCtrl.dispose();
    super.dispose();
  }

  void _openEditPayoutSheet(BuildContext context, CaptainController ctrl) {
    final cap = ctrl.captain ?? {};
    final holderCtrl = TextEditingController(
        text: (cap['account_holder_name'] ?? '').toString());
    final acCtrl = TextEditingController(
        text: (cap['bank_account_number'] ?? '').toString());
    final ifscCtrl =
        TextEditingController(text: (cap['ifsc_code'] ?? '').toString());
    final upiCtrl =
        TextEditingController(text: (cap['upi_id'] ?? '').toString());
    String bankName = (cap['bank_name'] ?? '').toString();
    String bankBranch = (cap['bank_branch'] ?? '').toString();
    String? msg;
    bool checking = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add / Change Bank Account & UPI',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: holderCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Account Holder Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: acCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Bank Account Number'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ifscCtrl,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 11,
                        decoration: const InputDecoration(
                          labelText: 'IFSC Code',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: checking
                          ? null
                          : () async {
                              setModal(() => checking = true);
                              final res = await ctrl.verifyIfsc(ifscCtrl.text);
                              setModal(() {
                                checking = false;
                                if (res == null) {
                                  bankName = '';
                                  bankBranch = '';
                                  msg = 'Invalid IFSC code.';
                                } else {
                                  bankName = res['bank'] ?? '';
                                  bankBranch = res['branch'] ?? '';
                                  msg = 'Bank Verified: $bankName ($bankBranch)';
                                }
                              });
                            },
                      child: Text(checking ? '...' : 'Verify IFSC'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: upiCtrl,
                  decoration: const InputDecoration(
                      labelText: 'UPI ID (e.g. name@okaxis)'),
                ),
                if (msg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    msg!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: bankName.isNotEmpty
                          ? AppTheme.ecoGreen
                          : AppTheme.dangerRed,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final err = await ctrl.updatePayoutAccount(
                        holderName: holderCtrl.text,
                        accountNumber: acCtrl.text,
                        ifscCode: ifscCtrl.text,
                        bankName: bankName,
                        bankBranch: bankBranch,
                        upiId: upiCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        setModal(() => msg = err);
                      } else {
                        Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Bank & UPI payout details saved!')),
                          );
                        }
                      }
                    },
                    child: const Text('Save Bank & UPI Details'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openVehicleChangeSheet(BuildContext context, CaptainController ctrl) {
    final picker = ImagePicker();
    String category = (ctrl.captain?['vehicle_category'] ?? 'e_rickshaw').toString();
    bool isLowSpeedEv = false;
    final modelCtrl = TextEditingController();
    final numberCtrl = TextEditingController();
    final rcCtrl = TextEditingController();
    final chassisCtrl = TextEditingController();
    File? rcFront;
    File? rcBack;
    File? vehPhoto;
    String? errMsg;
    bool sending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Request Vehicle Change (Admin Approval)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Submit new vehicle details. Your old vehicle stays active until Office Admin clicks Accept.',
                  style: TextStyle(fontSize: 12, color: AppTheme.mutedText),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  items: const [
                    DropdownMenuItem(value: 'e_rickshaw', child: Text('E-Rickshaw')),
                    DropdownMenuItem(value: 'auto', child: Text('Auto Rickshaw')),
                    DropdownMenuItem(value: 'bike', child: Text('Bike / Electric Scooter')),
                    DropdownMenuItem(value: 'cab', child: Text('Mini Cab')),
                  ],
                  onChanged: (v) => setModal(() {
                    category = v ?? 'e_rickshaw';
                    if (category != 'bike') isLowSpeedEv = false;
                  }),
                  decoration: const InputDecoration(labelText: 'New Vehicle Type'),
                ),
                if (category == 'bike')
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Low-Speed Electric Scooter (<=250W — No Plate / RC)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    value: isLowSpeedEv,
                    onChanged: (v) => setModal(() => isLowSpeedEv = v),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: modelCtrl,
                  decoration:
                      const InputDecoration(labelText: 'New Vehicle Model *'),
                ),
                const SizedBox(height: 8),
                if (isLowSpeedEv && category == 'bike')
                  TextField(
                    controller: chassisCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        labelText: 'Chassis / Purchase Invoice Number *'),
                  )
                else ...[
                  TextField(
                    controller: numberCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        labelText: 'New Vehicle Number Plate *'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: rcCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration:
                        const InputDecoration(labelText: 'New RC Number *'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final x = await picker.pickImage(
                              source: ImageSource.gallery, imageQuality: 70);
                          if (x != null) setModal(() => rcFront = File(x.path));
                        },
                        icon: const Icon(Icons.photo, size: 16),
                        label: Text(rcFront == null ? 'RC Front' : 'RC Front ✓'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final x = await picker.pickImage(
                              source: ImageSource.gallery, imageQuality: 70);
                          if (x != null) setModal(() => rcBack = File(x.path));
                        },
                        icon: const Icon(Icons.photo, size: 16),
                        label: Text(rcBack == null ? 'RC Back' : 'RC Back ✓'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final x = await picker.pickImage(
                        source: ImageSource.gallery, imageQuality: 70);
                    if (x != null) setModal(() => vehPhoto = File(x.path));
                  },
                  icon: const Icon(Icons.camera_alt, size: 16),
                  label: Text(vehPhoto == null
                      ? 'Upload New Vehicle Photo *'
                      : 'Vehicle Photo Ready ✓'),
                ),
                if (errMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(errMsg!, style: const TextStyle(color: AppTheme.dangerRed)),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: sending
                        ? null
                        : () async {
                            if (modelCtrl.text.trim().isEmpty ||
                                vehPhoto == null) {
                              setModal(() => errMsg =
                                  'Enter Vehicle Model and upload Vehicle Photo.');
                              return;
                            }
                            if (!isLowSpeedEv &&
                                (numberCtrl.text.trim().isEmpty ||
                                    rcCtrl.text.trim().isEmpty ||
                                    rcFront == null ||
                                    rcBack == null)) {
                              setModal(() => errMsg =
                                  'Vehicle Number, RC Number & RC Front/Back photos are required.');
                              return;
                            }
                            if (isLowSpeedEv &&
                                chassisCtrl.text.trim().length < 5) {
                              setModal(() => errMsg =
                                  'Enter Chassis / Invoice number for Low-Speed EV.');
                              return;
                            }
                            setModal(() {
                              sending = true;
                              errMsg = null;
                            });
                            final err = await ctrl.submitVehicleChangeRequest(
                              newCategory: category,
                              newModel: modelCtrl.text,
                              newNumber: numberCtrl.text,
                              newRcNumber: rcCtrl.text,
                              isLowSpeedEv: isLowSpeedEv && category == 'bike',
                              chassisNumber: chassisCtrl.text,
                              rcFrontFile: rcFront,
                              rcBackFile: rcBack,
                              vehicleFile: vehPhoto!,
                            );
                            if (!ctx.mounted) return;
                            setModal(() => sending = false);
                            if (err != null) {
                              setModal(() => errMsg = err);
                            } else {
                              Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Vehicle Change Request sent to Admin!')),
                                );
                              }
                            }
                          },
                    child: Text(sending
                        ? 'Submitting Request...'
                        : 'Submit Vehicle Change Request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSupportDialog(BuildContext context, CaptainController ctrl) {
    final subjCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Help & Support Ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjCtrl,
              decoration: const InputDecoration(labelText: 'Subject / Issue'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Describe your issue'),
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
              final err = await ctrl.submitSupportTicket(
                subject: subjCtrl.text,
                message: msgCtrl.text,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(err ?? 'Support ticket submitted to Admin!'),
                  ),
                );
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _startRecharge(CaptainController ctrl, int amt) async {
    setState(() => _utrAmountCtrl.text = amt.toString());
    final err = await ctrl.rechargeWalletViaUpi(amt);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err ??
                'After completing UPI transfer, enter the 12-digit UTR below for Admin credit.',
          ),
        ),
      );
    }
  }

  Future<void> _submitUtr(CaptainController ctrl) async {
    final amt = int.tryParse(_utrAmountCtrl.text.trim()) ?? 0;
    final utr = _utrCtrl.text.trim();
    setState(() => _submittingUtr = true);
    final err = await ctrl.submitWalletTopupUtr(amount: amt, utrNumber: utr);
    if (!mounted) return;
    setState(() => _submittingUtr = false);
    if (err == null) {
      _utrAmountCtrl.clear();
      _utrCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'UTR submitted! Admin will verify & add to your wallet shortly.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CaptainController>();
    final cap = ctrl.captain;
    final todayEarnings = (cap?['today_earnings'] as num? ?? 0).toInt();
    final totalTrips = (cap?['total_trips'] as num? ?? 0).toInt();
    final wallet = ctrl.walletBalance;

    return RefreshIndicator(
      onRefresh: ctrl.refreshCaptainState,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Captain ID & Wallet Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ctrl.isDark ? AppTheme.darkCard : AppTheme.charcoal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.primaryYellow.withAlpha(ctrl.isDark ? 140 : 40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryYellow,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ID: ${ctrl.captainCode}',
                        style: const TextStyle(
                          color: AppTheme.charcoal,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Min Maintenance: ₹${ctrl.minWalletReserve}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Commission & Online Wallet Balance',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  '₹$wallet',
                  style: const TextStyle(
                    color: AppTheme.primaryYellow,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Withdrawable: ₹${ctrl.maxWithdrawable} (₹${ctrl.minWalletReserve} locked for cash-ride commission)',
                  style: const TextStyle(
                      color: Color(0xFF4ADE80),
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amt in [100, 200, 500])
                      ElevatedButton(
                        onPressed: () => _startRecharge(ctrl, amt),
                        child: Text('+ ₹$amt'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Custom Recharge (Min ₹10 – Max ₹10,000)',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _customRechargeCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                            color: AppTheme.charcoal,
                            fontWeight: FontWeight.w800),
                        decoration: const InputDecoration(
                          prefixText: '₹ ',
                          prefixStyle: TextStyle(
                              color: AppTheme.charcoal,
                              fontWeight: FontWeight.w900,
                              fontSize: 16),
                          hintText: 'e.g. 250',
                          hintStyle: TextStyle(
                              color: Colors.black38,
                              fontWeight: FontWeight.w500),
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final amt =
                            int.tryParse(_customRechargeCtrl.text.trim()) ?? 0;
                        _startRecharge(ctrl, amt);
                      },
                      child: const Text('Pay UPI'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Verify Prepaid Recharge (Submit 12-Digit UTR)',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        width: 105,
                        child: TextField(
                          controller: _utrAmountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Paid ₹'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _utrCtrl,
                          decoration: const InputDecoration(
                              labelText: 'UTR / Reference No.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          _submittingUtr ? null : () => _submitUtr(ctrl),
                      child: Text(_submittingUtr
                          ? 'Submitting...'
                          : 'Submit UTR for Credit'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (ctrl.topupRequests.isNotEmpty)
            for (final req in ctrl.topupRequests.take(3))
              Card(
                child: ListTile(
                  title: Text('Recharge ₹${req['amount']} • UTR ${req['utr_number']}'),
                  trailing: Text(req['status'].toString().toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text('Total Earnings',
                            style: TextStyle(fontSize: 11)),
                        Text('₹${ctrl.totalEarnings}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.ecoGreen)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text("Today", style: TextStyle(fontSize: 11)),
                        Text('₹$todayEarnings',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryYellowDark)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        const Text('Trips', style: TextStyle(fontSize: 11)),
                        Text('$totalTrips',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.accentBlue)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Daily 0% Commission Pass Card
          Card(
            child: ListTile(
              leading: Icon(
                ctrl.hasActiveDailyPass
                    ? Icons.verified
                    : Icons.bolt_rounded,
                color: ctrl.hasActiveDailyPass
                    ? AppTheme.ecoGreen
                    : AppTheme.primaryYellowDark,
                size: 30,
              ),
              title: Text(
                ctrl.hasActiveDailyPass
                    ? '0% Commission Daily Pass ACTIVE'
                    : '₹${ctrl.dailyPassPrice} Daily Pass (0% Commission)',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                ctrl.hasActiveDailyPass
                    ? 'Keep 100% of every cash & online ride fare today!'
                    : 'Activate for 24 hours & pay zero ride commission.',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: ctrl.hasActiveDailyPass
                  ? null
                  : ElevatedButton(
                      onPressed: () async {
                        final err = await ctrl.activateDailyPass();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err ??
                                  '₹${ctrl.dailyPassPrice} Daily Pass Activated!'),
                            ),
                          );
                        }
                      },
                      child: const Text('Activate'),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          // Change Vehicle Card (Bike / E-Rickshaw / Auto / Cab)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Vehicle & Change Request',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _openVehicleChangeSheet(context, ctrl),
                        icon: const Icon(Icons.swap_horiz, size: 16),
                        label: const Text('Change Vehicle'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Active: ${cap?['vehicle_category']} • ${cap?['vehicle_model']} (${cap?['vehicle_number']})',
                    style: const TextStyle(fontSize: 12),
                  ),
                  if (ctrl.vehicleChanges.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (final vc in ctrl.vehicleChanges.take(2))
                      Text(
                        'Request (${vc['new_category']} • ${vc['new_number']}): ${vc['status'].toString().toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: vc['status'] == 'approved'
                              ? AppTheme.ecoGreen
                              : (vc['status'] == 'rejected'
                                  ? AppTheme.dangerRed
                                  : AppTheme.primaryYellowDark),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Captain Refer & Earn
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.primaryYellow,
                child: Icon(Icons.card_giftcard, color: AppTheme.charcoal),
              ),
              title: const Text('Refer & Earn Bonus',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                'Code: ${ctrl.myReferralCode} • Earn ₹${ctrl.referralBonusAmount} after friend completes ${ctrl.referralRequiredRides} ride(s)',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: TextButton(
                onPressed: () {
                  final msg = Uri.encodeComponent(
                    'Join GoTurant Captain & earn daily with low commission! Use my referral code ${ctrl.myReferralCode} in KYC. Reward ₹${ctrl.referralBonusAmount} after ${ctrl.referralRequiredRides} completed rides! https://goturant.dpdns.org',
                  );
                  launchUrl(Uri.parse('https://wa.me/?text=$msg'),
                      mode: LaunchMode.externalApplication);
                },
                child: const Text('Share'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Withdraw Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Withdraw to Bank / UPI',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                      TextButton.icon(
                        onPressed: () => _openEditPayoutSheet(context, ctrl),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Add / Change'),
                      ),
                    ],
                  ),
                  Text(
                    'Bank: ${(cap?['bank_account_number'] ?? '').toString().isNotEmpty ? '${cap?['account_holder_name'] ?? ''} • ${cap?['bank_account_number']} (${cap?['ifsc_code']})' : 'Not added'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'UPI: ${(cap?['upi_id'] ?? '').toString().isNotEmpty ? cap!['upi_id'] : 'Not set'}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('UPI Transfer'),
                        selected: _withdrawMethod == 'upi',
                        onSelected: (_) =>
                            setState(() => _withdrawMethod = 'upi'),
                      ),
                      ChoiceChip(
                        label: const Text('Bank Account'),
                        selected: _withdrawMethod == 'bank',
                        onSelected: (_) =>
                            setState(() => _withdrawMethod = 'bank'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _withdrawCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                'Amount (Max ₹${ctrl.maxWithdrawable})',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final amt = int.tryParse(_withdrawCtrl.text) ?? 0;
                          final err = await ctrl.requestPayout(amt,
                              method: _withdrawMethod);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    err ?? 'Withdrawal request sent to Admin!'),
                              ),
                            );
                          }
                        },
                        child: const Text('Withdraw'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Withdrawal History',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          for (final p in ctrl.payouts)
            Card(
              child: ListTile(
                title: Text(
                  p['payout_method'] == 'bank' ||
                          (p['bank_account_number'] ?? '').toString().isNotEmpty
                      ? '₹${p['amount']} → Bank A/C ${p['bank_account_number']}'
                      : '₹${p['amount']} → ${p['upi_id']}',
                ),
                trailing: Text(p['status'].toString().toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _openSupportDialog(context, ctrl),
            icon: const Icon(Icons.support_agent),
            label: const Text('Help & Support Ticket'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await CaptainPermissionService.requestAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Location, Camera, Photos & Notification permissions checked.')),
                );
              }
            },
            icon: const Icon(Icons.security),
            label: const Text('Check App Permissions'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.dangerRed),
            onPressed: () => confirmCaptainLogout(context, ctrl.logout),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
