import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../models/airport.dart';
import '../providers/flight_provider.dart';
import '../services/airport_catalog_service.dart';

class AirportPickerSheet extends ConsumerStatefulWidget {
  final String title;
  final Function(Airport) onSelected;

  const AirportPickerSheet({
    super.key,
    required this.title,
    required this.onSelected,
  });

  @override
  ConsumerState<AirportPickerSheet> createState() => _AirportPickerSheetState();
}

class _AirportPickerSheetState extends ConsumerState<AirportPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  AirportScope _scope = AirportScope.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectAirport(Airport airport) {
    widget.onSelected(airport);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final airportsAsync = ref.watch(
      scopedAirportSearchProvider(AirportQuery(_query, _scope)),
    );
    final popularAsync = ref.watch(popularAirportsProvider(_scope));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: EdgeInsets.only(top: 12, bottom: bottomInset > 0 ? 0 : 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  onChanged: (val) => setState(() => _query = val.trim()),
                  decoration: InputDecoration(
                    hintText: 'Type city, airport or code (e.g. DEL, DMM, DXB)',
                    prefixIcon: const Icon(Icons.search, color: AppColors.headerNavy),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.headerNavy, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.8),
                    ),
                  ),
                ),
              ),
              // Scope filter pills: All / Domestic / International
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _scopeChip('All Terminals', AirportScope.all),
                      const SizedBox(width: 8),
                      _scopeChip('Domestic (India)', AirportScope.domestic),
                      const SizedBox(width: 8),
                      _scopeChip('International', AirportScope.international),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: airportsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error loading airports: $e')),
                  data: (airports) {
                    if (airports.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No airports or terminals found. Try typing city name, airport name, country, or 3-letter IATA code.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }

                    final popularList = _query.isEmpty
                        ? (popularAsync.valueOrNull ?? const <Airport>[])
                        : const <Airport>[];

                    return CustomScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        if (popularList.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'POPULAR DESTINATIONS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textSecondary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: popularList.map((a) {
                                      return InkWell(
                                        onTap: () => _selectAirport(a),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(color: const Color(0xFFCBD5E1)),
                                          ),
                                          child: Text.rich(
                                            TextSpan(
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.headerNavyLight,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              children: [
                                                TextSpan(text: '${a.city} '),
                                                TextSpan(
                                                  text: '(${a.code})',
                                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(height: 1, color: AppColors.divider),
                                ],
                              ),
                            ),
                          ),
                        SliverList.separated(
                          itemCount: airports.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.divider),
                          itemBuilder: (context, index) {
                            final a = airports[index];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  a.isDomestic ? Icons.flight_takeoff : Icons.public,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text.rich(
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: a.city,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.5,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (a.country.isNotEmpty)
                                      TextSpan(
                                        text: ', ${a.country}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              subtitle: Text(
                                a.alias.isNotEmpty
                                    ? '${a.airport} (${a.alias})'
                                    : a.airport,
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  a.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              onTap: () => _selectAirport(a),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scopeChip(String label, AirportScope scope) {
    final selected = _scope == scope;
    return InkWell(
      onTap: () => setState(() => _scope = scope),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.headerNavy : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.headerNavy : AppColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
