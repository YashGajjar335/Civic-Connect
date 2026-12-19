import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart' hide Path;

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/screens/auth/explore/repo/explore_repo.dart';
import 'package:civic_connect/widget/ui/civic_map_pin.dart';
import 'package:civic_connect/services/app_telemetry.dart';

/// Signature allowing tests or alternative renderers to inject a custom
/// tile/map layer instead of downloading live OpenFreeMap vector tiles.
typedef ExploreMapLayerBuilder =
    Widget Function(
      BuildContext context,
      ExploreMapLayerStyle style,
      bool showLabels,
    );

/// Interactive OpenFreeMap-powered vector map displaying civic issue markers,
/// user GPS location, optional 500 m alert radius, and tap/long-press area
/// selection.
class ExploreMapView extends StatefulWidget {
  /// External map controller shared with [ExploreScreen] for smooth panning.
  final MapController mapController;

  /// Optional selected location around which the map opens and draws alert radius.
  final LocationOption? selectedLocation;

  /// Optional live GPS coordinates rendered as the pulsing blue location dot.
  final LatLng? currentPosition;

  /// Visible filtered civic issues rendered as selectable pins.
  final List<ExploreIssue> issues;

  /// Currently active issue ID rendered highlighted and elevated.
  final String? selectedIssueId;

  /// Active OpenFreeMap style (`Standard`, `Simple`, or `Night`).
  final ExploreMapLayerStyle layerStyle;

  /// Whether road/place labels are rendered inside the vector tile layer.
  final bool showLabels;

  /// Whether to draw the 500 m alert circle around [selectedLocation].
  final bool showAlertRadius;

  /// Whether tapping the map directly picks a custom exploration location.
  final bool isPickingLocation;

  /// Invoked when the user taps an issue marker pin.
  final ValueChanged<ExploreIssue> onIssueSelected;

  /// Invoked when the user selects a custom map location via tap or long-press.
  final ValueChanged<LatLng> onLocationPicked;

  /// Optional test hook overriding the [vt.VectorTileLayer] builder.
  final ExploreMapLayerBuilder? mapLayerBuilder;

  /// Creates an [ExploreMapView].
  const ExploreMapView({
    super.key,
    required this.mapController,
    this.selectedLocation,
    this.currentPosition,
    required this.issues,
    this.selectedIssueId,
    required this.layerStyle,
    required this.showLabels,
    required this.showAlertRadius,
    required this.isPickingLocation,
    required this.onIssueSelected,
    required this.onLocationPicked,
    this.mapLayerBuilder,
  });

  @override
  State<ExploreMapView> createState() => _ExploreMapViewState();
}

class _ExploreMapViewState extends State<ExploreMapView> {
  final Map<ExploreMapLayerStyle, Future<vt.Style>> _styleFutures = {};
  final Map<ExploreMapLayerStyle, vt.Style> _loadedStyles = {};

  Future<vt.Style> _getOrLoadStyle(ExploreMapLayerStyle layerStyle) {
    return _styleFutures.putIfAbsent(layerStyle, () async {
      final style = await vt.StyleReader(uri: layerStyle.styleUrl).read();
      _loadedStyles[layerStyle] = style;
      return style;
    });
  }

  void _retryLoadStyle(ExploreMapLayerStyle layerStyle) {
    setState(() {
      _styleFutures.remove(layerStyle);
    });
  }

  @override
  void dispose() {
    for (final style in _loadedStyles.values) {
      style.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];

    // Show GPS blue indicator when available.
    if (widget.currentPosition != null) {
      markers.add(
        Marker(
          point: widget.currentPosition!,
          width: 34.r,
          height: 34.r,
          alignment: Alignment.center,
          child: const _CurrentLocationDot(),
        ),
      );
    }

    // Show distinct pin when user picked/searched an area other than live GPS.
    final selectedLoc = widget.selectedLocation;
    if (selectedLoc != null && !selectedLoc.isCurrentLocation) {
      markers.add(
        Marker(
          point: selectedLoc.latLng,
          width: 34.r,
          height: 34.r,
          alignment: Alignment.center,
          child: const _SelectedLocationAnchorMarker(),
        ),
      );
    }

    // Render issue markers with selected marker last so it stays on top.
    final sortedForPaint = [...widget.issues]
      ..sort((a, b) {
        if (a.id == widget.selectedIssueId) return 1;
        if (b.id == widget.selectedIssueId) return -1;
        return 0;
      });

    for (final issue in sortedForPaint) {
      final isSelected = issue.id == widget.selectedIssueId;
      markers.add(
        Marker(
          key: ValueKey('issue-marker-${issue.id}'),
          point: issue.latLng,
          width: isSelected ? 40.r : 36.r,
          height: isSelected ? 46.r : 42.r,
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () => widget.onIssueSelected(issue),
            child: Semantics(
              button: true,
              label: '${issue.category.label}: ${issue.title}',
              selected: isSelected,
              child: _IssuePinMarker(issue: issue, isSelected: isSelected),
            ),
          ),
        ),
      );
    }

