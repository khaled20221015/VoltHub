import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/app_colors.dart';

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.focusNode,
    this.obscure = false,
    this.onToggleObscure,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FocusNode? focusNode;

  final bool obscure;
  final VoidCallback? onToggleObscure;

  final TextInputType? keyboardType;

  final List<TextInputFormatter>? inputFormatters;

  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode _node = widget.focusNode ?? FocusNode();
  bool _ownsNode = false;
  bool _focused = false;
  

  @override
  void initState() {
    super.initState();
    _ownsNode = widget.focusNode == null;
    _node.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted && _focused != _node.hasFocus) {
      setState(() => _focused = _node.hasFocus);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChange);
    if (_ownsNode) _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;

    return FormField<String>(
      validator: (_) => widget.validator?.call(widget.controller.text),
      builder: (state) {
        final hasError = state.hasError;

        final borderColor = hasError
            ? c.danger
            : _focused
                ? c.primary
                : c.outline;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.label, style: text.titleMedium),
            const SizedBox(height: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                color: widget.enabled ? c.surface : c.surfaceMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: borderColor, width: _focused || hasError ? 1.6 : 1.2),
                boxShadow: _focused && !hasError
                    ? [
                        BoxShadow(
                          color: c.primary.withValues(alpha: 0.14),
                          blurRadius: 0,
                          spreadRadius: 3,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: Icon(
                      widget.icon,
                      size: 19,
                      color: hasError
                          ? c.danger
                          : _focused
                              ? c.primary
                              : c.muted,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _node,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      obscureText: widget.obscure,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      autofillHints: widget.autofillHints,
                      style: text.bodyLarge?.copyWith(color: c.ink),
                      cursorWidth: 1.6,
                      cursorRadius: const Radius.circular(1),
                      inputFormatters: [
  
                        FilteringTextInputFormatter.deny(RegExp(r'[\n\r\t]')),
                        ...?widget.inputFormatters,
                      ],
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: widget.hint,
                        hintStyle: text.bodyLarge?.copyWith(color: c.muted),
                        contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onChanged: (_) {
                        if (state.hasError) state.reset();
                      },
                      onSubmitted: widget.onSubmitted,
                    ),
                  ),
                  if (widget.onToggleObscure != null)
                    Semantics(
                      button: true,
                      label: widget.obscure ? 'Show password' : 'Hide password',
                      child: IconButton(
                        onPressed: widget.enabled ? widget.onToggleObscure : null,
                        icon: Icon(
                          widget.obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        color: c.muted,
                        splashRadius: 20,
                        tooltip: widget.obscure ? 'Show password' : 'Hide password',
                      ),
                    )
                  else
                    const SizedBox(width: 8),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              alignment: Alignment.topLeft,
              child: hasError
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6, left: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.error_outline, size: 14, color: c.danger),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              state.errorText!,
                              style: text.bodySmall?.copyWith(color: c.danger),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        );
      },
    );
  }
}
