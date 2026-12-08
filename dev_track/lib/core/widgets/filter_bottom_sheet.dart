import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';

class FilterBottomSheet extends StatelessWidget {
  const FilterBottomSheet({
    super.key,
    required this.title,
    required this.child,
    required this.onReset,
    required this.onApply,
  });

  final String title;
  final Widget child;
  final VoidCallback onReset;
  final VoidCallback onApply;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
    required VoidCallback onReset,
    required VoidCallback onApply,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXl),
        ),
        side: BorderSide(color: context.colors.borderStrong, width: 1),
      ),
      builder: (sheetContext) {
        return FilterBottomSheet(
          title: title,
          onReset: onReset,
          onApply: () {
            onApply();
            Navigator.of(sheetContext).pop();
          },
          child: builder(sheetContext),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: context.textTheme.headlineSmall),
                  ),
                  AppButton(
                    label: 'Reset',
                    variant: AppButtonVariant.ghost,
                    isCompact: true,
                    onPressed: onReset,
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Divider(color: colors.border),
              const SizedBox(height: AppConstants.spaceSm),
              Flexible(
                child: SingleChildScrollView(child: child),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              AppButton(
                label: 'Apply Filters',
                expand: true,
                onPressed: onApply,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