    final mapBgColor = widget.layerStyle == ExploreMapLayerStyle.night
        ? const Color(0xFF1F2733)
        : const Color(0xFFEAECEF);

    final center = selectedLoc?.latLng ?? ExploreRepo.ahmedabadCenter;
    final initialZoom = selectedLoc == null ? 12.5 : 15.0;

    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: initialZoom,
        minZoom: 3.0,
        maxZoom: 20.0,
        backgroundColor: mapBgColor,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, point) {
          if (widget.isPickingLocation || widget.selectedLocation == null) {
            widget.onLocationPicked(point);
          }
        },
        onLongPress: (_, point) => widget.onLocationPicked(point),
      ),
      children: [
        if (widget.mapLayerBuilder != null)
          widget.mapLayerBuilder!(context, widget.layerStyle, widget.showLabels)
        else
          _buildOpenFreeMapLayer(),
        if (widget.showAlertRadius && selectedLoc != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point: selectedLoc.latLng,
                radius: 500,
                useRadiusInMeter: true,
                color: ResColors.primary.withValues(alpha: 0.11),
                borderColor: ResColors.primary.withValues(alpha: 0.5),
                borderStrokeWidth: 1.5,
              ),
            ],
          ),
        MarkerLayer(markers: markers),
      ],
    );
  }

  Widget _buildOpenFreeMapLayer() {
    final style = widget.layerStyle;
    return FutureBuilder<vt.Style>(
      key: ValueKey('ofm-style-${style.name}'),
      future: _getOrLoadStyle(style),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          AppTelemetry.log('OpenFreeMap style load error: ${snapshot.error}');
          return Stack(
            children: [
              const ColoredBox(color: ResColors.canvasBg),
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: ResColors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: ResColors.chipBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          size: 18.r,
                          color: ResColors.slate,
                        ),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: Text(
                            'Map tiles offline. Issue pins remain interactive.',
                            style: ResTextStyles.caption.copyWith(
                              fontSize: 12.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        TextButton(
                          onPressed: () => _retryLoadStyle(style),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        final resolved = snapshot.data;
        if (resolved == null) {
          return const ColoredBox(color: Color(0xFFEAECEF));
        }

        return vt.VectorTileLayer(
          key: ValueKey('vt-layer-${style.name}-${widget.showLabels}'),
          theme: resolved.theme,
          tileProviders: resolved.providers,
          rasterSources: resolved.rasterSources,
          sprites: resolved.sprites,
          glyphs: resolved.glyphs,
          showLabels: widget.showLabels,
        );
      },
    );
  }
}

class _CurrentLocationDot extends StatelessWidget {
  const _CurrentLocationDot();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 30.r,
          height: 30.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ResColors.primary.withValues(alpha: 0.22),
          ),
        ),
        Container(
          width: 15.r,
          height: 15.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ResColors.primary,
            border: Border.all(color: ResColors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: ResColors.primary.withValues(alpha: 0.35),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectedLocationAnchorMarker extends StatelessWidget {
  const _SelectedLocationAnchorMarker();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 14.r,
        height: 14.r,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: ResColors.ink,
          border: Border.all(color: ResColors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: ResColors.ink.withValues(alpha: 0.22),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(Icons.my_location, size: 8.r, color: ResColors.white),
      ),
    );
  }
}

class _IssuePinMarker extends StatelessWidget {
  final ExploreIssue issue;
  final bool isSelected;

  const _IssuePinMarker({required this.issue, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final pin = CivicMapPin(
      color: issue.category.color,
      icon: issue.category.icon,
      isSelected: isSelected,
    );
    // Serious issues get a severity dot so they stand out without losing the
    // category color.
    if (issue.severity.index < IssueSeverity.high.index) return pin;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        pin,
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            width: 13.r,
            height: 13.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: issue.severity.accentColor,
              border: Border.all(color: ResColors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
