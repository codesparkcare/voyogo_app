import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/voyogo_header.dart';
import '../../../core/widgets/voyogo_nav_drawer.dart';
import '../../auth/services/user_session_service.dart';
import '../models/flight.dart';
import '../models/passenger.dart';
import '../services/airport_catalog_service.dart';
import '../services/flight_web_review_service.dart';
import 'flight_fare_rules_modal.dart';

class _PromoOffer {
  final String code;
  final double discount;
  final String badgeText;
  final String description;

  const _PromoOffer({
    required this.code,
    required this.discount,
    required this.badgeText,
    required this.description,
  });
}

class PassengerDetailsScreen extends StatefulWidget {
  final Flight flight;
  final Flight? returnFlight;
  final String tui;
  final int adults;
  final int children;
  final int infants;
  final DateTime deptDate;
  final String cabinClass;
  final DateTime? returnDate;
  final String? fromCity;
  final String? toCity;
  final String? searchFareType;
  final double? pairedGrossFare;
  final double? pairedNetFare;
  final double? onwardSpAmount;
  final double? returnSpAmount;
  final String? returnTui;
  final bool? isInternational;
  final bool enableLiveRevalidation;

  const PassengerDetailsScreen({
    super.key,
    required this.flight,
    this.returnFlight,
    required this.tui,
    required this.adults,
    required this.children,
    required this.infants,
    required this.deptDate,
    required this.cabinClass,
    this.returnDate,
    this.fromCity,
    this.toCity,
    this.searchFareType,
    this.pairedGrossFare,
    this.pairedNetFare,
    this.onwardSpAmount,
    this.returnSpAmount,
    this.returnTui,
    this.isInternational,
    this.enableLiveRevalidation = true,
  });

  @override
  State<PassengerDetailsScreen> createState() => _PassengerDetailsScreenState();
}

class _PassengerDetailsScreenState extends State<PassengerDetailsScreen> {
  static const Set<String> _domesticIndianCodes = {
    'DEL', 'BOM', 'BLR', 'MAA', 'HYD', 'CCU', 'GOI', 'GOX', 'COK', 'AMD',
    'PNQ', 'JAI', 'TRV', 'ATQ', 'BBI', 'IXC', 'IXB', 'VTZ', 'PAT', 'GAU',
    'LKO', 'NAG', 'IDR', 'SXR', 'IXR', 'BDQ', 'IXE', 'TRZ', 'CJB', 'VNS',
    'UDR', 'IXJ', 'IMF', 'RPR', 'DED', 'IXA', 'IXZ', 'IXL', 'IXD', 'IXU',
    'JGA', 'JDH', 'AJL', 'DMU', 'TEZ', 'IXS', 'SHL', 'IXV', 'IXW', 'IXP',
    'IXT', 'IXY', 'HJR', 'BHO', 'GWL', 'JLR', 'TIR', 'VGA',
  };

  static const List<_PromoOffer> _promoOffers = [
    _PromoOffer(
      code: 'ATRBL',
      discount: 450,
      badgeText: 'Save 450',
      description: 'Applicable on RBL Bank Credit/Debit Cards, T&C Apply. Flat Off ₹ 450',
    ),
    _PromoOffer(
      code: 'ZEROFEE',
      discount: 350,
      badgeText: 'Save 350',
      description: '#NoConvenienceFee. Choose this promo to get a discount of ₹ 350',
    ),
    _PromoOffer(
      code: 'RAINYDEAL',
      discount: 218,
      badgeText: 'Save 218',
      description: '#AkbarSpecial - Choose this promo to enjoy a discount of ₹ 218',
    ),
    _PromoOffer(
      code: 'ATAUDD',
      discount: 200,
      badgeText: 'Save 200',
      description: 'Applicable on AU Small Financial Bank Debit/Credit Card, T&C Apply. Flat Off ₹ 200',
    ),
    _PromoOffer(
      code: 'ATDBS',
      discount: 200,
      badgeText: 'Save 200',
      description: 'Applicable on DBS Bank Credit/Debit Cards, T&C Apply. Flat Off ₹ 200',
    ),
    _PromoOffer(
      code: 'VOYOGO500',
      discount: 500,
      badgeText: 'Save 500',
      description: 'Exclusive Voyogo Special. Flat ₹ 500 Instant Discount on all bookings!',
    ),
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey _fareOptionsKey = GlobalKey();
  final _formKey = GlobalKey<FormState>();

  final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹ ',
    decimalDigits: 0,
  );
  final _numFmt = NumberFormat.decimalPattern('en_IN');

  late List<Passenger> _passengers;
  late List<TextEditingController> _firstNameCtrls;
  late List<TextEditingController> _lastNameCtrls;
  late List<TextEditingController> _dobCtrls;
  late List<TextEditingController> _passportNoCtrls;
  late List<TextEditingController> _passportExpCtrls;
  late List<TextEditingController> _ffNumberCtrls;
  late Set<int> _expandedPaxIndices;
  final Set<int> _expandedFfIndices = {};

  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _gstNumberCtrl = TextEditingController();
  final TextEditingController _gstCompanyCtrl = TextEditingController();
  final TextEditingController _promoInputCtrl = TextEditingController();

  String _dialCode = '+91';
  bool _includeGst = false;
  bool _ackReturnTicket = true;

  // Collapsible flight summary cards
  bool _onwardExpanded = true;
  bool _returnExpanded = true;

  // Live revalidation state
  bool _isRevalidating = false;
  FlightReviewRevalidation? _revalidation;
  late String _resolvedTui;

  // Fare options / tiers
  int _activeFareSector = 0; // 0 = onward, 1 = return
  String _selectedOnwardTierKey = 'Value';
  String _selectedReturnTierKey = 'Value';
  double _onwardTierDelta = 0;
  double _returnTierDelta = 0;

  // Safety & Insurance
  String? _safetyOption; // null | 'zero_cancellation' | 'refundable'
  bool _travelInsurance = false;

  // Expandable fare breakdown toggles
  bool _expandBaseFare = false;
  bool _expandTaxes = false;
  bool _expandInsurance = false;

