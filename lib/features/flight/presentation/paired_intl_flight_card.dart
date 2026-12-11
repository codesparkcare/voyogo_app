import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/flight.dart';
import '../models/paired_itinerary.dart';

class PairedIntlFlightCard extends StatefulWidget {
  final PairedItinerary card;
  final int index;
  final DateTime deptDate;
  final DateTime returnDate;
  final String cabinClass;
  final NumberFormat currency;
  final void Function(Flight onward, Flight ret, ValidPairMeta pairMeta) onBook;
  final void Function(Flight flight)? onShowFareRules;

  const PairedIntlFlightCard({
    super.key,
    required this.card,
    required this.index,
    required this.deptDate,
    required this.returnDate,
    required this.cabinClass,
    required this.currency,
    required this.onBook,
    this.onShowFareRules,
  });

  @override
  State<PairedIntlFlightCard> createState() => _PairedIntlFlightCardState();
}

class _PairedIntlFlightCardState extends State<PairedIntlFlightCard> {
  late String _selectedOnwardKey;
  late String _selectedReturnKey;
  bool _showMoreOnward = false;
  bool _showMoreReturn = false;
  bool _showDetails = false;

  @override
  void initState() {
    super.initState();
    _selectedOnwardKey = widget.card.onwardOptions.first.optKey;
    _selectedReturnKey = widget.card.returnOptions.first.optKey;
  }

