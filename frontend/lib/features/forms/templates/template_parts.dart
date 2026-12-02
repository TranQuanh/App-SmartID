/// Phần dùng chung cho các template biểu mẫu mới: khối thông tin công dân
/// lấy từ CCCD, dòng ngày tháng, tiêu đề "Kính gửi", tiêu đề bên ký.
library template_parts;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'form_template_registry.dart';
import 'form_widgets.dart';

/// Giá trị hiển thị trên giấy: chế độ xem trước (preview) luôn để trống.
extension FormTemplateValues on FormTemplateData {
  /// Giá trị trường CCCD (`fullName`, `idNumber`, ...).
  String cv(String key) => isPreview ? '' : cardValue(key);

  /// Giá trị trường bổ sung của biểu mẫu.
  String sv(String key) => isPreview ? '' : suppValue(key);
}

/// "Ngày dd tháng MM năm yyyy" của hôm nay.
String formTodayLine() {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  return 'Ngày ${two(now.day)} tháng ${two(now.month)} năm ${now.year}';
}

/// Dòng "Kính gửi: ..." căn giữa.
class FormRecipient extends StatelessWidget {
  final String to;

  const FormRecipient(this.to, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Center(
        child: Text.rich(
          TextSpan(children: [
            const TextSpan(
                text: 'Kính gửi: ',
                style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(text: to),
          ]),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
        ),
      ),
    );
  }
}

/// Khối thông tin công dân lấy từ CCCD (dùng chung cho mọi biểu mẫu).
///
/// [showOrigin]: in thêm Quê quán. [showBack]: in Ngày cấp / Có giá trị đến /
/// Nơi cấp (mặt sau thẻ). [residenceLabel]: nhãn của dòng nơi thường trú.
class CitizenInfoBlock extends StatelessWidget {
  final FormTemplateData data;
  final bool showOrigin;
  final bool showBack;
  final String nameLabel;
  final String residenceLabel;

  const CitizenInfoBlock({
    super.key,
    required this.data,
    this.showOrigin = true,
    this.showBack = true,
    this.nameLabel = 'Họ và tên',
    this.residenceLabel = '- Nơi thường trú: ',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormInlineRow(items: [
          InlineFieldItem(
              label: nameLabel, value: data.cv('fullName'), flex: 3),
          InlineFieldItem(label: 'Giới tính', value: data.cv('sex'), flex: 1),
        ]),
        const SizedBox(height: 5),
        FormInlineRow(items: [
          InlineFieldItem(
              label: 'Số định danh cá nhân / CCCD',
              value: data.cv('idNumber'),
              flex: 3),
          InlineFieldItem(label: 'Ngày sinh', value: data.cv('dob'), flex: 2),
        ]),
        const SizedBox(height: 5),
        FormDottedLine(
            prefix: '- Quốc tịch: ', value: data.cv('nationality')),
        if (showOrigin)
          FormDottedLine(prefix: '- Quê quán: ', value: data.cv('origin')),
        FormDottedLine(prefix: residenceLabel, value: data.cv('residence')),
        if (showBack) ...[
          FormInlineRow(items: [
            InlineFieldItem(
                label: 'Ngày cấp CCCD', value: data.cv('issueDate'), flex: 1),
            InlineFieldItem(
                label: 'Có giá trị đến', value: data.cv('expiry'), flex: 1),
          ]),
          const SizedBox(height: 5),
          FormDottedLine(prefix: '- Nơi cấp: ', value: data.cv('issuePlace')),
        ],
      ],
    );
  }
}

/// Tiêu đề bên ký kết / bên liên quan (nền nhạt, viền trái màu).
class FormPartyHeader extends StatelessWidget {
  final String title;
  final Color color;

  const FormPartyHeader(this.title,
      {super.key, this.color = AppColors.navy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6, bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(4),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Text(title,
          style: TextStyle(
              fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// Một ô tick tĩnh kèm nhãn (dùng cho lựa chọn cố định trên giấy).
class FormCheckOption extends StatelessWidget {
  final String label;
  final bool checked;

  const FormCheckOption(this.label, {super.key, this.checked = false});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 14,
        height: 14,
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.ink, width: 1),
          color: checked ? AppColors.navy : Colors.transparent,
        ),
        child: checked
            ? const Icon(Icons.check, size: 10, color: Colors.white)
            : null,
      ),
      Text(label, style: const TextStyle(fontSize: 12, color: AppColors.ink)),
    ]);
  }
}