  // Promo state
  String _selectedPromoCode = 'ATFLY';
  double _appliedPromoDiscount = 0; // ATFLY is cosmetic display discount
  String? _promoFeedback;
  bool _promoError = false;

  bool get _isInternationalRoute {
    if (widget.isInternational != null) return widget.isInternational!;
    final from = widget.flight.fromCode.trim().toUpperCase();
    final to = widget.flight.toCode.trim().toUpperCase();
    return !_domesticIndianCodes.contains(from) ||
        !_domesticIndianCodes.contains(to);
  }

  int get _totalPax => math.max(1, widget.adults + widget.children + widget.infants);

  double get _initialFlightGross {
    if ((widget.pairedGrossFare ?? 0) > 0) return widget.pairedGrossFare!;
    double legTotal(Flight f) => f.isTotalGroupFare
        ? f.price
        : f.price * math.max(1, widget.adults + widget.children);
    return legTotal(widget.flight) +
        (widget.returnFlight != null ? legTotal(widget.returnFlight!) : 0.0);
  }

  double get _baseFlightFare {
    if (_revalidation != null && _revalidation!.baseFare > 0) {
      return _revalidation!.baseFare;
    }
    return (_initialFlightGross * 0.788).roundToDouble();
  }

  double get _taxesFare {
    if (_revalidation != null && _revalidation!.taxes > 0) {
      return _revalidation!.taxes;
    }
    return math.max(0, _initialFlightGross - _baseFlightFare).roundToDouble();
  }

  double get _displayCosmeticDiscount =>
      _revalidation?.displayDiscount ??
      math.max(18.0, (_initialFlightGross * 0.003 + 18).roundToDouble());

  double get _safetyAmount {
    if (_safetyOption == 'zero_cancellation') return 2365.0 * _totalPax;
    if (_safetyOption == 'refundable') return 1467.0 * _totalPax;
    return 0.0;
  }

  double get _insuranceAmount => _travelInsurance ? (199.0 * _totalPax) : 0.0;

  double get _tierDeltaTotal => _onwardTierDelta + _returnTierDelta;

  double get _grandTotal => math.max(
        0.0,
        _baseFlightFare +
            _tierDeltaTotal +
            _taxesFare +
            _safetyAmount +
            _insuranceAmount -
            _appliedPromoDiscount,
      );

