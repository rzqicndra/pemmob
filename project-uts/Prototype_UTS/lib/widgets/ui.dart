import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionTitle(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const SurfaceCard({super.key, required this.child, this.onTap,
    this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: child,
      ),
    ),
  );
}

class StatusPill extends StatelessWidget {
  final String status;
  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final success = normalized.contains('selesai') || normalized.contains('disetujui');
    final warning = normalized.contains('menunggu') || normalized.contains('pending');
    final bg = success ? AppColors.successSurface : (warning ? AppColors.warningSurface : AppColors.paleRed);
    final fg = success ? AppColors.success : (warning ? AppColors.warning : AppColors.primary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(status, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: fg)),
    );
  }
}

class FeatureIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color? background;
  final double size;
  const FeatureIcon(this.icon, {super.key, this.color = AppColors.primary,
    this.background, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: background ?? AppColors.paleRed,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: color, size: size * .52),
  );
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const InfoRow({super.key, required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 19, color: AppColors.primary),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ])),
    ]),
  );
}

class MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const MetricTile({super.key, required this.label, required this.value,
    required this.icon, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FeatureIcon(icon, color: color, background: color.withValues(alpha: 0.09)),
      const SizedBox(height: 12),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ]),
  );
}

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4DE),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const Row(children: [
      Icon(Icons.info_outline, color: AppColors.warning, size: 16),
      SizedBox(width: 8),
      Expanded(child: Text('Prototype UI • data simulasi, belum tersambung API',
        style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w600))),
    ]),
  );
}

class PagePadding extends StatelessWidget {
  final List<Widget> children;
  const PagePadding({super.key, required this.children});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
    children: children,
  );
}

class LabelField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  const LabelField({super.key, required this.label, required this.controller,
    required this.hint, this.keyboardType, this.validator, this.maxLines = 1});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  final String title;
  final String description;
  const EmptyState({super.key, required this.title, required this.description});

  @override
  Widget build(BuildContext context) => SurfaceCard(
    child: Column(children: [
      const SizedBox(height: 12),
      const FeatureIcon(Icons.inbox_outlined, size: 54),
      const SizedBox(height: 14),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(description, textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      const SizedBox(height: 12),
    ]),
  );
}

void showDemoMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
