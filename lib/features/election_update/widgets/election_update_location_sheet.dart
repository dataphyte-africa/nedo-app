import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_radio.dart';
import '../../../core/models/polling_unit.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/providers/election_provider.dart';
import '../models/election_update_question.dart';

class ElectionUpdateLocationSheet extends ConsumerStatefulWidget {
  const ElectionUpdateLocationSheet({
    super.key,
    this.initialElectionId,
    this.initialElectionName,
    this.initialLocationType = ElectionUpdateLocationType.pollingUnit,
    this.initialLocationId,
    this.initialLocationName,
  });

  final int? initialElectionId;
  final String? initialElectionName;
  final ElectionUpdateLocationType initialLocationType;
  final int? initialLocationId;
  final String? initialLocationName;

  @override
  ConsumerState<ElectionUpdateLocationSheet> createState() =>
      _ElectionUpdateLocationSheetState();
}

class _ElectionUpdateLocationSheetState
    extends ConsumerState<ElectionUpdateLocationSheet> {
  final searchController = TextEditingController();
  late ElectionUpdateLocationType locationType;
  AppElection? selectedElection;
  int? selectedLocationId;
  String? selectedLocationName;

  @override
  void initState() {
    super.initState();
    locationType = widget.initialLocationType;
    selectedLocationId = widget.initialLocationId;
    selectedLocationName = widget.initialLocationName;
    if (widget.initialElectionId != null &&
        widget.initialElectionName?.isNotEmpty == true) {
      selectedElection = AppElection(
        id: widget.initialElectionId!,
        name: widget.initialElectionName!,
        type: '',
        electionDate: null,
        status: '',
      );
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final electionsAsync = ref.watch(electionsProvider);
    final elections = electionsAsync.valueOrNull ?? const <AppElection>[];
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
    final pollingUnitsAsync = ref.watch(pollingUnitsProvider(lgaId));
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final currentElection = _resolvedElection(elections);
    final locations = _locations(
      pollingUnitsAsync.valueOrNull ?? const <PollingUnit>[],
      registrationAreasAsync.valueOrNull ?? const [],
    );
    final query = searchController.text.trim().toLowerCase();
    final filteredLocations = query.isEmpty
        ? locations
        : locations
              .where((location) => location.name.toLowerCase().contains(query))
              .toList();
    final locationLoading =
        locationType == ElectionUpdateLocationType.pollingUnit
        ? pollingUnitsAsync.isLoading
        : registrationAreasAsync.isLoading;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .92,
      minChildSize: .62,
      maxChildSize: .96,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 16.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select location',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _CloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Column(
                  children: [
                    _CycleField(
                      value: currentElection?.name,
                      enabled: elections.isNotEmpty,
                      onTap: elections.isEmpty
                          ? null
                          : () => _chooseElection(elections),
                    ),
                    SizedBox(height: 14.h),
                    Row(
                      children: [
                        Expanded(
                          child: _LocationTypeOption(
                            label: 'Polling Unit',
                            selected:
                                locationType ==
                                ElectionUpdateLocationType.pollingUnit,
                            onTap: () => _setLocationType(
                              ElectionUpdateLocationType.pollingUnit,
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: _LocationTypeOption(
                            label: 'Registration Area',
                            selected:
                                locationType ==
                                ElectionUpdateLocationType.registrationArea,
                            onTap: () => _setLocationType(
                              ElectionUpdateLocationType.registrationArea,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),
                    TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText:
                            locationType ==
                                ElectionUpdateLocationType.pollingUnit
                            ? 'Search polling unit'
                            : 'Search registration area',
                        prefixIcon: Icon(Icons.search_rounded, size: 21.sp),
                        suffixIcon: searchController.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
              Expanded(
                child: locationLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredLocations.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.r),
                          child: Text(
                            locations.isEmpty
                                ? 'No locations available for your profile.'
                                : 'No matches found',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 14.sp,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                        itemCount: filteredLocations.length,
                        itemBuilder: (context, index) {
                          final location = filteredLocations[index];
                          final selected = location.id == selectedLocationId;
                          return _LocationChoiceTile(
                            label: location.name,
                            selected: selected,
                            onTap: currentElection == null
                                ? null
                                : () => _selectLocation(
                                    currentElection,
                                    location.id,
                                    location.name,
                                  ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  AppElection? _resolvedElection(List<AppElection> elections) {
    if (selectedElection == null) {
      return elections.where((election) => election.isOpen).firstOrNull;
    }
    return elections
            .where((election) => election.id == selectedElection!.id)
            .firstOrNull ??
        selectedElection;
  }

  List<_LocationChoice> _locations(
    List<PollingUnit> pollingUnits,
    List<dynamic> registrationAreas,
  ) {
    if (locationType == ElectionUpdateLocationType.pollingUnit) {
      return pollingUnits
          .map((unit) => _LocationChoice(id: unit.id, name: unit.name))
          .toList();
    }
    return registrationAreas
        .map(
          (area) =>
              _LocationChoice(id: area.id as int, name: area.name as String),
        )
        .toList();
  }

  Future<void> _chooseElection(List<AppElection> elections) async {
    final selected = await showModalBottomSheet<AppElection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ElectionCycleSheet(
        elections: elections,
        selectedId: selectedElection?.id,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      selectedElection = selected;
      selectedLocationId = null;
      selectedLocationName = null;
      searchController.clear();
    });
  }

  void _setLocationType(ElectionUpdateLocationType type) {
    if (locationType == type) return;
    setState(() {
      locationType = type;
      selectedLocationId = null;
      selectedLocationName = null;
      searchController.clear();
    });
  }

  void _selectLocation(AppElection election, int id, String name) {
    Navigator.pop(
      context,
      ElectionUpdateLocationSelection(
        election: election,
        locationType: locationType,
        locationId: id,
        locationName: name,
      ),
    );
  }
}

class _LocationChoice {
  const _LocationChoice({required this.id, required this.name});

  final int id;
  final String name;
}

class _CycleField extends StatelessWidget {
  const _CycleField({required this.value, required this.enabled, this.onTap});

  final String? value;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          height: 44.h,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: enabled
                  ? AppColors.primary.withValues(alpha: .34)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value ??
                      (enabled
                          ? 'Select election cycle'
                          : 'Loading election cycles'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: value == null ? AppColors.muted : AppColors.text,
                    fontSize: 14.sp,
                    fontWeight: value == null
                        ? FontWeight.w400
                        : FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: enabled ? AppColors.muted : AppColors.border,
                size: 22.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationTypeOption extends StatelessWidget {
  const _LocationTypeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE6F5FC) : Colors.white,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          height: 42.h,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              AppRadio(
                selected: selected,
                activeColor: AppColors.primary,
                inactiveColor: const Color(0xFFCBD5E1),
              ),
              SizedBox(width: 5.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? AppColors.primary : AppColors.text,
                    fontSize: 13.sp,
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationChoiceTile extends StatelessWidget {
  const _LocationChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF0F4F8) : Colors.transparent,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          constraints: BoxConstraints(minHeight: 48.h),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          child: Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16.sp,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40.r,
      height: 40.r,
      decoration: const BoxDecoration(
        color: Color(0xFFF4F4F4),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: 'Close',
        onPressed: onPressed,
        icon: Icon(Icons.close_rounded, color: AppColors.muted, size: 22.sp),
      ),
    );
  }
}

class _ElectionCycleSheet extends StatelessWidget {
  const _ElectionCycleSheet({required this.elections, this.selectedId});

  final List<AppElection> elections;
  final int? selectedId;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .55,
      minChildSize: .35,
      maxChildSize: .85,
      builder: (context, controller) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 16.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select election cycle',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _CloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                  itemCount: elections.length,
                  itemBuilder: (context, index) {
                    final election = elections[index];
                    final selected = election.id == selectedId;
                    return _LocationChoiceTile(
                      label: election.name,
                      selected: selected,
                      onTap: () => Navigator.pop(context, election),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
