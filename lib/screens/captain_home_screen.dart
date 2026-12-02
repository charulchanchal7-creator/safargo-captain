import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/theme/app_theme.dart';
import '../services/osm_service.dart';
import '../state/captain_controller.dart';
import '../widgets/captain_vehicle_art.dart';

class CaptainHomeScreen extends StatelessWidget {
  const CaptainHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CaptainController>();
    final activeTrip = ctrl.activeTrip;
    final cap = ctrl.captain;
    final vehicleCategory = (cap?['vehicle_category'] ?? 'e_rickshaw').toString();

    final markers = <Marker>[
      Marker(
        point: ctrl.currentLocation,
        width: 48,
        height: 48,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.primaryYellow, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0x45000000), blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: CaptainVehicleArt3D(
            category: vehicleCategory,
            width: 30,
            height: 22,
          ),
        ),
      ),
      if (activeTrip != null) ...[
        Marker(
          point: LatLng(
            (activeTrip['pickup_lat'] as num).toDouble(),
            (activeTrip['pickup_lng'] as num).toDouble(),
          ),
          width: 40,
          height: 40,
          child:
              const Icon(Icons.location_on, color: AppTheme.ecoGreen, size: 36),
        ),
        Marker(
          point: LatLng(
            (activeTrip['drop_lat'] as num).toDouble(),
            (activeTrip['drop_lng'] as num).toDouble(),
          ),
          width: 40,
          height: 40,
          child: const Icon(Icons.location_on,
              color: AppTheme.dangerRed, size: 36),
        ),
      ],
    ];

    return Column(
      children: [
        // Duty & Availability Bar (Clean Light White / Dark Mode adaptive + 3D vehicle badge)
        Container(
          decoration: BoxDecoration(
            color: ctrl.isDark ? AppTheme.darkCard : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: ctrl.isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(
            children: [
              CaptainVehicleArt3D(
                category: vehicleCategory,
                width: 44,
                height: 30,
                podium: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ctrl.isOnRide
                          ? 'ON RIDE (BUSY)'
                          : (ctrl.isOnDutyFree
                              ? 'ON DUTY • FREE'
                              : 'OFFLINE'),
                      style: TextStyle(
                        color: ctrl.isOnRide
                            ? AppTheme.primaryYellowDark
                            : (ctrl.isOnDutyFree
                                ? AppTheme.ecoGreen
                                : (ctrl.isDark
                                    ? Colors.white70
                                    : AppTheme.mutedText)),
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${ctrl.captainCode} • ${cap?['vehicle_number'] ?? ''} • Wallet ₹${ctrl.walletBalance}',
                      style: TextStyle(
                        color: ctrl.isDark ? Colors.white60 : AppTheme.mutedText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: ctrl.triggerSos,
                icon: const Icon(Icons.sos, color: AppTheme.dangerRed, size: 28),
                tooltip: 'Emergency SOS',
              ),
              Switch(
                value: ctrl.isOnDutyFree || ctrl.isOnRide,
                activeColor: AppTheme.ecoGreen,
                onChanged: (val) async {
                  final err = await ctrl.toggleDuty(val);
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(err)));
                  }
                },
              ),
            ],
          ),
        ),

        // Duty & Availability Bar + GPS Check
        if (ctrl.gpsDisabled)
          Container(
            width: double.infinity,
            color: AppTheme.primaryYellow.withAlpha(45),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.gps_off, size: 18, color: AppTheme.primaryYellowDark),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'GPS is OFF — Turn ON phone Location for accurate pickup/drop & over-KM.',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: ctrl.openDeviceLocationSettings,
                  child: const Text('Turn On'),
                ),
              ],
            ),
          ),

        // Live OpenStreetMap Navigation View
        Expanded(
          flex: 5,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: ctrl.currentLocation,
              initialZoom: 14.2,
            ),
            children: [
              if (ctrl.isDark)
                ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    -0.88, 0, 0, 0, 240,
                    0, -0.88, 0, 0, 240,
                    0, 0, -0.88, 0, 240,
                    0, 0, 0, 1, 0,
                  ]),
                  child: TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'in.goturant.captain',
                  ),
                )
              else
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'in.goturant.captain',
                ),
              if (ctrl.navRoute.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: ctrl.navRoute,
                      strokeWidth: 5,
                      color: ctrl.isDark
                          ? AppTheme.primaryYellow
                          : AppTheme.ecoGreen,
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
          ),
        ),

        // Bottom Active Trip OR Dynamic Payment QR OR Incoming Ride Requests
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            color: ctrl.isDark ? AppTheme.darkBg : Colors.white,
            child: activeTrip != null
                ? _ActiveTripPanel(ctrl: ctrl, trip: activeTrip)
                : (ctrl.awaitingPaymentTrip != null
                    ? _DynamicPaymentQrCard(
                        ctrl: ctrl, trip: ctrl.awaitingPaymentTrip!)
                    : _RequestsPanel(ctrl: ctrl)),
          ),
        ),
      ],
    );
  }
}