  @override
  void didUpdateWidget(covariant PairedIntlFlightCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.cardId != widget.card.cardId) {
      _selectedOnwardKey = widget.card.onwardOptions.first.optKey;
      _selectedReturnKey = widget.card.returnOptions.first.optKey;
      _showMoreOnward = false;
      _showMoreReturn = false;
      _showDetails = false;
    }
  }

  void _selectLeg({required bool isOnward, required String optKey}) {
    setState(() {
      if (isOnward) {
        _selectedOnwardKey = optKey;
        if (!widget.card.validPairs.containsKey('$optKey||$_selectedReturnKey')) {
          for (final k in widget.card.validPairs.keys) {
            if (k.startsWith('$optKey||')) {
              _selectedReturnKey = k.split('||').last;
              break;
            }
          }
        }
      } else {
        _selectedReturnKey = optKey;
        if (!widget.card.validPairs.containsKey('$_selectedOnwardKey||$optKey')) {
          for (final k in widget.card.validPairs.keys) {
            if (k.endsWith('||$optKey')) {
              _selectedOnwardKey = k.split('||').first;
              break;
            }
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final activeO = card.onwardOptions.firstWhere(
      (o) => o.optKey == _selectedOnwardKey,
      orElse: () => card.onwardOptions.first,
    );
    final activeR = card.returnOptions.firstWhere(
      (r) => r.optKey == _selectedReturnKey,
      orElse: () => card.returnOptions.first,
    );
    final pairMeta = card.resolvePair(activeO.optKey, activeR.optKey);

    final isBestValue = widget.index == 0;
    final isRs = card.searchFareType == 'RS';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBestValue || isRs)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isBestValue ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7),
                borderRadius: const BorderRadius.only(bottomRight: Radius.circular(10)),
              ),
              child: Text(
                isBestValue ? 'BEST VALUE' : 'Return Special Fare',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: isBestValue ? const Color(0xFFB45309) : const Color(0xFF15803D),
                  letterSpacing: isBestValue ? 0.4 : 0.1,
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Carriers Header Row: Airline 1 <-> Airline 2
                Row(
                  children: [
                    Expanded(
                      child: _carrierChip(
                        logoUrl: card.airlineLogo,
                        code: card.airlineCode,
                        name: card.airlineName,
                        flightNumber: activeO.flightNumber,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.swap_horiz, size: 16, color: Color(0xFF94A3B8)),
                    ),
                    Expanded(
                      child: _carrierChip(
                        logoUrl: card.returnAirlineLogo,
                        code: card.returnAirlineCode,
                        name: card.returnAirlineName,
                        flightNumber: activeR.flightNumber,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Price + Non-Refundable + Book Now Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.currency.format(pairMeta.pairGross.round()),
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            card.isRefundable ? 'R • Refundable' : 'NR • Non-Refundable',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: card.isRefundable
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFFEA580C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      onPressed: () {
                        final onwardFlight = activeO.toFlight(
                          allocatedPrice: pairMeta.allocOnwardGross > 0
                              ? pairMeta.allocOnwardGross
                              : pairMeta.pairGross / 2,
                          netPrice: pairMeta.spOnwardAmount,
                          isRefundable: card.isRefundable,
                          cabinClass: widget.cabinClass,
                          fareType: card.searchFareType,
                          overrideIndex: pairMeta.onwardIndex,
                          overrideTui: pairMeta.tui,
                        );
                        final returnFlight = activeR.toFlight(
                          allocatedPrice: pairMeta.allocReturnGross > 0
                              ? pairMeta.allocReturnGross
                              : pairMeta.pairGross / 2,
                          netPrice: pairMeta.spReturnAmount,
                          isRefundable: card.isRefundable,
                          cabinClass: widget.cabinClass,
                          fareType: card.searchFareType,
                          overrideIndex: pairMeta.returnIndex,
                          overrideTui: pairMeta.returnTui,
                        );
                        widget.onBook(onwardFlight, returnFlight, pairMeta);
                      },
                      child: const Text(
                        'Book Now',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Departure Leg Panel
                _buildLegSection(
                  isOnward: true,
                  headerIcon: Icons.flight_takeoff,
                  headerColor: const Color(0xFF0D3470),
                  label: 'Departure • ${DateFormat('EEE, d MMM').format(widget.deptDate)}',
                  route: '${activeO.fromCode} → ${activeO.toCode}',
                  options: card.onwardOptions,
                  selectedKey: activeO.optKey,
                  showMore: _showMoreOnward,
                  onToggleMore: () => setState(() => _showMoreOnward = !_showMoreOnward),
                  onSelect: (key) => _selectLeg(isOnward: true, optKey: key),
                ),

                const SizedBox(height: 10),

                // Return Leg Panel
                _buildLegSection(
                  isOnward: false,
                  headerIcon: Icons.flight_land,
                  headerColor: const Color(0xFF0284C7),
                  label: 'Return • ${DateFormat('EEE, d MMM').format(widget.returnDate)}',
                  route: '${activeR.fromCode} → ${activeR.toCode}',
                  options: card.returnOptions,
                  selectedKey: activeR.optKey,
                  showMore: _showMoreReturn,
                  onToggleMore: () => setState(() => _showMoreReturn = !_showMoreReturn),
                  onSelect: (key) => _selectLeg(isOnward: false, optKey: key),
                ),

                const SizedBox(height: 10),

                // Notice + Details Link
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(Icons.info, size: 15, color: Color(0xFF0284C7)),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        card.defaultNotice,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF475569),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () => setState(() => _showDetails = !_showDetails),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      _showDetails ? '- Details' : '+ Details',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ),

                if (_showDetails) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Outbound: ${activeO.flightNumber} | Check-in: ${activeO.displayBaggage} | Cabin: 7 Kg',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Return: ${activeR.flightNumber} | Check-in: ${activeR.displayBaggage} | Cabin: 7 Kg',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600),
                        ),
                        if (widget.onShowFareRules != null) ...[
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              widget.onShowFareRules!(
                                activeO.toFlight(
                                  allocatedPrice: pairMeta.pairGross,
                                  netPrice: pairMeta.pairNet,
                                  isRefundable: card.isRefundable,
                                  cabinClass: widget.cabinClass,
                                  fareType: card.searchFareType,
                                ),
                              );
                            },
                            child: const Text(
                              'View Full Fare & Cancellation Rules →',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ],
                      ],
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

  Widget _carrierChip({
    required String logoUrl,
    required String code,
    required String name,
    required String flightNumber,
  }) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: logoUrl.isNotEmpty
              ? Image.network(
                  logoUrl,
                  width: 28,
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => _airlineBadgeFallback(code),
                )
              : _airlineBadgeFallback(code),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              Text(
                flightNumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _airlineBadgeFallback(String code) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFF0D3470),
        borderRadius: BorderRadius.circular(6),
      ),
      alignment: Alignment.center,
      child: Text(
        code,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildLegSection({
    required bool isOnward,
    required IconData headerIcon,
    required Color headerColor,
    required String label,
    required String route,
    required List<PairedLegOption> options,
    required String selectedKey,
    required bool showMore,
    required VoidCallback onToggleMore,
    required ValueChanged<String> onSelect,
  }) {
    final visibleCount = showMore || options.length <= 2 ? options.length : 2;
    final visible = options.take(visibleCount).toList();
    final extraCount = options.length - 2;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFD),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              borderRadius: BorderRadius.vertical(top: Radius.circular(9)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(headerIcon, size: 13, color: headerColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  route,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D3470),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                ...visible.map((opt) {
                  final isSel = opt.optKey == selectedKey;
                  final stopLabel = opt.stops == 0
                      ? 'Non Stop'
                      : '${opt.stops} Stop${opt.via.isNotEmpty ? ', Via ${opt.via}' : ''}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      onTap: () => onSelect(opt.optKey),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFFF0F7FF) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSel ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                            width: isSel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Radio Circle
                            Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSel ? const Color(0xFFDC2626) : const Color(0xFF94A3B8),
                                  width: 1.8,
                                ),
                              ),
                              child: isSel
                                  ? Center(
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFFDC2626),
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            // Departure time & flight
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    opt.departureTime,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    '${opt.fromCode} • ${opt.flightNumber}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            // Duration & stops
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  Text(
                                    opt.duration,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF475569),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    stopLabel,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: opt.stops == 0
                                          ? const Color(0xFF16A34A)
                                          : const Color(0xFFD97706),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Arrival time & code
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    opt.arrivalTime,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    '${opt.toCode}${opt.isNextDay ? ' (+1d)' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (extraCount > 0)
                  InkWell(
                    onTap: onToggleMore,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        showMore ? 'Show Less -' : '$extraCount More Flights +',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0284C7),
                        ),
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
}