  @override
  void initState() {
    super.initState();
    _resolvedTui = widget.tui;
    AirportCatalogService.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });

    _passengers = [];
    for (int i = 0; i < widget.adults; i++) {
      _passengers.add(
        Passenger(
          type: 'Adult',
          title: 'Mr',
          gender: 'Male',
          nationality: 'Indian',
          issuingCountry: 'India',
        ),
      );
    }
    for (int i = 0; i < widget.children; i++) {
      _passengers.add(
        Passenger(
          type: 'Child',
          title: 'Master',
          gender: 'Male',
          nationality: 'Indian',
          issuingCountry: 'India',
        ),
      );
    }
    for (int i = 0; i < widget.infants; i++) {
      _passengers.add(
        Passenger(
          type: 'Infant',
          title: 'Miss',
          gender: 'Female',
          nationality: 'Indian',
          issuingCountry: 'India',
        ),
      );
    }

    _firstNameCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _lastNameCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _dobCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _passportNoCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _passportExpCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _ffNumberCtrls = List.generate(_passengers.length, (_) => TextEditingController());
    _expandedPaxIndices = {0};

    if (widget.enableLiveRevalidation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _runLiveRevalidation();
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      ..._firstNameCtrls,
      ..._lastNameCtrls,
      ..._dobCtrls,
      ..._passportNoCtrls,
      ..._passportExpCtrls,
      ..._ffNumberCtrls,
      _phoneCtrl,
      _emailCtrl,
      _gstNumberCtrl,
      _gstCompanyCtrl,
      _promoInputCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _runLiveRevalidation() async {
    setState(() => _isRevalidating = true);
    final res = await FlightWebReviewService.instance.revalidateReview(
      flight: widget.flight,
      returnFlight: widget.returnFlight,
      tui: widget.tui,
      adults: widget.adults,
      children: widget.children,
      infants: widget.infants,
      cabinClass: widget.cabinClass,
      isInternational: _isInternationalRoute,
      fromCity: widget.fromCity,
      toCity: widget.toCity,
      searchFareType: widget.searchFareType,
      pairedGrossFare: widget.pairedGrossFare,
      pairedNetFare: widget.pairedNetFare,
      onwardSpAmount: widget.onwardSpAmount,
      returnSpAmount: widget.returnSpAmount,
      returnTui: widget.returnTui,
    );
    if (!mounted) return;
    setState(() {
      _isRevalidating = false;
      if (res != null) {
        _revalidation = res;
        if (res.tui.isNotEmpty) _resolvedTui = res.tui;
      }
    });
  }



  void _scrollToFareOptions() {
    final ctx = _fareOptionsKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _selectPromo(String code, double discountAmt) {
    setState(() {
      _selectedPromoCode = code;
      _appliedPromoDiscount = discountAmt;
      _promoError = false;
      final shown = discountAmt > 0 ? discountAmt : _displayCosmeticDiscount;
      _promoFeedback =
          'Promo code $code applied! Saved ${_currency.format(shown.round())}.';
    });
  }

  void _applyCustomPromo() {
    final code = _promoInputCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _promoError = true;
        _promoFeedback = 'Please enter a valid promo code.';
      });
      return;
    }
    const discountMap = <String, double>{
      'VOYOGO500': 500,
      'ATRBL': 450,
      'ZEROFEE': 350,
      'RAINYDEAL': 218,
      'ATAUDD': 200,
      'ATDBS': 200,
      'ATFLY': 0,
      'SWADES': 500,
    };
    _selectPromo(code, discountMap[code] ?? 150);
  }

  List<FareTierOption> _tiersForSector({required bool isReturn}) {
    final live = isReturn
        ? (_revalidation?.returnTiers ?? const <FareTierOption>[])
        : (_revalidation?.onwardTiers ?? const <FareTierOption>[]);
    if (live.isNotEmpty) return live;

    final leg = isReturn ? widget.returnFlight : widget.flight;
    final legTotal = leg != null
        ? (leg.isTotalGroupFare ? leg.price : leg.price * _totalPax)
        : 0.0;
    final perPax = (legTotal / _totalPax).roundToDouble();
    final baggage = leg?.displayBaggage ?? 'As per Airline';
    final cabin = leg?.cabinBaggage ?? '7 Kg';
    final refundable = leg?.isRefundable ?? widget.flight.isRefundable;

    return [
      FareTierOption(
        key: 'Value',
        name: 'Retail Fare',
        pricePerPax: perPax > 0 ? perPax : 5000,
        deltaPerPax: 0,
        checkedBaggage: baggage,
        cabinBaggage: cabin,
        cancellationText: refundable
            ? 'Cancellation charges as per airline policy'
            : 'Non-Refundable on cancellation',
        changeText: 'Date change charges + Fare diff',
        seatText: 'Chargeable Seats',
        mealText: 'Chargeable Meals',
      ),
    ];
  }

  void _onProceedToAddons() {
    for (var i = 0; i < _passengers.length; i++) {
      _passengers[i].firstName = _firstNameCtrls[i].text.trim();
      _passengers[i].lastName = _lastNameCtrls[i].text.trim();
      _passengers[i].dob = _dobCtrls[i].text.trim();
      _passengers[i].passportNo = _passportNoCtrls[i].text.trim().toUpperCase();
      _passengers[i].passportExpiry = _passportExpCtrls[i].text.trim();
    }

    for (var i = 0; i < _passengers.length; i++) {
      if (_passengers[i].firstName.isEmpty || _passengers[i].lastName.isEmpty) {
        setState(() => _expandedPaxIndices.add(i));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter First Name & Last Name for ${_passengers[i].type} ${i + 1}.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }

    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    if (phone.length < 7 || !email.contains('@') || !email.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid mobile number and email address.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      // Auto-expand the first passenger card with missing inputs
      for (var i = 0; i < _passengers.length; i++) {
        if (_firstNameCtrls[i].text.trim().isEmpty ||
            _lastNameCtrls[i].text.trim().isEmpty) {
          setState(() => _expandedPaxIndices.add(i));
          break;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required passenger & contact details.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_isInternationalRoute && widget.returnFlight != null && !_ackReturnTicket) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please acknowledge that a return ticket is mandatory for Visit / Tourism Visa.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final reviewAdj =
        _tierDeltaTotal + _safetyAmount + _insuranceAmount - _appliedPromoDiscount;

    context.push('/flights/ssr', extra: {
      'flight': widget.flight,
      'returnFlight': widget.returnFlight,
      'tui': _resolvedTui,
      'passengers': _passengers,
      'contact': {
        'email': _emailCtrl.text.trim(),
        'phone': '$_dialCode ${_phoneCtrl.text.trim()}'.trim(),
        if (_includeGst && _gstNumberCtrl.text.trim().isNotEmpty)
          'gst_number': _gstNumberCtrl.text.trim().toUpperCase(),
        if (_includeGst && _gstCompanyCtrl.text.trim().isNotEmpty)
          'gst_company': _gstCompanyCtrl.text.trim(),
      },
      'deptDate': widget.deptDate,
      'reviewAdjustment': reviewAdj,
    });
  }

  @override
  Widget build(BuildContext context) {
    final isRoundTrip = widget.returnFlight != null;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF4F7FE),
      endDrawer: const VoyogoNavDrawer(activeKey: 'flights'),
      body: Column(
        children: [
          VoyogoHeader(
            showBackButton: true,
            scaffoldKey: _scaffoldKey,
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 110),
                children: [
                  _buildStepProgressBox(),
                  const SizedBox(height: 14),
                  _buildOtpLoginBanner(),
                  if (_isRevalidating) ...[
                    const SizedBox(height: 10),
                    _buildRevalidatingBanner(),
                  ],
                  if (_revalidation?.fareUpdated == true) ...[
                    const SizedBox(height: 12),
                    _buildFareUpdatedBanner(_revalidation!),
                  ],
                  const SizedBox(height: 14),
                  _buildReviewSubheader(),
                  const SizedBox(height: 12),
                  _buildFlightSummaryCard(
                    flight: widget.flight,
                    isReturn: false,
                    isExpanded: _onwardExpanded,
                    onToggleExpand: () =>
                        setState(() => _onwardExpanded = !_onwardExpanded),
                    selectedTierKey: _selectedOnwardTierKey,
                    overrideAircraft: _revalidation?.aircraft,
                    overrideCheckin: _revalidation?.checkinBaggage,
                    overrideCabin: _revalidation?.cabinBaggage,
                  ),
                  if (isRoundTrip) ...[
                    const SizedBox(height: 14),
                    _buildFlightSummaryCard(
                      flight: widget.returnFlight!,
                      isReturn: true,
                      isExpanded: _returnExpanded,
                      onToggleExpand: () =>
                          setState(() => _returnExpanded = !_returnExpanded),
                      selectedTierKey: _selectedReturnTierKey,
                    ),
                  ],
                  const SizedBox(height: 16),
                  _buildMoreFareOptionsSection(isRoundTrip),
                  const SizedBox(height: 16),
                  _buildSafetyFlexibilitySection(),
                  const SizedBox(height: 18),
                  _buildTravellerDetailsHeader(),
                  const SizedBox(height: 10),
                  ...List.generate(
                    _passengers.length,
                    (idx) => _buildPassengerCard(idx),
                  ),
                  const SizedBox(height: 14),
                  _buildContactInformationCard(),
                  const SizedBox(height: 16),
                  _buildFareDetailsCard(),
                  const SizedBox(height: 16),
                  _buildPromoCodeCard(),
                  const SizedBox(height: 16),
                  _buildTrustBadgesCard(),
                ],
              ),
            ),
          ),
          _buildStickyContinueBar(),
        ],
      ),
    );
  }

  Widget _buildStepProgressBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0D00205A), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.flight_takeoff, color: Color(0xFF2563EB), size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Review Your Flight Itinerary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D3470),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Complete passenger details & select fare options before add-on services',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _stepPill(
                icon: Icons.check_circle,
                label: '1. Flight Selected',
                color: const Color(0xFF16A34A),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.radio_button_checked,
                        size: 14, color: Color(0xFF2563EB)),
                    SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '2. Review & Pax Details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _stepPill(
                icon: Icons.radio_button_unchecked,
                label: '3. Add-on Services',
                color: AppColors.textMuted,
              ),
              _stepPill(
                icon: Icons.radio_button_unchecked,
                label: '4. Payment',
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpLoginBanner() {
    return ValueListenableBuilder<VoyogoUser?>(
      valueListenable: UserSessionService.instance.currentUser,
      builder: (context, user, _) {
        if (user != null) return const SizedBox.shrink();
        return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF09204B), Color(0xFF1E3A8A)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0x1E09204B), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF78B722).withValues(alpha: 0.2),
                ),
                child: const Icon(
                  Icons.lock_person,
                  color: Color(0xFF78B722),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please Sign In with Mobile OTP to Complete Booking',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Sign in to lock your fare, auto-fill passenger contact details, and receive e-tickets instantly.',
                      style: TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF78B722),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              onPressed: () => VoyogoNavDrawer.openVoyogoLogin(context),
              icon: const Icon(Icons.smartphone, size: 17),
              label: const Text(
                'Sign In with OTP',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildRevalidatingBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: const [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Verifying live airline fare, baggage & cancellation rules...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1D4ED8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFareUpdatedBanner(FlightReviewRevalidation rev) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.bolt, size: 16, color: Color(0xFFD97706)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Live Airline Fare Update',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            rev.fareChangeMsg ??
                'The airline has updated the fare based on real-time seat availability.',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
          ),
          if (rev.oldFare != null && rev.newFare != null) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              children: [
                Text(
                  'Previous Fare: ${_currency.format(rev.oldFare!.round())}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                Text(
                  'Updated Live Fare: ${_currency.format(rev.newFare!.round())}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReviewSubheader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Expanded(
          child: Text(
            'Review your flight details',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        InkWell(
          onTap: () {
            if (context.canPop()) context.pop();
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              '< Back to Search',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0284C7),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFlightSummaryCard({
    required Flight flight,
    required bool isReturn,
    required bool isExpanded,
    required VoidCallback onToggleExpand,
    required String selectedTierKey,
    String? overrideAircraft,
    String? overrideCheckin,
    String? overrideCabin,
  }) {
    final fromCity = AirportCatalogService.instance.cityNameForCode(flight.fromCode);
    final toCity = AirportCatalogService.instance.cityNameForCode(flight.toCode);
    final dateStr = flight.departureDate.isNotEmpty
        ? _formatShortDate(flight.departureDate)
        : DateFormat('EEE, d MMM yy').format(
            isReturn ? (widget.returnDate ?? widget.deptDate) : widget.deptDate,
          );
    final stopLabel = flight.stops == 0
        ? 'Non-Stop'
        : '${flight.stops} ${flight.stops > 1 ? 'Stops' : 'Stop'}';
    final tierLabel = selectedTierKey == 'Classic'
        ? 'Classic'
        : (selectedTierKey == 'Flex' ? 'Flexi Plus' : flight.fareType.isNotEmpty ? flight.fareType : 'Retail');

    final specsAircraft = (overrideAircraft != null && overrideAircraft.isNotEmpty)
        ? overrideAircraft
        : (flight.aircraftType.isNotEmpty ? flight.aircraftType : 'Airbus A320');
    final specsCheckin = (overrideCheckin != null && overrideCheckin.isNotEmpty)
        ? overrideCheckin
        : flight.displayBaggage;
    final specsCabin = (overrideCabin != null && overrideCabin.isNotEmpty)
        ? overrideCabin
        : flight.cabinBaggage;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x0A00205A), blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$fromCity → $toCity',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(Icons.calendar_today_outlined,
                            size: 13, color: Color(0xFF94A3B8)),
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        if (flight.duration.isNotEmpty) ...[
                          const Text('•', style: TextStyle(color: Color(0xFFCBD5E1))),
                          Text(
                            'Duration ${flight.duration}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                        const Text('•', style: TextStyle(color: Color(0xFFCBD5E1))),
                        Text(
                          stopLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: flight.stops == 0
                                ? AppColors.success
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onToggleExpand,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Icon(
                    isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: () {
                  if (_tiersForSector(isReturn: isReturn).length > 1) {
                    _scrollToFareOptions();
                  } else {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => FlightFareRulesModal(flight: flight),
                    );
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.info, size: 15, color: Color(0xFF0284C7)),
                    SizedBox(width: 4),
                    Text(
                      'Fare Rules',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_offer, size: 12, color: Color(0xFF334155)),
                    const SizedBox(width: 4),
                    Text(
                      '$tierLabel Fare',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                  color: flight.isRefundable
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: flight.isRefundable
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFEA580C),
                    width: 1.3,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      flight.isRefundable ? Icons.replay : Icons.block,
                      size: 12,
                      color: flight.isRefundable
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFEA580C),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      flight.isRefundable ? 'Refundable' : 'Non-Refundable',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: flight.isRefundable
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFEA580C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isExpanded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEDF2F7)),
            const SizedBox(height: 14),
            if (flight.segments.isNotEmpty)
              _buildSegmentsView(
                flight: flight,
                isReturn: isReturn,
                defaultAircraft: specsAircraft,
                defaultCheckin: specsCheckin,
                defaultCabin: specsCabin,
              )
            else
              _buildSingleLegReviewBody(
                flight: flight,
                dateStr: dateStr,
                fromCity: fromCity,
                toCity: toCity,
                aircraft: specsAircraft,
                checkin: specsCheckin,
                cabin: specsCabin,
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.info, size: 14, color: Color(0xFF0284C7)),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Meal, Seat are chargeable.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _buildCancellationPolicyCard(flight),
          ],
        ],
      ),
    );
  }

  Widget _buildSingleLegReviewBody({
    required Flight flight,
    required String dateStr,
    required String fromCity,
    required String toCity,
    required String aircraft,
    required String checkin,
    required String cabin,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCarrierTitleRow(
          logoUrl: flight.airlineLogo,
          code: flight.airlineCode,
          name: flight.airlineName,
          flightNumber: flight.flightNumber,
        ),
        const SizedBox(height: 12),
        _buildSpecsGrid(
          aircraft: aircraft,
          travelClass: flight.cabinClass,
          checkin: checkin,
          cabin: cabin,
        ),
        const SizedBox(height: 14),
        _buildSegmentTimesGrid(
          depTime: flight.departureTime,
          arrTime: flight.arrivalTime,
          depDate: dateStr,
          arrDate: flight.arrivalDate.isNotEmpty
              ? _formatShortDate(flight.arrivalDate)
              : dateStr,
          fromCode: flight.fromCode,
          toCode: flight.toCode,
          fromCity: fromCity,
          toCity: toCity,
          duration: flight.duration,
          stops: flight.stops,
          via: flight.via,
        ),
      ],
    );
  }

  Widget _buildSegmentsView({
    required Flight flight,
    required bool isReturn,
    required String defaultAircraft,
    required String defaultCheckin,
    required String defaultCabin,
  }) {
    final segs = flight.segments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < segs.length; i++) ...[
          Builder(
            builder: (context) {
              final raw = segs[i];
              final seg = raw is Map
                  ? Map<String, dynamic>.from(raw)
                  : <String, dynamic>{};
              final sCode = (seg['AirlineCode'] ??
                      seg['airline_code'] ??
                      flight.airlineCode)
                  .toString();
              final sName = (seg['AirlineName'] ??
                      seg['airline_name'] ??
                      flight.airlineName)
                  .toString();
              final sFn = (seg['FlightNo'] ??
                      seg['flight_number'] ??
                      flight.flightNumber)
                  .toString();
              final sFrom =
                  (seg['From'] ?? seg['from_code'] ?? flight.fromCode).toString();
              final sTo =
                  (seg['To'] ?? seg['to_code'] ?? flight.toCode).toString();
              final sDepTime = (seg['DepTime'] ??
                      seg['departure_time'] ??
                      flight.departureTime)
                  .toString();
              final sArrTime = (seg['ArrTime'] ??
                      seg['arrival_time'] ??
                      flight.arrivalTime)
                  .toString();
              final sDepDateRaw =
                  (seg['DepDate'] ?? seg['departure_date'] ?? flight.departureDate)
                      .toString();
              final sArrDateRaw =
                  (seg['ArrDate'] ?? seg['arrival_date'] ?? flight.arrivalDate)
                      .toString();
              final sDur =
                  (seg['Duration'] ?? seg['duration'] ?? flight.duration).toString();
              final sAc =
                  (seg['Aircraft'] ?? seg['aircraft'] ?? defaultAircraft).toString();
              final sFromTerm =
                  (seg['FromTerminal'] ?? seg['from_terminal'] ?? '').toString();
              final sToTerm =
                  (seg['ToTerminal'] ?? seg['to_terminal'] ?? '').toString();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCarrierTitleRow(
                    logoUrl: flight.airlineLogo,
                    code: sCode,
                    name: sName,
                    flightNumber: sFn,
                  ),
                  const SizedBox(height: 10),
                  _buildSpecsGrid(
                    aircraft: sAc.isNotEmpty ? sAc : defaultAircraft,
                    travelClass: flight.cabinClass,
                    checkin: defaultCheckin,
                    cabin: defaultCabin,
                  ),
                  const SizedBox(height: 12),
                  _buildSegmentTimesGrid(
                    depTime: sDepTime,
                    arrTime: sArrTime,
                    depDate: _formatShortDate(sDepDateRaw),
                    arrDate: _formatShortDate(
                      sArrDateRaw.isNotEmpty ? sArrDateRaw : sDepDateRaw,
                    ),
                    fromCode: sFrom,
                    toCode: sTo,
                    fromCity:
                        AirportCatalogService.instance.cityNameForCode(sFrom),
                    toCity: AirportCatalogService.instance.cityNameForCode(sTo),
                    duration: sDur,
                    stops: 0,
                    via: '',
                    fromTerminal: sFromTerm,
                    toTerminal: sToTerm,
                  ),
                  if (i < segs.length - 1) ...[
                    const SizedBox(height: 12),
                    _buildLayoverBanner(
                      city: AirportCatalogService.instance.cityNameForCode(sTo),
                      code: sTo,
                      isReturn: isReturn,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildLayoverBanner({
    required String city,
    required String code,
    required bool isReturn,
  }) {
    final bg = isReturn ? const Color(0xFFECFDF5) : const Color(0xFFE0F2FE);
    final border = isReturn ? const Color(0xFFA7F3D0) : const Color(0xFF7DD3FC);
    final fg = isReturn ? const Color(0xFF065F46) : const Color(0xFF0369A1);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.connecting_airports, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Change of Plane in $city ($code)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarrierTitleRow({
    required String logoUrl,
    required String code,
    required String name,
    required String flightNumber,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFF0D3470),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: logoUrl.trim().isNotEmpty
              ? Image.network(
                  logoUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      code,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
              : const Icon(Icons.flight, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              text: name,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
              children: [
                const TextSpan(
                  text: '  |  ',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                TextSpan(
                  text: flightNumber,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpecsGrid({
    required String aircraft,
    required String travelClass,
    required String checkin,
    required String cabin,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _specCell('Aircraft', aircraft)),
              const SizedBox(width: 12),
              Expanded(child: _specCell('Travel Class', travelClass)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _specCell('Check-In Baggage', checkin)),
              const SizedBox(width: 12),
              Expanded(child: _specCell('Cabin Baggage', cabin)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _specCell(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentTimesGrid({
    required String depTime,
    required String arrTime,
    required String depDate,
    required String arrDate,
    required String fromCode,
    required String toCode,
    required String fromCity,
    required String toCity,
    required String duration,
    required int stops,
    required String via,
    String fromTerminal = '',
    String toTerminal = '',
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                depTime,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (depDate.isNotEmpty)
                Text(
                  depDate,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              const SizedBox(height: 3),
              Text(
                '$fromCity [$fromCode]',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0D3470),
                ),
              ),
              if (fromTerminal.isNotEmpty)
                Text(
                  fromTerminal,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              children: [
                Text(
                  duration,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: const [
                    Expanded(child: Divider(color: Color(0xFF94A3B8))),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.flight_takeoff,
                          size: 14, color: Color(0xFF0284C7)),
                    ),
                    Expanded(child: Divider(color: Color(0xFF94A3B8))),
                  ],
                ),
                if (stops > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    via.isNotEmpty ? '$stops Stop ($via)' : '$stops Stop',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                arrTime,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (arrDate.isNotEmpty)
                Text(
                  arrDate,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              const SizedBox(height: 3),
              Text(
                '$toCity [$toCode]',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0D3470),
                ),
              ),
              if (toTerminal.isNotEmpty)
                Text(
                  toTerminal,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCancellationPolicyCard(Flight flight) {
    final rows = (_revalidation?.cancellationPolicy.isNotEmpty ?? false)
        ? _revalidation!.cancellationPolicy
        : [
            FarePolicyRow(
              timeframe: '0 HRS - 24 HRS',
              cancellationFee:
                  flight.isRefundable ? '₹ 3,500 per pax' : 'Non-Refundable',
              dateChangeFee: '₹ 3,000 + Diff',
            ),
            FarePolicyRow(
              timeframe: '24+ HRS Before',
              cancellationFee:
                  flight.isRefundable ? '₹ 2,500 per pax' : 'Non-Refundable',
              dateChangeFee: '₹ 2,500 + Diff',
            ),
          ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFEDF2F7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: const [
                    Icon(Icons.description_outlined,
                        size: 14, color: Color(0xFF2563EB)),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Cancellation & Date Change Policy (Per Pax)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D3470),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: flight.isRefundable
                      ? const Color(0xFFF0FDF4)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: flight.isRefundable
                        ? const Color(0xFFBBF7D0)
                        : const Color(0xFFFED7AA),
                  ),
                ),
                child: Text(
                  flight.isRefundable ? 'Refundable' : 'Non-Refundable',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: flight.isRefundable
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFC2410C),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  color: const Color(0xFFF1F5F9),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: const [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Timeframe',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Cancellation',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Date Change',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                ...rows.map(
                  (r) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            r.timeframe,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            r.cancellationFee,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            r.dateChangeFee,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF2563EB),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreFareOptionsSection(bool isRoundTrip) {
    final isReturnTab = isRoundTrip && _activeFareSector == 1;
    final tiers = _tiersForSector(isReturn: isReturnTab);
    final selectedKey =
        isReturnTab ? _selectedReturnTierKey : _selectedOnwardTierKey;
    final startingPrice = tiers.isNotEmpty ? tiers.first.pricePerPax : 5000.0;

    return Container(
      key: _fareOptionsKey,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'More Fare Options for Additional Benefits',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _fareSectorTab(
                from: widget.flight.fromCode,
                to: widget.flight.toCode,
                stops: widget.flight.stops,
                selected: !isReturnTab,
                onTap: () => setState(() => _activeFareSector = 0),
              ),
              if (isRoundTrip)
                _fareSectorTab(
                  from: widget.returnFlight!.fromCode,
                  to: widget.returnFlight!.toCode,
                  stops: widget.returnFlight!.stops,
                  selected: isReturnTab,
                  onTap: () => setState(() => _activeFareSector = 1),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${widget.cabinClass} Starting at ${_currency.format(startingPrice.round())}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
              Text(
                tiers.length <= 1
                    ? '✓ Standard Retail fare available'
                    : '${tiers.length} Fare Families available',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tiers.length <= 1
                      ? const Color(0xFF0284C7)
                      : const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: tiers.map((tier) {
                final isSelected = tier.key == selectedKey;
                return Container(
                  width: 245,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF0284C7)
                          : AppColors.border,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tier.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (tier.badge.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                tier.badge,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_currency.format(tier.pricePerPax.round())} per person',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Divider(height: 18, color: Color(0xFFF1F5F9)),
                      _tierFeature('Baggage',
                          'Checked: ${tier.checkedBaggage} • Cabin: ${tier.cabinBaggage}'),
                      const SizedBox(height: 8),
                      _tierFeature('Flexibility',
                          '${tier.cancellationText} • ${tier.changeText}'),
                      const SizedBox(height: 8),
                      _tierFeature(
                          'Seat & meal', '${tier.seatText} • ${tier.mealText}'),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isSelected
                                ? const Color(0xFF0284C7)
                                : Colors.white,
                            foregroundColor: isSelected
                                ? Colors.white
                                : const Color(0xFF0F172A),
                            side: isSelected
                                ? null
                                : const BorderSide(color: Color(0xFFCBD5E1)),
                            elevation: 0,
                          ),
                          onPressed: () {
                            setState(() {
                              if (isReturnTab) {
                                _selectedReturnTierKey = tier.key;
                                _returnTierDelta = tier.deltaPerPax * _totalPax;
                              } else {
                                _selectedOnwardTierKey = tier.key;
                                _onwardTierDelta = tier.deltaPerPax * _totalPax;
                              }
                            });
                          },
                          child: Text(
                            isSelected ? 'Selected' : 'Select',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fareSectorTab({
    required String from,
    required String to,
    required int stops,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF0F9FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF0284C7) : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$from → $to',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected
                    ? const Color(0xFF0369A1)
                    : const Color(0xFF334155),
              ),
            ),
            Text(
              stops > 0 ? '$stops stop' : 'Non Stop',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tierFeature(String heading, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0369A1),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          body,
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF475569),
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildSafetyFlexibilitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Maximize Your Travel Safety & Flexibility',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Secure your booking with cancellation safety, date change freedom, and baggage support.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _safetyRadioCard(
            keyVal: 'zero_cancellation',
            title: 'Select for Zero Cancellation',
            subtitle:
                'No questions asked on cancellation. Full refund up to 24 hours before departure!',
            price: 2365.0 * _totalPax,
          ),
          const SizedBox(height: 10),
          _safetyRadioCard(
            keyVal: 'refundable',
            title: 'Make your booking refundable',
            subtitle:
                'Upgrade to refundable. Get up to 100% refund if plans change (Illness, Medical, Emergency).',
            price: 1467.0 * _totalPax,
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => setState(() => _travelInsurance = !_travelInsurance),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _travelInsurance ? const Color(0xFFF8FAFC) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _travelInsurance
                      ? const Color(0xFF2563EB)
                      : AppColors.border,
                  width: 1.4,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _travelInsurance,
                      activeColor: const Color(0xFF2563EB),
                      onChanged: (v) =>
                          setState(() => _travelInsurance = v ?? false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Travel Insurance',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Trip Delays • Trip Cancellation • Lost Baggage\nOnly for Indian Citizen below the age of 70 years',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _travelInsurance ? 'Remove' : '+ Add',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currency.format((199 * _totalPax).round()),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _safetyRadioCard({
    required String keyVal,
    required String title,
    required String subtitle,
    required double price,
  }) {
    final active = _safetyOption == keyVal;
    return InkWell(
      onTap: () => setState(() => _safetyOption = active ? null : keyVal),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? const Color(0xFF16A34A) : AppColors.border,
            width: 1.4,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              active ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: active ? const Color(0xFFDC2626) : AppColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (active)
                  const Text(
                    'Remove',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                Text(
                  _currency.format(price.round()),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTravellerDetailsHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Traveller Details',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 10),
        if (_isInternationalRoute) ...[
          _noticeBox(
            bg: const Color(0xFFE0F2FE),
            border: const Color(0xFFBAE6FD),
            fg: const Color(0xFF0369A1),
            text:
                "Please make sure that the name entered is exactly as per traveller's passport & Your passport should be valid for 6 months from the date of travel.",
          ),
          const SizedBox(height: 8),
          _noticeBox(
            bg: const Color(0xFFFEF3C7),
            border: const Color(0xFFFDE68A),
            fg: const Color(0xFF92400E),
            bold: true,
            text:
                'If the first name is not available, enter your last name in both the first name and last name fields.',
          ),
          const SizedBox(height: 8),
          _noticeBox(
            bg: const Color(0xFFFEF3C7),
            border: const Color(0xFFFDE68A),
            fg: const Color(0xFF92400E),
            bold: true,
            text:
                'If the Last name is not available, enter your first name in both the first name and last name fields.',
          ),
        ] else
          _noticeBox(
            bg: const Color(0xFFE0F2FE),
            border: const Color(0xFFBAE6FD),
            fg: const Color(0xFF0369A1),
            text:
                'Please make sure that the name entered matches your Govt. ID (Aadhaar / Voter ID / Passport) for airport security check-in.',
          ),
      ],
    );
  }

  Widget _noticeBox({
    required Color bg,
    required Color border,
    required Color fg,
    required String text,
    bool bold = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info, size: 15, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: fg,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassengerCard(int idx) {
    final p = _passengers[idx];
    final isExpanded = _expandedPaxIndices.contains(idx);
    final showFf = _expandedFfIndices.contains(idx);
    final titles = p.type == 'Adult'
        ? const ['Mr', 'Ms', 'Mrs']
        : const ['Master', 'Miss'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedPaxIndices.remove(idx);
                } else {
                  _expandedPaxIndices.add(idx);
                }
              });
            },
            child: Container(
              color: const Color(0xFFF1F5F9),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${p.type} ${idx + 1}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFF0284C7)),
                    ),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 16,
                      color: const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: titles.contains(p.title) ? p.title : titles.first,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: titles
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() {
                        p.title = v;
                        p.gender =
                            (v == 'Mr' || v == 'Master') ? 'Male' : 'Female';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _firstNameCtrls[idx],
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'First Name / Given Name *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _lastNameCtrls[idx],
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Last Name / Surname *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _dobCtrls[idx],
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'D.O.B',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime(1995, 1, 1),
                        firstDate: DateTime(1925),
                        lastDate: widget.deptDate,
                      );
                      if (picked != null) {
                        _dobCtrls[idx].text =
                            DateFormat('yyyy-MM-dd').format(picked);
                      }
                    },
                  ),
                  if (_isInternationalRoute) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Passport Details',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: p.nationality,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Nationality',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        'Indian',
                        'Emirati',
                        'Saudi',
                        'Qatari',
                        'Omani',
                        'Kuwaiti',
                        'Bahraini',
                        'American',
                        'British',
                      ]
                          .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => p.nationality = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _passportNoCtrls[idx],
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Passport No.',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _passportExpCtrls[idx],
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Passport Expiry',
                        hintText: 'YYYY-MM-DD',
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onTap: () async {
                        final minExp = widget.deptDate.add(const Duration(days: 180));
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: minExp.add(const Duration(days: 365)),
                          firstDate: minExp,
                          lastDate: DateTime(2045),
                        );
                        if (picked != null) {
                          _passportExpCtrls[idx].text =
                              DateFormat('yyyy-MM-dd').format(picked);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: p.issuingCountry,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Issuing Country',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        'India',
                        'United Arab Emirates',
                        'Saudi Arabia',
                        'Qatar',
                        'Oman',
                        'Kuwait',
                        'Bahrain',
                        'United States',
                        'United Kingdom',
                      ]
                          .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => p.issuingCountry = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (showFf) {
                          _expandedFfIndices.remove(idx);
                        } else {
                          _expandedFfIndices.add(idx);
                        }
                      });
                    },
                    child: Text(
                      showFf
                          ? '- Add Frequent flyer number'
                          : '+ Add Frequent flyer number',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                  if (showFf) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _ffNumberCtrls[idx],
                      decoration: const InputDecoration(
                        labelText: 'Frequent Flyer Number (Optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContactInformationCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Contact Information',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                color: const Color(0xFFF1F5F9),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF0F172A),
                      ),
                      child: const Icon(Icons.email,
                          color: Colors.white, size: 12),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Your ticket and flights information will be sent here..',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 108,
                          child: DropdownButtonFormField<String>(
                            initialValue: _dialCode,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              '+91',
                              '+971',
                              '+966',
                              '+974',
                              '+968',
                              '+965',
                              '+973',
                              '+65',
                              '+1',
                              '+44',
                            ]
                                .map((c) =>
                                    DropdownMenuItem(value: c, child: Text(c)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _dialCode = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Mobile Number *',
                              hintText: '81234 56789',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v == null || v.trim().length < 7)
                                ? 'Valid mobile required'
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address *',
                        hintText: 'you@example.com',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? 'Valid email required' : null,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () =>
                                setState(() => _includeGst = !_includeGst),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: Checkbox(
                                    value: _includeGst,
                                    activeColor: const Color(0xFF0284C7),
                                    onChanged: (v) =>
                                        setState(() => _includeGst = v ?? false),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Use GSTIN for this booking (Optional)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_includeGst) ...[
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _gstNumberCtrl,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'GSTIN Number',
                                hintText: '27AAAAA0000A1Z5',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _gstCompanyCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Registered Company Name',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_isInternationalRoute && widget.returnFlight != null) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () =>
                            setState(() => _ackReturnTicket = !_ackReturnTicket),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Checkbox(
                                value: _ackReturnTicket,
                                activeColor: const Color(0xFF0D3470),
                                onChanged: (v) =>
                                    setState(() => _ackReturnTicket = v ?? false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'I acknowledge that a return ticket is mandatory for Visit / Tourism Visa.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFareDetailsCard() {
    final currentBase = _baseFlightFare + _tierDeltaTotal;
    final perPaxBase = (currentBase / _totalPax).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Fare Details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_totalPax Traveller${_totalPax > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0284C7),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _expandableFareRow(
            label: 'Base Fare',
            amount: currentBase,
            expanded: _expandBaseFare,
            onTap: () => setState(() => _expandBaseFare = !_expandBaseFare),
            subrows: [
              if (widget.adults > 0)
                ('Adult (${widget.adults} X ₹ ${_numFmt.format(perPaxBase)})',
                    (perPaxBase * widget.adults).toDouble()),
              if (widget.children > 0)
                ('Child (${widget.children} X ₹ ${_numFmt.format(perPaxBase)})',
                    (perPaxBase * widget.children).toDouble()),
              if (widget.infants > 0)
                ('Infant (${widget.infants})', (perPaxBase * widget.infants).toDouble()),
            ],
          ),
          const SizedBox(height: 10),
          _expandableFareRow(
            label: 'Tax & Charges',
            amount: _taxesFare,
            expanded: _expandTaxes,
            onTap: () => setState(() => _expandTaxes = !_expandTaxes),
            subrows: [
              ('Airline Fuel & Airport Taxes', _taxesFare),
            ],
          ),
          if (_insuranceAmount > 0) ...[
            const SizedBox(height: 10),
            _expandableFareRow(
              label: 'Insurance',
              amount: _insuranceAmount,
              expanded: _expandInsurance,
              onTap: () => setState(() => _expandInsurance = !_expandInsurance),
              subrows: [
                ('BasePremium', 169.0 * _totalPax),
                ('SGST', 15.0 * _totalPax),
                ('CGST', 15.0 * _totalPax),
              ],
            ),
          ],
          if (_safetyAmount > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _safetyOption == 'zero_cancellation'
                      ? 'Zero Cancellation'
                      : 'Refundable Upgrade',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  _currency.format(_safetyAmount.round()),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ],
          if (_appliedPromoDiscount > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '% Promo Discount Applied',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF16A34A),
                  ),
                ),
                Text(
                  '- ${_currency.format(_appliedPromoDiscount.round())}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Total Amount:',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _currency.format(_grandTotal.round()),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _expandableFareRow({
    required String label,
    required double amount,
    required bool expanded,
    required VoidCallback onTap,
    required List<(String, double)> subrows,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF0284C7), width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      expanded ? '-' : '+',
                      style: const TextStyle(
                        color: Color(0xFF0284C7),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Text(
                _currency.format(amount.round()),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
        if (expanded)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
              border: const Border(
                left: BorderSide(color: Color(0xFFCBD5E1), width: 2),
              ),
            ),
            child: Column(
              children: subrows
                  .map(
                    (sr) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              sr.$1,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                          Text(
                            _currency.format(sr.$2.round()),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildPromoCodeCard() {
    final savedDisplay = _appliedPromoDiscount > 0
        ? _appliedPromoDiscount
        : _displayCosmeticDiscount;

    final allOffers = [
      ..._promoOffers,
      _PromoOffer(
        code: 'ATFLY',
        discount: 0,
        badgeText: 'Save ${_numFmt.format(_displayCosmeticDiscount.round())}',
        description:
            'Default Instant Web Discount. Instant Flat Off ₹ ${_numFmt.format(_displayCosmeticDiscount.round())}',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF86EFAC),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Text(
              'Promo Code',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF065F46),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFBBF7D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedPromoCode,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF166534),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF86EFAC)),
                            ),
                            child: const Text(
                              'APPLIED',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF16A34A),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Your Promocode has been applied you've saved ${_currency.format(savedDisplay.round())}",
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF15803D),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoInputCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'Enter Promo Code',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D3470),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                      onPressed: _applyCustomPromo,
                      child: const Text('Apply'),
                    ),
                  ],
                ),
                if (_promoFeedback != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _promoFeedback!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _promoError
                          ? AppColors.error
                          : const Color(0xFF16A34A),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Choose from the offers below',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 8),
                ...allOffers.map((offer) {
                  final active = _selectedPromoCode == offer.code;
                  return InkWell(
                    onTap: () => _selectPromo(offer.code, offer.discount),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFF0FDF4) : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active
                              ? const Color(0xFF22C55E)
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            active
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 18,
                            color: active
                                ? const Color(0xFF16A34A)
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      offer.code,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        offer.badgeText,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF16A34A),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  offer.description,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBadgesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(Icons.verified_user, size: 16, color: Color(0xFF2563EB)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '100% Safe & Instant Booking',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: const [
              Icon(Icons.mark_email_read, size: 16, color: Color(0xFF16A34A)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Instant E-Ticket Sent to Email',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStickyContinueBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Color(0x20000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'TOTAL AMOUNT',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _currency.format(_grandTotal.round()),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D3470),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                onPressed: _onProceedToAddons,
                icon: const Flexible(
                  child: Text(
                    'Continue to Add-ons',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
                label: const Icon(Icons.arrow_forward, size: 15),
              ),
            ),
        ],
      ),
    );
  }

  String _formatShortDate(String iso) {
    final parsed = DateTime.tryParse(iso.trim());
    if (parsed == null) return iso;
    return DateFormat('EEE, d MMM yy').format(parsed);
  }
}
