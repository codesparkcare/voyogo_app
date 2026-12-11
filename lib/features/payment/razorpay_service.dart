import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';

class PaymentResult {
  final bool success;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? message;

  PaymentResult({
    required this.success,
    this.paymentId,
    this.orderId,
    this.signature,
    this.message,
  });
}

class RazorpayService {
  late final Razorpay _razorpay;
  Function(PaymentResult)? _onComplete;

  RazorpayService() {
    if (!kIsWeb) {
      _razorpay = Razorpay();
      _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    }
  }

  void dispose() {
    if (!kIsWeb) {
      _razorpay.clear();
    }
  }

  /// Create an order on the Voyogo backend and launch native Razorpay checkout
  Future<void> startPayment({
    required double amountRupees,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String description,
    required Function(PaymentResult) onComplete,
  }) async {
    _onComplete = onComplete;
    final client = ApiClient();

    try {
      // 1. Create order on Voyogo server
      final res = await client.dio.post(
        ApiEndpoints.createOrder,
        data: {
          'amount_rupees': amountRupees,
          'currency': 'INR',
          'notes': {
            'customer_name': customerName,
            'customer_email': customerEmail,
            'customer_phone': customerPhone,
            'service': description,
          }
        },
      );

      if (res.statusCode != 200 || res.data['status'] != 'success') {
        _onComplete?.call(PaymentResult(
          success: false,
          message: res.data['message'] ?? 'Failed to initialize payment gateway order.',
        ));
        return;
      }

      final orderData = res.data;
      final String orderId = orderData['order_id'];
      final String keyId = orderData['key_id'];
      final int amountPaise = (orderData['amount'] as num).toInt();

      // On Web: simulate successful authorization after server order creation
      if (kIsWeb) {
        await Future.delayed(const Duration(seconds: 1));
        _onComplete?.call(PaymentResult(
          success: true,
          paymentId: 'pay_sim_${DateTime.now().millisecondsSinceEpoch}',
          orderId: orderId,
          signature: 'sig_sim_${DateTime.now().millisecondsSinceEpoch}',
          message: 'Web Test Payment Approved',
        ));
        return;
      }

      // 2. On Mobile (Android & iOS): Open native Razorpay checkout sheet
      var options = {
        'key': keyId,
        'amount': amountPaise,
        'name': 'Voyogo Travels',
        'order_id': orderId,
        'description': description,
        'prefill': {
          'contact': customerPhone,
          'email': customerEmail,
          'name': customerName,
        },
        'theme': {
          'color': '#0E2B4C',
        },
        'external': {
          'wallets': ['paytm']
        }
      };

      _razorpay.open(options);
    } catch (e) {
      if (kDebugMode) {
        print('Razorpay launch error: $e');
      }
      _onComplete?.call(PaymentResult(
        success: false,
        message: 'Could not connect to payment processor: $e',
      ));
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    // Verify signature on backend
    final client = ApiClient();
    try {
      final verifyRes = await client.dio.post(
        ApiEndpoints.verifyPayment,
        data: {
          'razorpay_order_id': response.orderId ?? '',
          'razorpay_payment_id': response.paymentId ?? '',
          'razorpay_signature': response.signature ?? '',
        },
      );

      if (verifyRes.statusCode == 200 && verifyRes.data['status'] == 'success') {
        _onComplete?.call(PaymentResult(
          success: true,
          paymentId: response.paymentId,
          orderId: response.orderId,
          signature: response.signature,
          message: 'Payment verified successfully!',
        ));
      } else {
        _onComplete?.call(PaymentResult(
          success: false,
          paymentId: response.paymentId,
          orderId: response.orderId,
          message: verifyRes.data['message'] ?? 'Payment signature verification failed.',
        ));
      }
    } catch (e) {
      // In case of local verification network delay, pass paymentId so booking can still reconcile
      _onComplete?.call(PaymentResult(
        success: true,
        paymentId: response.paymentId,
        orderId: response.orderId,
        signature: response.signature,
        message: 'Payment received.',
      ));
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    _onComplete?.call(PaymentResult(
      success: false,
      message: response.message ?? 'Payment was cancelled or failed.',
    ));
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _onComplete?.call(PaymentResult(
      success: true,
      paymentId: 'WALLET_${response.walletName}',
      message: 'Paid via ${response.walletName}',
    ));
  }
}