class _RequestsPanel extends StatelessWidget {
  final CaptainController ctrl;

  const _RequestsPanel({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    if (!ctrl.isOnDutyFree) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Turn ON DUTY switch above to become FREE and receive nearby ride requests.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.mutedText),
          ),
        ),
      );
    }

    if (ctrl.pendingRides.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.radar, size: 42, color: AppTheme.primaryYellowDark),
            SizedBox(height: 8),
            Text(
              'You are ON DUTY & FREE.\nWaiting for nearby passenger rides...',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (ctrl.isAlertRinging)
          Container(
            color: AppTheme.primaryYellow,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.notifications_active,
                    color: AppTheme.charcoal, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'New Ride Request Incoming!',
                    style: TextStyle(
                      color: AppTheme.charcoal,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: ctrl.stopRideAlertSound,
                  icon: const Icon(Icons.volume_off,
                      color: AppTheme.charcoal, size: 16),
                  label: const Text(
                    'Mute',
                    style: TextStyle(
                      color: AppTheme.charcoal,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: ctrl.pendingRides.length,
            itemBuilder: (_, idx) {
              final r = ctrl.pendingRides[idx];
              final pickupKm = OsmService.haversineKm(
                ctrl.currentLocation,
                LatLng((r['pickup_lat'] as num).toDouble(),
                    (r['pickup_lng'] as num).toDouble()),
              );
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(
                      color: AppTheme.primaryYellowDark, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Pickup $pickupKm km away • Trip ${r['distance_km']} km',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                          const Spacer(),
                          Text(
                            '₹${r['final_fare']}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.ecoGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Pickup: ${r['pickup_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('Drop: ${r['drop_name']}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.dangerRed,
                                side: const BorderSide(
                                    color: AppTheme.dangerRed, width: 1.5),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () =>
                                  ctrl.rejectRide(r['id'].toString()),
                              icon: const Icon(Icons.close, size: 18),
                              label: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.ecoGreen,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final err =
                                    await ctrl.acceptRide(r['id'].toString());
                                if (err != null && context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text(err)));
                                }
                              },
                              icon: const Icon(Icons.check, size: 18),
                              label: const Text('Accept Ride'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActiveTripPanel extends StatelessWidget {
  final CaptainController ctrl;
  final Map<String, dynamic> trip;

  const _ActiveTripPanel({required this.ctrl, required this.trip});

  @override
  Widget build(BuildContext context) {
    final status = (trip['status'] ?? '').toString();
    final passenger = trip['profiles'] as Map<String, dynamic>?;
    final riderName = (trip['rider_name'] ?? '').toString().trim();
    final riderPhone = (trip['rider_phone'] ?? '').toString().trim();
    final pPhone =
        riderPhone.isNotEmpty ? riderPhone : (passenger?['phone'] ?? '').toString();
    final pName = riderName.isNotEmpty
        ? '$riderName (Booked by ${passenger?['full_name'] ?? 'User'})'
        : (passenger?['full_name'] ?? 'Rider').toString();
    final confirmed = trip['passenger_confirmed'] == true;
    final chats = List<dynamic>.from(trip['quick_chat'] as List? ?? []);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${trip['ride_code']} • ${status.toUpperCase()}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: AppTheme.ecoGreen),
              ),
              const Spacer(),
              Text(
                '₹${trip['final_fare']} (${trip['payment_method'].toString().toUpperCase()})',
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ],
          ),
          if (status == 'accepted' && !confirmed) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow.withAlpha(45),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Waiting for Passenger confirmation (up to 60s)...',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Passenger: $pName ($pPhone)',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text('Pickup: ${trip['pickup_name']}'),
          Text('Drop: ${trip['drop_name']}'),
          if (status == 'started') ...[
            const SizedBox(height: 6),
            Text(
              'Booked: ${trip['distance_km']} km • Tracked GPS: ${ctrl.trackedRideKm} km (₹${ctrl.perKmRate.toInt()}/extra km)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.accentBlue,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (pPhone.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => ctrl.callPassenger(pPhone),
                  icon: const Icon(Icons.call, color: AppTheme.ecoGreen),
                  label: const Text('Call'),
                ),
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: () {
                  final dest = status == 'started'
                      ? LatLng(
                          (trip['drop_lat'] as num).toDouble(),
                          (trip['drop_lng'] as num).toDouble(),
                        )
                      : LatLng(
                          (trip['pickup_lat'] as num).toDouble(),
                          (trip['pickup_lng'] as num).toDouble(),
                        );
                  ctrl.navigateInGoogleMaps(dest);
                },
                icon: const Icon(Icons.navigation, color: AppTheme.accentBlue),
                label: const Text('Maps'),
              ),
              const SizedBox(width: 8),
              if (status == 'accepted')
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => ctrl.markArriving(trip['id'].toString()),
                    child: const Text('Arrived at Pickup'),
                  ),
                ),
              if (status == 'accepted' || status == 'arriving') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _askOtpDialog(context),
                    child: const Text('Verify OTP & Start'),
                  ),
                ),
              ],
              if (status == 'started')
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.ecoGreen,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      if (ctrl.isNearDropPoint(trip)) {
                        ctrl.completeActiveTrip();
                      } else {
                        _askSmartDropPinDialog(context);
                      }
                    },
                    child: const Text('Complete Ride'),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Quick Chat with Passenger',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final msg in [
                  '2 min mein aa raha hoon',
                  'Pickup par pahunch gaya hoon',
                  'Bahar aa jaiye',
                  'Call uthaiye please',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text(msg, style: const TextStyle(fontSize: 11)),
                      onPressed: () => ctrl.sendQuickChat(msg),
                    ),
                  ),
              ],
            ),
          ),
          if (chats.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final c in chats.reversed.take(3))
              Text(
                '${c['sender'] == 'captain' ? 'You' : 'Passenger'}: ${c['text']}',
                style: const TextStyle(fontSize: 12, color: AppTheme.mutedText),
              ),
          ],
        ],
      ),
    );
  }

  void _askOtpDialog(BuildContext context) {
    final otpCtrl = TextEditingController();
    String? err;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Enter 4-digit Passenger OTP'),
          content: TextField(
            controller: otpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: 'Ride OTP',
              errorText: err,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final ok = await ctrl.verifyOtpAndStart(
                    trip['id'].toString(), otpCtrl.text);
                if (ok && ctx.mounted) {
                  Navigator.pop(ctx);
                } else {
                  setModal(() => err = 'Incorrect OTP.');
                }
              },
              child: const Text('Start Ride'),
            ),
          ],
        ),
      ),
    );
  }

  void _askSmartDropPinDialog(BuildContext context) {
    final pinCtrl = TextEditingController();
    String? err;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Drop PIN Verification'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You are more than 350m away from the booked Drop location. Ask Passenger for the 4-digit Smart Drop PIN shown in their GoTurant app.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: '4-digit Smart Drop PIN',
                  errorText: err,
                ),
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
                final resErr = await ctrl.completeWithDropPin(pinCtrl.text);
                if (resErr == null && ctx.mounted) {
                  Navigator.pop(ctx);
                } else {
                  setModal(() => err = resErr ?? 'Invalid Drop PIN');
                }
              },
              child: const Text('Verify & Complete'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DynamicPaymentQrCard extends StatelessWidget {
  final CaptainController ctrl;
  final Map<String, dynamic> trip;

  const _DynamicPaymentQrCard({required this.ctrl, required this.trip});

  @override
  Widget build(BuildContext context) {
    final qrUri = ctrl.buildPaymentQrUri(trip);
    final bookedKm = trip['distance_km'] ?? 0;
    final actualKm = trip['actual_distance_km'] ?? bookedKm;
    final extraFare = (trip['extra_km_fare'] as num? ?? 0).toInt();
    final finalFare = (trip['final_fare'] as num? ?? 0).toInt();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2, color: AppTheme.ecoGreen, size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Collect Payment • ${trip['ride_code']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹$finalFare',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ctrl.isDark
                  ? AppTheme.darkCard
                  : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
              border: ctrl.isDark
                  ? Border.all(color: AppTheme.primaryYellow.withAlpha(80))
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booked: $bookedKm km  •  Actual GPS: $actualKm km',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  extraFare > 0
                      ? 'Over-KM Extra Charge: +₹$extraFare'
                      : 'No Over-KM extra charge',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: extraFare > 0
                        ? AppTheme.dangerRed
                        : AppTheme.ecoGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (qrUri.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: QrImageView(
                data: qrUri,
                version: QrVersions.auto,
                size: 168,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Customer can scan any UPI app • Auto-closes once paid online',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppTheme.mutedText),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Add your UPI ID in KYC/Profile or Company UPI in Admin Panel to generate QR.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.dangerRed),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: trip['collected_to_company'] == true
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              trip['collected_to_company'] == true
                  ? 'Company Online Credit: +₹${trip['captain_wallet_delta'] ?? 0} added to Withdrawable Wallet'
                  : 'Cash Ride: ₹$finalFare added to Total Earnings (₹${(trip['captain_wallet_delta'] as num? ?? 0).abs()} commission adjusted from Wallet)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: trip['collected_to_company'] == true
                    ? const Color(0xFF166534)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.ecoGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: ctrl.confirmPaymentAndCloseQr,
              icon: const Icon(Icons.check_circle_outline),
              label: Text('Payment Received ₹$finalFare — Close QR'),
            ),
          ),
        ],
      ),
    );
  }
}
