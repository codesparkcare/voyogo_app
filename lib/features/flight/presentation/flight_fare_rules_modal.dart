import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/flight.dart';

class FlightFareRulesModal extends StatelessWidget {
  final Flight flight;

  const FlightFareRulesModal({super.key, required this.flight});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${flight.airlineName} (${flight.flightNumber}) Fare Rules',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textPrimary),
              ),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                _buildSectionHeader('Baggage Policy'),
                _buildRuleItem(Icons.luggage, 'Check-in Baggage', '${flight.displayBaggage} included per passenger'),
                _buildRuleItem(Icons.backpack, 'Cabin Baggage', '${flight.cabinBaggage} included per passenger'),
                const SizedBox(height: 16),
                _buildSectionHeader('Cancellation Policy'),
                _buildRuleItem(
                  Icons.cancel,
                  flight.isRefundable ? 'Refundable Fare' : 'Non-Refundable Fare',
                  flight.isRefundable
                      ? 'Airline cancellation penalty ₹3,500 applies per passenger. Request must be made 2+ hours before departure.'
                      : 'Only government statutory taxes are refundable upon cancellation.',
                ),
                const SizedBox(height: 16),
                _buildSectionHeader('Rescheduling & Date Change'),
                _buildRuleItem(
                  Icons.event_repeat,
                  'Date Change Fee',
                  'Airline fee ₹3,000 + fare difference per passenger. Changes allowed up to 2 hours before scheduled departure.',
                ),
                const SizedBox(height: 16),
                _buildSectionHeader('Flight Sector Details'),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(flight.departureTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(flight.fromCode, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                      Column(
                        children: [
                          Text(flight.duration, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          const SizedBox(width: 80, child: Divider(color: AppColors.border, thickness: 1.5)),
                          Text(flight.stops == 0 ? 'Non-Stop' : '${flight.stops} Stop', style: const TextStyle(fontSize: 12, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(flight.arrivalTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(flight.toCode, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary)),
    );
  }

  Widget _buildRuleItem(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
          )
        ],
      ),
    );
  }
}
