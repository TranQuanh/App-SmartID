import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Phiếu khai báo lưu trú (slug `hotel_checkin`).
///
/// Trường bổ sung: phone, room_number, checkin_date, checkout_date.
class HotelCheckinTemplate extends StatelessWidget {
  final FormTemplateData data;

  const HotelCheckinTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Phiếu khai báo lưu trú',
        subtitle: '(Dùng cho cơ sở lưu trú du lịch)',
        code: data.code,
      ),
      const SizedBox(height: 10),

      const FormSectionTitle('I. THÔNG TIN KHÁCH LƯU TRÚ'),
      CitizenInfoBlock(data: data, showOrigin: false),
      FormDottedLine(
          prefix: '- Số điện thoại liên hệ: ', value: data.sv('phone')),

      const SizedBox(height: 8),
      const FormSectionTitle('II. THÔNG TIN LƯU TRÚ'),
      FormDottedLine(prefix: '- Số phòng: ', value: data.sv('room_number')),
      FormInlineRow(items: [
        InlineFieldItem(
            label: 'Ngày đến', value: data.sv('checkin_date'), flex: 1),
        InlineFieldItem(
            label: 'Ngày đi (dự kiến)',
            value: data.sv('checkout_date'),
            flex: 1),
      ]),
      const SizedBox(height: 5),
      const FormSectionTitle('Mục đích lưu trú:', bold: false),
      const Wrap(spacing: 18, runSpacing: 6, children: [
        FormCheckOption('Du lịch', checked: true),
        FormCheckOption('Công tác'),
        FormCheckOption('Thăm thân'),
      ]),

      const SizedBox(height: 8),
      const FormStaticText(
        'Cơ sở lưu trú có trách nhiệm thông báo lưu trú của khách tới cơ quan '
        'Công an theo quy định của Luật Cư trú. Khách lưu trú cam kết thông tin '
        'khai báo là chính xác.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Lễ tân',
        rightTitle: 'Khách lưu trú',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
