import 'package:flutter/material.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_withdrawal_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class WithdrawalsFilters extends StatelessWidget {
  const WithdrawalsFilters({
    super.key,
    required this.state,
    required this.controller,
    required this.ownersState,
  });

  final OwnerWithdrawalsState state;
  final OwnerWithdrawalsController controller;
  final AccountOwnersState ownersState;

  @override
  Widget build(BuildContext context) {
    final range = resolveLocalRange(state.filterStart, state.filterEnd);

    final ownerItems = ownersState.owners
        .map(
          (owner) => DropdownMenuItem<String?>(
            value: owner.id,
            child: Text(owner.name),
          ),
        )
        .toList();

    final isMobile = PlatformUtils.isMobilePlatform();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DateRangeFilterChip(
                    range: range,
                    onRangeChanged: (picked) async {
                      controller.setFilters(
                        start: rangeStartUtc(picked.start),
                        end: rangeEndUtc(picked.end),
                      );
                      await controller.refresh();
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: state.ownerId,
                    decoration: const InputDecoration(labelText: 'Owner'),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All owners'),
                      ),
                      ...ownerItems,
                    ],
                    onChanged: (value) async {
                      controller.setFilters(ownerId: value);
                      await controller.refresh();
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset filters'),
                    onPressed: () async {
                      final now = DateTime.now();
                      controller.setFilters(
                        start: rangeStartUtc(startOfCurrentMonth(now)),
                        end: rangeEndUtc(endOfCurrentMonth(now)),
                        ownerId: null,
                      );
                      await controller.refresh();
                    },
                  ),
                ],
              )
            : Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DateRangeFilterChip(
                    range: range,
                    onRangeChanged: (picked) async {
                      controller.setFilters(
                        start: rangeStartUtc(picked.start),
                        end: rangeEndUtc(picked.end),
                      );
                      await controller.refresh();
                    },
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String?>(
                      initialValue: state.ownerId,
                      decoration: const InputDecoration(labelText: 'Owner'),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All owners'),
                        ),
                        ...ownerItems,
                      ],
                      onChanged: (value) async {
                        controller.setFilters(ownerId: value);
                        await controller.refresh();
                      },
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset filters'),
                    onPressed: () async {
                      final now = DateTime.now();
                      controller.setFilters(
                        start: rangeStartUtc(startOfCurrentMonth(now)),
                        end: rangeEndUtc(endOfCurrentMonth(now)),
                        ownerId: null,
                      );
                      await controller.refresh();
                    },
                  ),
                ],
              ),
      ),
    );
  }
}

