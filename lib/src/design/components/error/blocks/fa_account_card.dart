import 'package:flutter/material.dart';

import '../fa_error_look.dart';

/// The signed-in account: initial in an accent circle, name, optional id.
class FaAccountCard extends StatelessWidget {
  const FaAccountCard({super.key, required this.name, this.id});

  final String name;
  final String? id;

  @override
  Widget build(BuildContext context) {
    final look = FaErrorLook.of(context);
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '' : trimmed.substring(0, 1).toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: look.accent),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              DecoratedBox(
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: look.accent),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Text(initial,
                        style: look.bodyStrong
                            .copyWith(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: look.bodyStrong),
                    if (id != null) Text(id!, style: look.body),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
