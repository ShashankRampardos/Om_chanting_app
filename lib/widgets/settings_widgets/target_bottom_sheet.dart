import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:number_inc_dec/number_inc_dec.dart';
import 'package:om/providers/target.dart';

class TargetBottomSheet extends ConsumerStatefulWidget {
  const TargetBottomSheet({super.key});

  @override
  ConsumerState<TargetBottomSheet> createState() => _TargetBottomSheetState();
}

class _TargetBottomSheetState extends ConsumerState<TargetBottomSheet> {
  static const Color _offWhite = Color(0xFFF5F2EB);
  static const Color _chantGold = Color(0xFFFFB01C);

  late final TextEditingController _controller;
  late final int _initialVal;

  @override
  void initState() {
    super.initState();
    _initialVal = ref.read(targetNotifierProvider);
    _controller = TextEditingController(text: _initialVal.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetNotifier = ref.read(targetNotifierProvider.notifier);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag handle
          Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Text(
            'Set Chanting Target',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _offWhite,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(thickness: 1, color: Colors.white12),
          const SizedBox(height: 16),
          SizedBox(
            height: 56,
            width: 170,
            child: NumberInputWithIncrementDecrement(
              controller: _controller,
              min: 1,
              max: 1000,
              incDecFactor: 1,
              initialValue: _initialVal,
              style: const TextStyle(
                color: _offWhite,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              incIconColor: _chantGold,
              decIconColor: _chantGold,
              widgetContainerDecoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white24),
              ),
              numberFieldDecoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Colors.white12),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final parsed =
                        int.tryParse(_controller.text.trim()) ?? _initialVal;
                    final clamped = parsed.clamp(1, 1000);
                    targetNotifier.setTarget(clamped);
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _chantGold,
                    foregroundColor: const Color(0xFF0D1117),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Set Target',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
