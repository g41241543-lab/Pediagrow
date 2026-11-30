import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/booking_service.dart';
import '../../../core/services/google_calendar_service.dart';
import '../../../core/services/user_service.dart';
import '../../../models/booking_consultation_model.dart';
import '../../../models/child_model.dart';
import '../../../models/doctor_model.dart';
import '../../../models/pending_order_model.dart';
import '../../../pages/pembayaran_page.dart';
import '../../../services/midtrans_service.dart';
import '../../../shared/widgets/doctor_live_avatar.dart';
import 'daftar_dokter_page.dart';
import 'status_booking_page.dart';

/// Halaman Pembayaran Konsultasi Dokter (POV Pengguna).
///
/// Pengguna melihat batas waktu pembayaran, ringkasan konsultasi, dan rincian biaya,
/// lalu membayar melalui Midtrans Snap. Jika transaksi Midtrans sudah dibuat dan belum
/// dibayar sebelum batas waktu berakhir, transaksi akan tersimpan sebagai status Pending
/// di tab Jadwal Konsultasi dan dapat dilanjutkan kembali dari halaman ini.
class PembayaranKonsultasiPage extends StatefulWidget {
  final DoctorModel doctor;
  final ChildModel child;
  final DateTime selectedDate;
  final String selectedTimeSlot;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final PendingOrderModel? existingPendingOrder;

  const PembayaranKonsultasiPage({
    super.key,
    required this.doctor,
    required this.child,
    required this.selectedDate,
    required this.selectedTimeSlot,
    required this.startDateTime,
    required this.endDateTime,
    this.existingPendingOrder,
  });

  @override
  State<PembayaranKonsultasiPage> createState() =>
      _PembayaranKonsultasiPageState();
}

class _PembayaranKonsultasiPageState extends State<PembayaranKonsultasiPage> {
  static const Color _colorPrimaryBlue = Color(0xFF3985E7);
  static const Color _colorTextBlack = Color(0xFF1A2228);
  static const Color _colorLabelGrey = Color(0xFF667781);
  static const Color _colorBorder = Color(0xFFE9EDEF);

  // Timer countdown 15 menit
  Timer? _countdownTimer;
  late DateTime _expiresAt;
  int _remainingSeconds = 15 * 60;

  bool _isProcessing = false;
  bool _isPaid = false;
  bool _isExpired = false;

  // Integrasi Midtrans
  String? _activeOrderId;
  String? _lastRedirectUrl;
  String _paymentStatus = '';
  bool _isCheckingStatus = false;
  Timer? _pollingTimer;
  int _pollCount = 0;

