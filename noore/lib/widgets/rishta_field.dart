import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RishtaField extends StatefulWidget {
  const RishtaField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.isPassword = false,
    this.keyboardType,
    this.validator,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
    this.maxLines = 1,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isPassword;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final int maxLines;
  final int? maxLength;

  @override
  State<RishtaField> createState() => _RishtaFieldState();
}

class _RishtaFieldState extends State<RishtaField> {
  final _focus = FocusNode();
  bool _obscure = true;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() => _hasFocus = _focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(_hasFocus ? 255 : 185),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _hasFocus ? AppColors.gold : AppColors.blush,
          width: _hasFocus ? 1.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withAlpha(_hasFocus ? 80 : 0),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.isPassword && _obscure,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onSubmitted,
        autofillHints: widget.autofillHints,
        maxLines: widget.isPassword ? 1 : widget.maxLines,
        maxLength: widget.maxLength,
        cursorColor: AppColors.burgundy,
        style: AppText.body(15.5, weight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle:
          AppText.body(14.5, color: AppColors.charcoal.withAlpha(150)),
          floatingLabelStyle: AppText.body(
            13,
            color: _hasFocus ? AppColors.burgundy : AppColors.dustyRose,
            weight: FontWeight.w700,
          ),
          filled: false,
          counterStyle: AppText.body(11, color: AppColors.dustyRose),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
          prefixIcon: Icon(
            widget.icon,
            size: 22,
            color: _hasFocus ? AppColors.gold : AppColors.dustyRose,
          ),
          suffixIcon: widget.isPassword
              ? IconButton(
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(
              _obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
              color: AppColors.dustyRose,
            ),
          )
              : null,
          errorStyle: AppText.body(12,
              color: AppColors.burgundy, weight: FontWeight.w700),
        ),
      ),
    );
  }
}