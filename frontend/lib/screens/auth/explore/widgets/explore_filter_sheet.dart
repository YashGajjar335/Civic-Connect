import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:civic_connect/res/res_colors.dart';
import 'package:civic_connect/res/res_fonts.dart';
import 'package:civic_connect/res/res_text_styles.dart';
import 'package:civic_connect/screens/auth/explore/models/explore_models.dart';
import 'package:civic_connect/widget/view/common_button.dart';

/// Filter criteria bundle returned by [showExploreFilterSheet].
class ExploreFilterSelection {
  /// Selected civic issue category.
  final IssueCategory category;

  /// Selected status (`null` means all statuses).
  final IssueStatus? status;

  /// Maximum distance threshold in meters (`null` means any distance).
  final double? maxDistanceMeters;

  /// Reported timeframe filter.
  final ReportedDateFilter reportedDateFilter;

  /// Result ordering strategy.
  final IssueSortOption sortBy;

  /// Lowest severity shown (`null` means every severity).
  final IssueSeverity? minSeverity;

  /// Creates an [ExploreFilterSelection].
  const ExploreFilterSelection({
    required this.category,
    required this.status,
    required this.maxDistanceMeters,
    required this.reportedDateFilter,
    required this.sortBy,
    this.minSeverity,
  });
}

/// Opens the multi-criteria Filter and Sort modal bottom sheet matching the
/// Civic Connect prototype (`Sort by`, `Distance from you`, `Issue category`,
/// `Status`, `Reported date`, with `Reset` and `Show issues` actions).
Future<ExploreFilterSelection?> showExploreFilterSheet({
  required BuildContext context,
  required IssueCategory initialCategory,
  required IssueStatus? initialStatus,
  required double? initialMaxDistanceMeters,
  required ReportedDateFilter initialReportedDateFilter,
  required IssueSortOption initialSortBy,
  IssueSeverity? initialMinSeverity,
}) {
  return showModalBottomSheet<ExploreFilterSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ResColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ResFonts.radiusDialog.r),
      ),
    ),
    builder: (_) => _ExploreFilterSheet(
      initialCategory: initialCategory,
      initialStatus: initialStatus,
      initialMaxDistanceMeters: initialMaxDistanceMeters,
      initialReportedDateFilter: initialReportedDateFilter,
      initialSortBy: initialSortBy,
      initialMinSeverity: initialMinSeverity,
    ),
  );
}

class _ExploreFilterSheet extends StatefulWidget {
  final IssueCategory initialCategory;
  final IssueStatus? initialStatus;
  final double? initialMaxDistanceMeters;
  final ReportedDateFilter initialReportedDateFilter;
  final IssueSortOption initialSortBy;
  final IssueSeverity? initialMinSeverity;

  const _ExploreFilterSheet({
    required this.initialCategory,
    required this.initialStatus,
    required this.initialMaxDistanceMeters,
    required this.initialReportedDateFilter,
    required this.initialSortBy,
    this.initialMinSeverity,
  });

  @override
  State<_ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<_ExploreFilterSheet> {
  static const List<(String label, double? meters)> _distanceOptions = [
    ('Any', null),
    ('500 m', 500),
    ('1 km', 1000),
    ('2 km', 2000),
    ('5 km', 5000),
  ];

  late IssueCategory _category;
  late IssueStatus? _status;
  late double? _maxDistanceMeters;
  late ReportedDateFilter _reportedDateFilter;
  late IssueSortOption _sortBy;
  late IssueSeverity? _minSeverity;

  static const List<(String label, IssueSeverity? min)> _severityOptions = [
    ('Any', null),
    ('Moderate+', IssueSeverity.moderate),
    ('High+', IssueSeverity.high),
    ('Critical', IssueSeverity.critical),
  ];

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _status = widget.initialStatus;
    _maxDistanceMeters = widget.initialMaxDistanceMeters;
    _reportedDateFilter = widget.initialReportedDateFilter;
    _sortBy = widget.initialSortBy;
    _minSeverity = widget.initialMinSeverity;
  }

  void _resetAll() {
    setState(() {
      _category = IssueCategory.all;
      _status = null;
      _maxDistanceMeters = null;
      _reportedDateFilter = ReportedDateFilter.any;
      _sortBy = IssueSortOption.nearest;
      _minSeverity = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 12.w, 6.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filter and sort',
                      style: ResTextStyles.h2.copyWith(fontSize: 19.sp),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, size: 22.r, color: ResColors.slate),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle('Sort by'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: IssueSortOption.values
                          .map(
                            (option) => _buildOptionChip(
                              label: option.label,
                              selected: _sortBy == option,
                              onTap: () => setState(() => _sortBy = option),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 18.h),
                    _buildSectionTitle('Distance from you'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: _distanceOptions
                          .map(
                            (opt) => _buildOptionChip(
                              label: opt.$1,
                              selected: _maxDistanceMeters == opt.$2,
                              onTap: () =>
                                  setState(() => _maxDistanceMeters = opt.$2),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 18.h),
                    _buildSectionTitle('Issue category'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: IssueCategory.values
                          .map(
                            (cat) => _buildOptionChip(
                              label: cat.label,
                              selected: _category == cat,
                              onTap: () => setState(() => _category = cat),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 18.h),
                    _buildSectionTitle('Status'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        _buildOptionChip(
                          label: 'All',
                          selected: _status == null,
                          onTap: () => setState(() => _status = null),
                        ),
                        ...IssueStatus.values.map(
                          (status) => _buildOptionChip(
                            label: status.label,
                            selected: _status == status,
                            onTap: () => setState(() => _status = status),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    _buildSectionTitle('Severity'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: _severityOptions
                          .map(
                            (opt) => _buildOptionChip(
                              label: opt.$1,
                              selected: _minSeverity == opt.$2,
                              onTap: () =>
                                  setState(() => _minSeverity = opt.$2),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 18.h),
                    _buildSectionTitle('Reported date'),
                    SizedBox(height: 8.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: ReportedDateFilter.values
                          .map(
                            (dateFilter) => _buildOptionChip(
                              label: dateFilter.label,
                              selected: _reportedDateFilter == dateFilter,
                              onTap: () => setState(
                                () => _reportedDateFilter = dateFilter,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 18.h),
              decoration: BoxDecoration(
                color: ResColors.white,
                border: Border(top: BorderSide(color: ResColors.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: CommonButton(
                      label: 'Reset',
                      variant: CommonButtonVariant.soft,
                      onPressed: _resetAll,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: CommonButton(
                      label: 'Show issues',
                      onPressed: () => Navigator.of(context).pop(
                        ExploreFilterSelection(
                          category: _category,
                          status: _status,
                          maxDistanceMeters: _maxDistanceMeters,
                          reportedDateFilter: _reportedDateFilter,
                          sortBy: _sortBy,
                          minSeverity: _minSeverity,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: ResTextStyles.fieldLabel.copyWith(fontSize: 13.5.sp),
    );
  }

  Widget _buildOptionChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: selected ? ResColors.primarySoft : ResColors.white,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: selected ? ResColors.primary : ResColors.chipBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: ResTextStyles.caption.copyWith(
            fontSize: 12.5.sp,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? ResColors.primary : ResColors.ink,
          ),
        ),
      ),
    );
  }
}