  @override
  void initState() {
    super.initState();

    final existing = widget.existingPendingOrder;
    if (existing != null) {
      _activeOrderId = existing.orderId;
      _lastRedirectUrl = existing.redirectUrl.isNotEmpty
          ? existing.redirectUrl
          : null;
      _paymentStatus = existing.transactionStatus.isNotEmpty
          ? existing.transactionStatus
          : 'pending';
      _expiresAt = existing.expiresAt;
      _remainingSeconds = existing.remainingSeconds;
      _isExpired = existing.isExpired;
    } else {
      _expiresAt = DateTime.now().add(const Duration(minutes: 15));
      _remainingSeconds = 15 * 60;
    }

    if (!_isExpired && _remainingSeconds > 0) {
      _startCountdown();
      if (_activeOrderId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _checkPaymentStatus(_activeOrderId!, isManual: false);
          _startPollingPaymentStatus(_activeOrderId!);
        });
      }
    } else {
      _remainingSeconds = 0;
      _isExpired = true;
      if (_activeOrderId != null) {
        BookingService().markOrderExpiredOrFailed(
          _activeOrderId!,
          status: 'expired',
          transactionStatus: 'expire',
        );
      }
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final secs = _expiresAt.difference(DateTime.now()).inSeconds;
      if (secs > 0) {
        if (mounted) {
          setState(() {
            _remainingSeconds = secs;
          });
        }
      } else {
        timer.cancel();
        _handlePaymentDeadlineExpired();
      }
    });
  }

  Future<void> _handlePaymentDeadlineExpired() async {
    if (_isPaid || _isExpired) return;
    _pollingTimer?.cancel();

    if (mounted) {
      setState(() {
        _remainingSeconds = 0;
        _isExpired = true;
      });
    }

    if (_activeOrderId != null) {
      await BookingService().markOrderExpiredOrFailed(
        _activeOrderId!,
        status: 'expired',
        transactionStatus: 'expire',
      );
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  String _formatTimer(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text.replaceAll(' ', '')));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label berhasil disalin ke clipboard',
          style: GoogleFonts.lato(fontSize: 13),
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _resolveUserId() {
    final user = UserService().currentUser;
    if (user.id.isNotEmpty) return user.id;
    if (widget.child.ownerId.isNotEmpty) return widget.child.ownerId;
    return 'unknown-user';
  }

  PendingOrderModel _buildCurrentPendingOrder({
    required String orderId,
    required String redirectUrl,
    String status = 'pending',
    String transactionStatus = 'pending',
  }) {
    final amount = widget.doctor.effectiveFee > 0
        ? widget.doctor.effectiveFee
        : 35000;
    return PendingOrderModel(
      orderId: orderId,
      userId: _resolveUserId(),
      amount: amount,
      status: status,
      transactionStatus: transactionStatus,
      redirectUrl: redirectUrl,
      doctor: widget.doctor,
      child: widget.child,
      scheduledDate: widget.selectedDate,
      scheduledTimeSlot: widget.selectedTimeSlot,
      scheduledStartDateTime: widget.startDateTime,
      scheduledEndDateTime: widget.endDateTime,
      createdAt: widget.existingPendingOrder?.createdAt ?? DateTime.now(),
      expiresAt: _expiresAt,
    );
  }

  /// Memulai proses pembayaran via Midtrans Snap
  Future<void> _handlePayment() async {
    if (_isProcessing || _isPaid || _isExpired) return;

    // Jika transaksi sudah pernah dibuat dan belum dibayar, buka kembali WebView Snap
    if (_activeOrderId != null && _lastRedirectUrl != null) {
      await _openMidtransWebPage(_lastRedirectUrl!, _activeOrderId!);
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    final orderId =
        _activeOrderId ?? 'ORDER-${DateTime.now().millisecondsSinceEpoch}';
    final amount = widget.doctor.effectiveFee > 0
        ? widget.doctor.effectiveFee
        : 35000;

    final user = UserService().currentUser;
    final customerName = user.name.trim().isNotEmpty && user.name != 'Tamu'
        ? user.name.trim()
        : 'Orang Tua ${widget.child.name}';
    final customerEmail = user.email.trim().isNotEmpty
        ? user.email.trim()
        : 'pengguna@pediagrow.id';

    // Panggil backend Midtrans untuk membuat transaksi Snap
    try {
      final redirectUrl = await MidtransService().buatTransaksi(
        orderId: orderId,
        amount: amount,
        customerName: customerName,
        customerEmail: customerEmail,
      );

      if (!mounted) return;

      final deadline = DateTime.now().add(const Duration(minutes: 15));
      _expiresAt = deadline;
      _remainingSeconds = 15 * 60;
      _startCountdown();

      final pendingOrder = _buildCurrentPendingOrder(
        orderId: orderId,
        redirectUrl: redirectUrl,
      );
      await BookingService().upsertPendingOrder(pendingOrder);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _activeOrderId = orderId;
        _lastRedirectUrl = redirectUrl;
        _paymentStatus = 'pending';
      });

      // Buka antarmuka pembayaran Snap di WebView
      await _openMidtransWebPage(redirectUrl, orderId);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.lato(fontSize: 13)),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'TUTUP',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  /// Membuka halaman WebView Midtrans Snap dan memulai pemeriksaan status saat kembali
  Future<void> _openMidtransWebPage(String redirectUrl, String orderId) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            PembayaranPage(redirectUrl: redirectUrl, orderId: orderId),
      ),
    );

    if (!mounted || _isExpired || _isPaid) return;

    // 1. Cek status pembayaran segera setelah pengguna kembali dari WebView
    await _checkPaymentStatus(orderId, isManual: false);

    // 2. Mulai polling otomatis tiap 4 detik (maks 5 menit)
    if (mounted && !_isPaid && !_isExpired) {
      _startPollingPaymentStatus(orderId);
    }
  }

  /// Polling otomatis ke backend tiap 4 detik sampai settlement/capture atau expire/cancel/deny
  void _startPollingPaymentStatus(String orderId) {
    _pollingTimer?.cancel();
    _pollCount = 0;

    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      _pollCount++;
      // Maks 75 kali x 4 detik = 300 detik (5 menit)
      if (_pollCount > 75 || _isPaid || _isExpired || !mounted) {
        timer.cancel();
        return;
      }

      await _checkPaymentStatus(orderId, isManual: false);
    });
  }

  /// Mengecek status transaksi ke backend Midtrans
  Future<void> _checkPaymentStatus(
    String orderId, {
    bool isManual = false,
  }) async {
    if (_isCheckingStatus || _isPaid || _isExpired) return;

    if (mounted) {
      setState(() {
        _isCheckingStatus = true;
      });
    }

    try {
      final status = await MidtransService().cekStatus(orderId);
      debugPrint('[Midtrans Status] Order $orderId -> $status');

      if (!mounted) return;

      setState(() {
        _paymentStatus = status;
      });

      if (MidtransService.isPaid(status)) {
        // Pembayaran terkonfirmasi berhasil
        _pollingTimer?.cancel();
        _countdownTimer?.cancel();
        await _onPaymentSuccess(orderId, status);
      } else if (MidtransService.isFailed(status)) {
        // Pembayaran gagal atau kadaluarsa
        _pollingTimer?.cancel();
        await _onPaymentFailed(orderId, status);
      } else {
        // Status masih pending
        if (isManual && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Status pembayaran: Menunggu pembayaran (pending).',
                style: GoogleFonts.lato(fontSize: 13),
              ),
              backgroundColor: const Color(0xFF1E293B),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[Midtrans Status Check Error]: $e');
      if (isManual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mengecek status: ${e.toString().replaceFirst("Exception: ", "")}',
              style: GoogleFonts.lato(fontSize: 13),
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingStatus = false;
        });
      }
    }
  }

  /// Menangani keberhasilan pembayaran (settlement / capture)
  Future<void> _onPaymentSuccess(String orderId, String transStatus) async {
    if (_isPaid) return;

    setState(() {
      _isPaid = true;
    });

    final pendingOrder = _buildCurrentPendingOrder(
      orderId: orderId,
      redirectUrl: _lastRedirectUrl ?? '',
      status: 'paid',
      transactionStatus: transStatus,
    );

    final newBooking = await BookingService().finalizePaidOrder(
      order: pendingOrder,
      transStatus: transStatus,
      triggerNotifications: true,
    );

    if (!mounted) return;

    // Tampilkan Alert Dialog Sukses
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _buildSuccessDialog(ctx, newBooking),
    );
  }

  /// Menangani kegagalan pembayaran (expire / cancel / deny)
  Future<void> _onPaymentFailed(String orderId, String transStatus) async {
    await BookingService().markOrderExpiredOrFailed(
      orderId,
      status: 'failed',
      transactionStatus: transStatus,
    );

    if (mounted) {
      setState(() {
        _isExpired = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Transaksi $transStatus. Silakan lakukan pemesanan ulang.',
            style: GoogleFonts.lato(fontSize: 13),
          ),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ─── DIALOG PEMBAYARAN & BOOKING BERHASIL ──────────────────────────────────
  Widget _buildSuccessDialog(
    BuildContext ctx,
    BookingConsultationModel booking,
  ) {
    final isDark = Theme.of(ctx).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1A2228) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Lingkaran Centang Hijau
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.28),
                  width: 2,
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 44,
                  color: Color(0xFF10B981),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Judul: "Pembayaran Selesai"
            Text(
              'Pembayaran Selesai',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
              ),
            ),
            const SizedBox(height: 8),

            // Subtitle
            Text(
              'Jadwal konsultasi Anda bersama ${widget.doctor.name} telah berhasil terkonfirmasi.',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 13,
                color: isDark ? const Color(0xFF8696A0) : _colorLabelGrey,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),

            // Info Box Tersambung ke Google Kalender
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E3A8A).withValues(alpha: 0.18)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF2563EB).withValues(alpha: 0.4)
                      : const Color(0xFFBFDBFE),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1A2228) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFBFDBFE),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: _colorPrimaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tersambung ke Google Kalender',
                          style: GoogleFonts.lato(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF1E40AF),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Kegiatan pada ${booking.formattedDate} (${booking.scheduledTimeSlot}) otomatis didaftarkan ke Google Kalender Anda dengan alarm pengingat.',
                          style: GoogleFonts.lato(
                            fontSize: 11.5,
                            color: isDark
                                ? const Color(0xFFD1D7DB)
                                : const Color(0xFF3B5998),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Tombol 1: Buka di Google Kalender (Opsional)
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _colorPrimaryBlue, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(
                  Icons.event_note_rounded,
                  color: _colorPrimaryBlue,
                  size: 20,
                ),
                label: Text(
                  'Buka di Google Kalender',
                  style: GoogleFonts.lato(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: _colorPrimaryBlue,
                  ),
                ),
                onPressed: () {
                  final url =
                      booking.googleCalendarUrl ??
                      GoogleCalendarService().generateCalendarUrl(booking);
                  BookingService().launchGoogleCalendar(url);
                },
              ),
            ),
            const SizedBox(height: 10),

            // Tombol 2: Lihat Status Booking / Detail Booking
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _colorPrimaryBlue,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => StatusBookingPage(booking: booking),
                    ),
                  );
                },
                child: Text(
                  'Lihat Status Booking',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isProcessing) return;
        _confirmCancelPayment(context);
      },
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0B1014)
            : const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1A2228) : Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: isDark ? Colors.white : _colorTextBlack,
            ),
            onPressed: _isProcessing
                ? null
                : () => _confirmCancelPayment(context),
          ),
          title: Text(
            'Pembayaran Konsultasi',
            style: GoogleFonts.lato(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : _colorTextBlack,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              color: isDark ? const Color(0xFF2C363D) : _colorBorder,
              height: 1,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Banner Countdown Waktu Pembayaran
              _buildTimerBanner(isDark),
              const SizedBox(height: 14),

              // 2. Banner Status Transaksi Midtrans (muncul saat transaksi aktif / pending)
              if (_activeOrderId != null && !_isPaid) ...[
                _buildMidtransOrderBanner(isDark),
                const SizedBox(height: 14),
              ],

              // 3. Card Ringkasan Konsultasi
              _buildConsultationSummaryCard(isDark),
              const SizedBox(height: 14),

              // 4. Card Rincian Biaya
              _buildPaymentDetailCard(isDark),

              // 5. Tombol Batalkan Pesanan untuk transaksi Pending
              if (_activeOrderId != null && !_isPaid && !_isExpired) ...[
                const SizedBox(height: 16),
                _buildCancelOrderButton(isDark),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomBar(isDark),
      ),
    );
  }

  void _navigateToJadwalKonsultasiTab() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const DaftarDokterPage(initialTabIndex: 1),
      ),
      (route) => false,
    );
  }

  Future<void> _cancelActiveOrder() async {
    final orderId = _activeOrderId;
    if (orderId == null) return;

    _countdownTimer?.cancel();
    _pollingTimer?.cancel();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await BookingService().markOrderExpiredOrFailed(
      orderId,
      status: 'cancelled',
      transactionStatus: 'cancel',
    );

    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Pesanan konsultasi berhasil dibatalkan.',
          style: GoogleFonts.lato(fontSize: 13),
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );

    if (widget.existingPendingOrder != null && navigator.canPop()) {
      navigator.pop();
    } else {
      _navigateToJadwalKonsultasiTab();
    }
  }

  void _showCancelOrderDialog() {
    if (_activeOrderId == null || _isPaid || _isExpired) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFEF4444),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Batalkan Pesanan?',
                style: GoogleFonts.lato(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : _colorTextBlack,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin membatalkan pesanan konsultasi bersama ${widget.doctor.name} (${widget.selectedTimeSlot})?\n\nPesanan yang dibatalkan akan dihapus dari daftar jadwal pending.',
          style: GoogleFonts.lato(
            fontSize: 13.5,
            height: 1.45,
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  child: Text(
                    'Kembali',
                    style: GoogleFonts.lato(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _cancelActiveOrder();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Ya, Batalkan',
                    style: GoogleFonts.lato(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCancelOrderButton(bool isDark) {
    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFCA5A5),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _showCancelOrderDialog,
          hoverColor: isDark
              ? const Color(0xFF7F1D1D).withValues(alpha: 0.25)
              : const Color(0xFFFEF2F2),
          splashColor: const Color(0xFFEF4444).withValues(alpha: 0.12),
          highlightColor: const Color(0xFFEF4444).withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cancel_outlined,
                color: Color(0xFFEF4444),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Batalkan Pesanan',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFEF4444),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmCancelPayment(BuildContext context) {
    if (_isPaid) {
      _navigateToJadwalKonsultasiTab();
      return;
    }

    if (_isExpired) {
      Navigator.of(context).pop();
      return;
    }

    // Jika sudah ada transaksi Midtrans aktif (Pending)
    if (_activeOrderId != null) {
      if (widget.existingPendingOrder != null) {
        // Dibuka dari tab Jadwal Konsultasi: langsung kembali ke daftar jadwal
        Navigator.of(context).pop();
        return;
      }

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Pembayaran Masih Pending',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Jadwal konsultasi Anda disimpan dengan status Pending hingga batas waktu pembayaran berakhir. Anda dapat melanjutkannya dari menu Jadwal Konsultasi.',
            style: GoogleFonts.lato(fontSize: 13.5, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _cancelActiveOrder();
              },
              child: Text(
                'Batalkan Pesanan',
                style: GoogleFonts.lato(
                  color: const Color(0xFFEF4444),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _navigateToJadwalKonsultasiTab();
              },
              child: Text(
                'Ke Jadwal Konsultasi',
                style: GoogleFonts.lato(
                  color: _colorPrimaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _colorPrimaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Lanjutkan Bayar',
                style: GoogleFonts.lato(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Belum membuat transaksi Midtrans
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Batalkan Pembayaran?',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Jadwal konsultasi belum tersimpan. Jika keluar sekarang, pemesanan sesi ini tidak akan dicatat.',
          style: GoogleFonts.lato(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Lanjutkan Pembayaran',
              style: GoogleFonts.lato(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'Batalkan',
              style: GoogleFonts.lato(
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── 1. BANNER TIMER COUNTDOWN ─────────────────────────────────────────────
  Widget _buildTimerBanner(bool isDark) {
    final bgColor = _isExpired
        ? (isDark
              ? const Color(0xFF7F1D1D).withValues(alpha: 0.25)
              : const Color(0xFFFEF2F2))
        : (isDark
              ? const Color(0xFF1E3A8A).withValues(alpha: 0.18)
              : const Color(0xFFEFF6FF));
    final borderColor = _isExpired
        ? (isDark
              ? const Color(0xFFDC2626).withValues(alpha: 0.5)
              : const Color(0xFFFECACA))
        : (isDark
              ? const Color(0xFF2563EB).withValues(alpha: 0.4)
              : const Color(0xFFBFDBFE));
    final accentColor = _isExpired
        ? const Color(0xFFDC2626)
        : (isDark ? const Color(0xFF93C5FD) : _colorPrimaryBlue);
    final textColor = _isExpired
        ? (isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B))
        : (isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            _isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
            size: 20,
            color: accentColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isExpired
                  ? 'Batas waktu pembayaran telah berakhir'
                  : 'Selesaikan pembayaran dalam waktu',
              style: GoogleFonts.lato(
                fontSize: 12.5,
                color: textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _isExpired
                  ? const Color(0xFFDC2626)
                  : (isDark ? const Color(0xFF2563EB) : _colorPrimaryBlue),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _formatTimer(_remainingSeconds),
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── 2. CARD RINGKASAN KONSULTASI ──────────────────────────────────────────
  Widget _buildConsultationSummaryCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2C363D) : _colorBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DoctorLiveAvatar(
                doctorId: widget.doctor.id,
                doctorName: widget.doctor.name,
                fallbackPhoto:
                    widget.doctor.avatarUrl ?? widget.doctor.assetImagePath,
                size: 46,
                shape: BoxShape.circle,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.doctor.name,
                      style: GoogleFonts.lato(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? const Color(0xFFE9EDEF)
                            : _colorTextBlack,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.doctor.specialization,
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: _colorPrimaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF2C363D) : _colorBorder,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pasien Anak',
                style: GoogleFonts.lato(fontSize: 12, color: _colorLabelGrey),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.child.name,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jadwal Konsultasi',
                style: GoogleFonts.lato(fontSize: 12, color: _colorLabelGrey),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${widget.selectedDate.day}/${widget.selectedDate.month}/${widget.selectedDate.year} • ${widget.selectedTimeSlot}',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── 3. CARD RINCIAN BIAYA ─────────────────────────────────────────────────
  Widget _buildPaymentDetailCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2C363D) : _colorBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rincian Biaya',
            style: GoogleFonts.lato(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Jasa Konsultasi Dokter (30 Menit)',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(fontSize: 12.5, color: _colorLabelGrey),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.doctor.consultationFeeFormatted,
                style: GoogleFonts.lato(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Biaya Layanan Aplikasi',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(fontSize: 12.5, color: _colorLabelGrey),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Gratis',
                style: GoogleFonts.lato(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF10B981),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF2C363D) : _colorBorder,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Total Pembayaran',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFE9EDEF) : _colorTextBlack,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.doctor.consultationFeeFormatted,
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? const Color(0xFF93C5FD)
                          : _colorPrimaryBlue,
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => _copyToClipboard(
                      widget.doctor.effectiveFee.toString(),
                      'Nominal pembayaran',
                    ),
                    borderRadius: BorderRadius.circular(4),
                    child: const Padding(
                      padding: EdgeInsets.all(2.0),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 15,
                        color: _colorPrimaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── BANNER STATUS TRANSAKSI MIDTRANS ───────────────────────────────────────
  Widget _buildMidtransOrderBanner(bool isDark) {
    if (_activeOrderId == null || _isPaid) return const SizedBox.shrink();

    final isPending =
        !_isExpired &&
        (_paymentStatus.isEmpty || _paymentStatus.toLowerCase() == 'pending');
    final badgeText = _isExpired
        ? 'EXPIRED'
        : (_paymentStatus.isNotEmpty
              ? _paymentStatus.toUpperCase()
              : 'PENDING');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFF86EFAC),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 18,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaksi Midtrans Aktif',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: isDark ? Colors.white : const Color(0xFF166534),
                      ),
                    ),
                    Text(
                      _activeOrderId!,
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPending
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.lato(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: isPending
                        ? const Color(0xFFB45309)
                        : const Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (!_isExpired) ...[
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: isDark ? const Color(0xFF38BDF8) : _colorPrimaryBlue,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  _isExpired
                      ? 'Transaksi melewati batas waktu pembayaran. Silakan buat pemesanan baru.'
                      : 'Sistem mengecek status otomatis tiap 4 detik (Snap / QRIS).',
                  style: GoogleFonts.lato(
                    fontSize: 11.5,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          if (!_isExpired) ...[
            const SizedBox(height: 10),
            // Tombol Salin Order ID, Salin Link, dan Buka di Browser
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      _copyToClipboard(_activeOrderId!, 'Order ID'),
                  icon: const Icon(Icons.copy_rounded, size: 13),
                  label: Text(
                    'Salin Order ID',
                    style: GoogleFonts.lato(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? Colors.white
                        : const Color(0xFF166534),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF475569)
                          : const Color(0xFF86EFAC),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                if (_lastRedirectUrl != null) ...[
                  OutlinedButton.icon(
                    onPressed: () => _copyToClipboard(
                      _lastRedirectUrl!,
                      'Link Pembayaran',
                    ),
                    icon: const Icon(Icons.link_rounded, size: 14),
                    label: Text(
                      'Salin Link Bayar',
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _colorPrimaryBlue,
                      side: const BorderSide(color: Color(0xFF93C5FD)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final uri = Uri.parse(_lastRedirectUrl!);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_browser_rounded, size: 14),
                    label: Text(
                      'Buka di Chrome',
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _colorPrimaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ─── BOTTOM ACTION BAR ─────────────────────────────────────────────────────
  Widget _buildBottomBar(bool isDark) {
    if (_isExpired) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2228) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF2C363D) : _colorBorder,
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF64748B),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Kembali',
                style: GoogleFonts.lato(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_activeOrderId != null && !_isPaid) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2228) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF2C363D) : _colorBorder,
              width: 1,
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              // Tombol Buka Halaman Bayar lagi jika perlu
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      if (_lastRedirectUrl != null && _activeOrderId != null) {
                        _openMidtransWebPage(
                          _lastRedirectUrl!,
                          _activeOrderId!,
                        );
                      } else {
                        _handlePayment();
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 15),
                    label: Text(
                      'Buka Bayar',
                      style: GoogleFonts.lato(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _colorPrimaryBlue,
                      side: const BorderSide(
                        color: _colorPrimaryBlue,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Tombol Cek Status Manual
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _isCheckingStatus
                        ? null
                        : () => _checkPaymentStatus(
                            _activeOrderId!,
                            isManual: true,
                          ),
                    icon: _isCheckingStatus
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.refresh,
                            size: 17,
                            color: Colors.white,
                          ),
                    label: Text(
                      _isCheckingStatus ? 'Memeriksa...' : 'Cek Status Bayar',
                      style: GoogleFonts.lato(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _colorPrimaryBlue,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2228) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF2C363D) : _colorBorder,
            width: 1,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _handlePayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: _colorPrimaryBlue,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Center(
                    child: Text(
                      'Bayar Sekarang',
                      style: GoogleFonts.lato(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
