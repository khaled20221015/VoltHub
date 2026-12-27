import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/rating.dart';
import '../../theme/app_colors.dart';
import '../auth/widgets/status_banner.dart';
import 'widgets/star_picker.dart';

// The sheet that rates a finished session, for both sides:
//
//   Rate Abdali Boulevard Charging Hub        (driver → station)
//   Rate Omar Haddad                          (owner  → driver)
//
//   ★ ★ ★ ★ ☆
//      Good
//   ┌──────────────────────────────────────┐
//   │ Anything to add? (optional)          │
//   └──────────────────────────────────────┘
//   [ Send rating ]
//
// Stars are required, the comment is not. The sheet does not know which side
// it rates: the caller passes [send], which is ApiClient.rateStation or
// ApiClient.rateDriver. On success the sheet closes with the saved Rating; if
// the API says no (already rated, session not over…) the message stays on the
// sheet and nothing closes.
//
// Used by: MyBookingsPage, ChargingDetailsPage, RateDriversPage.
class RatingSheet extends StatefulWidget {
  const RatingSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.hint,
    required this.send,
  });

  final String title;
  final String subtitle;
  final String hint;

  /// Sends the rating to the API and returns what it saved.
  final Future<Rating> Function(int stars, String comment) send;

  /// Opens the sheet. Returns the saved Rating, or null if it was closed.
  static Future<Rating?> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String hint,
    required Future<Rating> Function(int stars, String comment) send,
  }) =>
      showModalBottomSheet<Rating>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => RatingSheet(title: title, subtitle: subtitle, hint: hint, send: send),
      );

  @override
  State<RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<RatingSheet> {
  static const maxLength = 500;

  final _comment = TextEditingController();

  int _stars = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars == 0) {
      setState(() => _error = 'Pick from 1 to 5 stars first.');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final rating = await widget.send(_stars, _comment.text);

      if (mounted) Navigator.of(context).pop(rating);
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _sending = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      // Lifts the sheet above the keyboard while the comment is typed.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(22, 12, 22, 20 + MediaQuery.viewPaddingOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.outlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(widget.subtitle, style: TextStyle(fontSize: 13, height: 1.4, color: c.muted)),
              const SizedBox(height: 14),

              StarPicker(
                value: _stars,
                onChanged: _sending ? (_) {} : (stars) => setState(() {
                  _stars = stars;
                  _error = null;
                }),
              ),
              const SizedBox(height: 14),

              TextField(
                key: const ValueKey('rating-comment'),
                controller: _comment,
                enabled: !_sending,
                minLines: 3,
                maxLines: 5,
                maxLength: maxLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  filled: true,
                  fillColor: c.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: c.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: c.outline),
                  ),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 6),
                StatusBanner(message: _error!, onDismiss: () => setState(() => _error = null)),
              ],

              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _sending ? null : _submit,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_sending ? 'Sending…' : 'Send rating'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
