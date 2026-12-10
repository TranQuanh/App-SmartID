import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/form_type.dart';
import '../../data/models/id_card.dart';
import '../forms/templates/form_template_registry.dart';

/// Tờ giấy "biểu mẫu hoàn chỉnh" — NGUỒN DUY NHẤT cho cả màn xem trước
/// ([PreviewScreen]) lẫn file PDF ([PdfService]), để bản in giống hệt bản
/// trên màn hình.
///
/// Biểu mẫu có template riêng → dùng template (FormTemplateRegistry);
/// slug lạ → bố cục văn bản hành chính chung ([_GenericFormPaper]).
class FormPaper extends StatelessWidget {
  final FormType formType;
  final IdCardData card;
  final Map<String, String> supp;
  final String code;

  const FormPaper({
    super.key,
    required this.formType,
    required this.card,
    required this.supp,
    required this.code,
  });

  @override
  Widget build(BuildContext context) {
    return FormTemplateRegistry.buildOutput(
          formType: formType,
          card: card,
          supp: supp,
          code: code,
        ) ??
        _GenericFormPaper(
            formType: formType, card: card, supp: supp, code: code);
  }
}

/// Bố cục chung cho biểu mẫu chưa có template riêng.
class _GenericFormPaper extends StatelessWidget {
  final FormType formType;
  final IdCardData card;
  final Map<String, String> supp;
  final String code;

  const _GenericFormPaper({
    required this.formType,
    required this.card,
    required this.supp,
    required this.code,
  });

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr =
        'Ngày ${_two(now.day)} tháng ${_two(now.month)} năm ${now.year}';
    final cardMap = card.toMap();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: .4),
              blurRadius: 30,
              offset: const Offset(0, 14)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(children: [
              const Text('CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 2),
              const Text('Độc lập – Tự do – Hạnh phúc',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              Container(width: 120, height: 1.5, color: AppColors.ink),
            ]),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(children: [
              Text(formType.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                      color: AppColors.ink)),
              const SizedBox(height: 5),
              Text('Mã hồ sơ: $code',
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                      fontFamily: 'monospace')),
            ]),
          ),
          const SizedBox(height: 18),
          _sectionTitle('I. THÔNG TIN CÔNG DÂN'),
          ...IdCardData.displayOrder
              .map((e) => _row(e[1], cardMap[e[0]] ?? '')),
          const SizedBox(height: 16),
          _sectionTitle('II. THÔNG TIN BỔ SUNG'),
          ...formType.supp.map((s) => _row(s.label, supp[s.key] ?? '')),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 180,
              child: Column(children: [
                Text(dateStr,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.inkSoft)),
                const SizedBox(height: 4),
                const Text('NGƯỜI KHAI',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const Text('(Ký, ghi rõ họ tên)',
                    style: TextStyle(fontSize: 10.5, color: AppColors.muted)),
                const SizedBox(height: 26),
                Text(card.fullName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.only(left: 8),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.flagRed, width: 3)),
        ),
        child: Text(t,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.navy)),
      );

  Widget _row(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.lineSoft)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label,
                  style:
                      const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(value.trim().isEmpty ? '—' : value,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
            ),
          ],
        ),
      );
}
