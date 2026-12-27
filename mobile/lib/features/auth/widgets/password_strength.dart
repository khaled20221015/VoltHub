import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';

// Three bars under a new password: Weak, Fair or Strong. Longer passwords and
// a mix of letters, digits and symbols fill more bars.
//
// Used by: SignUpPage and NewPasswordStep (forgot password).
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password});

  final String password;

  int get _score {
    if (password.isEmpty) return 0;

    var score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 10) score++;

    final hasLetter = password.contains(RegExp(r'[A-Za-z]'));
    final hasDigit = password.contains(RegExp(r'\d'));
    final hasSymbol = password.contains(RegExp(r'[^A-Za-z0-9]'));
    if ([hasLetter, hasDigit, hasSymbol].where((x) => x).length >= 3) score++;

    return score.clamp(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (password.isEmpty) return const SizedBox(height: 10);

    const labels = ['Weak', 'Fair', 'Strong'];
    final colors = [c.danger, c.primary, c.success];
    final index = (_score - 1).clamp(0, 2);

    return Padding(
      padding: const EdgeInsets.only(top: 9, left: 2, right: 2),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: i < _score ? colors[index] : c.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (i < 2) const SizedBox(width: 5),
          ],
          const SizedBox(width: 11),
          SizedBox(
            width: 46,
            child: Text(
              labels[index],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors[index],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
