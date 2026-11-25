import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.required = false,
    this.showRequiredIndicator = true,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.hintText,
    this.textInputAction,
    this.autofillHints,
    this.labelAbove = false,
    this.labelStyle,
    this.hintStyle,
    this.fillColor,
    this.borderRadius,
    this.suffixIcon,
    this.onFieldSubmitted,
    this.onChanged,
    this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final bool required;
  final bool showRequiredIndicator;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final String? hintText;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool labelAbove;
  final TextStyle? labelStyle;
  final TextStyle? hintStyle;
  final Color? fillColor;
  final BorderRadius? borderRadius;
  final Widget? suffixIcon;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText ||
        oldWidget.controller != widget.controller) {
      _obscured = widget.obscureText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final input = TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      obscureText: _obscured,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onFieldSubmitted,
      onChanged: widget.onChanged,
      validator:
          widget.validator ??
          (widget.required
              ? (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null
              : null),
      style: widget.labelAbove
          ? TextStyle(color: AppColors.text, fontSize: 14.sp)
          : null,
      decoration: _decoration(),
    );

    if (!widget.labelAbove) return input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(
          TextStyle(
            color: AppColors.text,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 6.h),
        input,
      ],
    );
  }

  InputDecoration _decoration() {
    final suffix =
        widget.suffixIcon ??
        (widget.obscureText
            ? IconButton(
                tooltip: _obscured ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscured = !_obscured),
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFF747E8D),
                  size: 21.sp,
                ),
              )
            : null);

    if (!widget.labelAbove) {
      return InputDecoration(
        label: _label(TextStyle(color: Colors.grey.shade700)),
        suffixIcon: suffix,
      );
    }

    final radius = widget.borderRadius ?? BorderRadius.circular(12.r);
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
    );

    return InputDecoration(
      hintText: widget.hintText,
      hintStyle:
          widget.hintStyle ??
          TextStyle(
            color: Color(0xFF98A2B3),
            fontSize: 14.sp,
            fontWeight: FontWeight.w400,
          ),
      filled: true,
      fillColor: widget.fillColor ?? Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 14.h),
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
      ),
      suffixIcon: suffix,
    );
  }

  Widget _label(TextStyle defaultStyle) {
    return RichText(
      text: TextSpan(
        text: widget.label,
        style: widget.labelStyle ?? defaultStyle,
        children: [
          if (widget.required && widget.showRequiredIndicator)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}
