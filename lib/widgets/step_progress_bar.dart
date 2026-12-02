import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class StepProgressBar extends StatelessWidget {
  final int currentStep;

  const StepProgressBar({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _stepCircle('1', currentStep >= 1),
        _stepLine(),
        _stepCircle('2', currentStep >= 2),
        _stepLine(),
        _stepCircle('3', currentStep >= 3),
      ],
    );
  }

  Widget _stepCircle(String number, bool active) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppColors.primary : Colors.grey.shade300,
      ),
      child: Center(
        child: Text(
          number,
          style: TextStyle(
            color: active ? Colors.white : Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _stepLine() {
    return Expanded(child: Container(height: 2, color: Colors.grey.shade300));
  }
}
