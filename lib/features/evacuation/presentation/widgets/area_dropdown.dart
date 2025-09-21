// area_dropdown.dart
import 'package:flutter/material.dart';
import 'package:marikina_flood_forecast/core/constants.dart';

class AreaDropdown extends StatelessWidget {
  final String? selectedArea;
  final Function(String?) onAreaChanged;
  final bool isLoading;

  const AreaDropdown({
    super.key,
    this.selectedArea,
    required this.onAreaChanged,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedArea,
          isExpanded: true,
          hint: const Text(
            'Select Evacuation Area',
            style: TextStyle(color: Colors.grey),
          ),
          items: [
            ...AppConstants.evacuationAreas.map((area) => DropdownMenuItem(
              value: area,
              child: Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 20,
                    color: theme.primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      area,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
          onChanged: isLoading ? null : onAreaChanged,
          icon: isLoading
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Icon(
            Icons.keyboard_arrow_down,
            color: theme.iconTheme.color,
          ),
        ),
      ),
    );
  }
}