import 'package:flutter/cupertino.dart';

/// The iPhone's switch, for the filters of the Inventory screens.
class CustomToggleSwitch extends StatelessWidget {
  const CustomToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.activeColor,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
    value: value,
    activeTrackColor: activeColor,
    onChanged: onChanged,
  );
}
