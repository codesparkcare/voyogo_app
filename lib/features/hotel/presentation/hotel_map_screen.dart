import 'dart:convert';
import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/hotel.dart';
import 'hotel_detail_screen.dart';

class HotelMapScreen extends StatefulWidget {
  final List<Hotel> hotels;
  final String city;
  final DateTime checkin;
  final DateTime checkout;
  final int rooms;
  final int adults;
  final int children;
  final bool inlineMode;
  final int selectedIndex;
  final ValueChanged<int>? onHotelSelected;
  final VoidCallback? onCloseInline;

  const HotelMapScreen({
    super.key,
    required this.hotels,
    required this.city,
    required this.checkin,
    required this.checkout,
    required this.rooms,
    required this.adults,
    required this.children,
    this.inlineMode = false,
    this.selectedIndex = 0,
    this.onHotelSelected,
    this.onCloseInline,
  });

  @override
  State<HotelMapScreen> createState() => _HotelMapScreenState();
}

class _HotelMapScreenState extends State<HotelMapScreen> {
  late final WebViewController _controller;
  int _selectedIndex = 0;
  bool _isLoading = true;
  final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'HotelSelected',
        onMessageReceived: (JavaScriptMessage message) {
          final idx = int.tryParse(message.message);
          if (idx != null && idx >= 0 && idx < widget.hotels.length) {
            setState(() => _selectedIndex = idx);
            widget.onHotelSelected?.call(idx);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
        ),
      )
      ..loadHtmlString(_buildMapHtml(), baseUrl: 'https://voyogos.com');
  }

  @override
  void didUpdateWidget(covariant HotelMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      setState(() => _selectedIndex = widget.selectedIndex);
      _controller.runJavaScript('if (typeof window.selectMarkerByIndex === "function") { window.selectMarkerByIndex(${widget.selectedIndex}); }');
    }
  }

  (double, double) _getCityCenter() {
    final c = widget.city.toLowerCase();
    if (c.contains('goa')) return (15.2993, 74.1240);
    if (c.contains('mumbai')) return (19.0760, 72.8777);
    if (c.contains('delhi')) return (28.6139, 77.2090);
    if (c.contains('bangalore') || c.contains('bengaluru')) return (12.9716, 77.5946);
    if (c.contains('chennai')) return (13.0827, 80.2707);
    if (c.contains('tirunelveli')) return (8.7139, 77.7567);
    if (c.contains('madurai')) return (9.9252, 78.1198);
    if (c.contains('jaipur')) return (26.9124, 75.7873);
    if (c.contains('dubai')) return (25.2048, 55.2708);
    return (19.0760, 72.8777);
  }

  String _buildMapHtml() {
    final (centerLat, centerLng) = _getCityCenter();
    final markers = <Map<String, dynamic>>[];

    for (var i = 0; i < widget.hotels.length; i++) {
      final h = widget.hotels[i];
      double lat = h.latitude ?? 0;
      double lng = h.longitude ?? 0;
      if (lat == 0 || lng == 0) {
        final seed = h.hotelId.hashCode ^ i;
        final rng = Random(seed);
        lat = centerLat + (rng.nextDouble() - 0.5) * 0.08;
        lng = centerLng + (rng.nextDouble() - 0.5) * 0.08;
      }
      markers.add({
        'index': i,
        'lat': lat,
        'lng': lng,
        'price': _currency.format(h.pricePerNight.round()),
        'name': h.name,
        'stars': h.starRating.round(),
        'image': h.thumbnailImage,
      });
    }

    final markersJson = jsonEncode(markers);

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    html, body, #map { margin: 0; padding: 0; width: 100%; height: 100%; background: #f1f5f9; }
    .pin-wrap { cursor: pointer; transition: transform 0.15s ease; }
    .pin-wrap.active { transform: scale(1.22); z-index: 1000 !important; }
  </style>
</head>
<body>
  <div id="map"></div>
  <script>
    var markersData = $markersJson;
    var map = L.map('map', { zoomControl: true }).setView([$centerLat, $centerLng], 12);
    map.zoomControl.setPosition('bottomright');
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 18,
      attribution: ''
    }).addTo(map);

    var redPinSvg = '<svg width="28" height="36" viewBox="0 0 28 36" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M14 0C6.268 0 0 6.268 0 14c0 9.625 14 22 14 22s14-12.375 14-22C28 6.268 21.732 0 14 0z" fill="#E11D48"/><circle cx="14" cy="13.5" r="5.5" fill="#FFFFFF"/></svg>';
    var activePinSvg = '<svg width="32" height="42" viewBox="0 0 28 36" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M14 0C6.268 0 0 6.268 0 14c0 9.625 14 22 14 22s14-12.375 14-22C28 6.268 21.732 0 14 0z" fill="#B91C1C"/><circle cx="14" cy="13.5" r="5.5" fill="#FFFFFF"/></svg>';

    var bounds = [];
    var markersMap = {};
    var initialIdx = ${widget.selectedIndex};
    markersData.forEach(function(item) {
      bounds.push([item.lat, item.lng]);
      var isFirst = item.index === initialIdx;
      var icon = L.divIcon({
        className: 'custom-div-icon',
        html: '<div id="pin-' + item.index + '" class="pin-wrap ' + (isFirst ? 'active' : '') + '">' + (isFirst ? activePinSvg : redPinSvg) + '</div>',
        iconSize: [28, 36],
        iconAnchor: [14, 36]
      });
      var m = L.marker([item.lat, item.lng], { icon: icon }).addTo(map);
      markersMap[item.index] = m;
      var starsHtml = '';
      var starCount = Math.max(1, Math.min(5, item.stars || 4));
      for (var s = 0; s < starCount; s++) { starsHtml += '&#9733;'; }
      var imgHtml = item.image
        ? '<img src="' + item.image + '" style="width:68px;height:58px;object-fit:cover;border-radius:8px;flex-shrink:0;" />'
        : '<div style="width:68px;height:58px;border-radius:8px;background:#E2E8F0;flex-shrink:0;"></div>';
      var popupHtml =
        '<div style="width:230px;font-family:-apple-system,BlinkMacSystemFont,sans-serif;">' +
          '<div style="font-weight:700;font-size:13px;color:#0F172A;line-height:1.3;margin-bottom:3px;">' + item.name + '</div>' +
          '<div style="color:#F59E0B;font-size:12px;letter-spacing:1px;margin-bottom:8px;">' + starsHtml + '</div>' +
          '<div style="display:flex;gap:10px;align-items:center;">' +
            imgHtml +
            '<div style="flex:1;display:flex;flex-direction:column;gap:6px;">' +
              '<button onclick="HotelSelected.postMessage(\\'' + item.index + '\\')" style="background:#EF4444;color:#fff;border:none;border-radius:6px;padding:7px 10px;font-size:12px;font-weight:600;cursor:pointer;width:100%;">Select Room</button>' +
              '<button onclick="this.innerHTML=\\'&#9829; Shortlisted\\';this.style.color=\\'#EF4444\\';" style="background:#fff;color:#334155;border:1px solid #CBD5E1;border-radius:6px;padding:5px 10px;font-size:11px;font-weight:600;cursor:pointer;width:100%;">&#9825; Shortlist</button>' +
            '</div>' +
          '</div>' +
        '</div>';
      m.bindPopup(popupHtml, {
        closeButton: true,
        maxWidth: 260,
        offset: [0, -28],
        autoPan: true,
        autoPanPaddingTopLeft: L.point(16, 150),
        autoPanPaddingBottomRight: L.point(16, 20)
      });
      if (isFirst) { window._initialMarker = m; }
      m.on('click', function() {
        document.querySelectorAll('.pin-wrap').forEach(function(el) {
          el.classList.remove('active');
          el.innerHTML = redPinSvg;
        });
        var el = document.getElementById('pin-' + item.index);
        if (el) {
          el.classList.add('active');
          el.innerHTML = activePinSvg;
        }
        HotelSelected.postMessage(String(item.index));
      });
    });

    window.selectMarkerByIndex = function(index) {
      var item = markersData.find(function(m) { return m.index === index; });
      var m = markersMap[index];
      if (item && m) {
        document.querySelectorAll('.pin-wrap').forEach(function(el) {
          el.classList.remove('active');
          el.innerHTML = redPinSvg;
        });
        var el = document.getElementById('pin-' + index);
        if (el) {
          el.classList.add('active');
          el.innerHTML = activePinSvg;
        }
        map.panTo([item.lat, item.lng]);
        m.openPopup();
      }
    };

    if (bounds.length > 0) {
      map.fitBounds(bounds, { padding: [40, 40], maxZoom: 14 });
    }
    if (window._initialMarker) {
      setTimeout(function() { window._initialMarker.openPopup(); }, 150);
    }
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    final selectedHotel = widget.hotels.isNotEmpty && _selectedIndex < widget.hotels.length
        ? widget.hotels[_selectedIndex]
        : null;

    final mapBody = Stack(
      children: [
        WebViewWidget(controller: _controller),
        if (_isLoading)
          const Center(child: CircularProgressIndicator(color: Color(0xFF003B95))),
        if (widget.inlineMode && widget.onCloseInline != null)
          Positioned(
            top: 10,
            right: 10,
            child: InkWell(
              onTap: widget.onCloseInline,
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFDC2626),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 18),
              ),
            ),
          ),
        if (!widget.inlineMode && selectedHotel != null)
          Positioned(
              left: 14,
              right: 14,
              bottom: 18,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HotelDetailScreen(
                          hotel: selectedHotel,
                          checkin: widget.checkin,
                          checkout: widget.checkout,
                          rooms: widget.rooms,
                          adults: widget.adults,
                          children: widget.children,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: selectedHotel.thumbnailImage,
                            width: 88,
                            height: 88,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              width: 88,
                              height: 88,
                              color: const Color(0xFFE2E8F0),
                              child: const Icon(Icons.hotel, color: Color(0xFF94A3B8)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                selectedHotel.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  ...List.generate(
                                    selectedHotel.starRating.clamp(1, 5),
                                    (_) => const Icon(Icons.star, size: 13, color: Color(0xFFF59E0B)),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF16A34A),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      selectedHotel.guestRating.toStringAsFixed(1),
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                selectedHotel.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${_currency.format(selectedHotel.pricePerNight.round())} / night',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF003B95)),
                                  ),
                                  const Text(
                                    'View Details →',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF16A34A)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );

    if (widget.inlineMode) {
      return mapBody;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF071A36),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.city, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('${widget.hotels.length} hotels on map', style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.list, color: Colors.white, size: 18),
            label: const Text('List View', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: mapBody,
    );
  }
}
