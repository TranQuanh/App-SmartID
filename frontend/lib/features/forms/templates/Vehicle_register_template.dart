import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Giấy khai đăng ký xe (slug `vehicle_register`).
///
/// Trường bổ sung: phone, vehicle_brand, vehicle_color, engine_number,
/// chassis_number.
class VehicleRegisterTemplate extends StatelessWidget {
  final FormTemplateData data;

  const VehicleRegisterTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Giấy khai đăng ký xe',
        subtitle: '(Xe mô tô, xe gắn máy)',
        code: data.code,
      ),
      const FormRecipient('Công an quận / huyện ......................'),
      const SizedBox(height: 8),

      const FormSectionTitle('I. THÔNG TIN CHỦ XE'),
      CitizenInfoBlock(data: data, nameLabel: 'Tên chủ xe', showOrigin: false),
      FormDottedLine(
          prefix: '- Số điện thoại liên hệ: ', value: data.sv('phone')),

      const SizedBox(height: 8),
      const FormSectionTitle('II. THÔNG TIN XE'),
      FormInlineRow(items: [
        InlineFieldItem(
            label: 'Nhãn hiệu, số loại',
            value: data.sv('vehicle_brand'),
            flex: 3),
        InlineFieldItem(
            label: 'Màu sơn', value: data.sv('vehicle_color'), flex: 2),
      ]),
      const SizedBox(height: 5),
      FormDottedLine(prefix: '- Số máy: ', value: data.sv('engine_number')),
      FormDottedLine(prefix: '- Số khung: ', value: data.sv('chassis_number')),
      const SizedBox(height: 4),
      const FormSectionTitle('Nguồn gốc xe:', bold: false),
      const Wrap(spacing: 18, runSpacing: 6, children: [
        FormCheckOption('Xe mua mới', checked: true),
        FormCheckOption('Xe sang tên'),
      ]),

      const SizedBox(height: 8),
      const FormStaticText(
        'Tôi xin cam đoan về nội dung khai trên là đúng và hoàn toàn chịu trách '
        'nhiệm trước pháp luật về chiếc xe đăng ký.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Cán bộ đăng ký xe',
        rightTitle: 'Chủ xe',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
