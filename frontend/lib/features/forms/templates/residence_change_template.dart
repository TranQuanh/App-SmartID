import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Tờ khai thay đổi thông tin cư trú (mẫu CT01, slug
/// `residence_change`).
///
/// Trường bổ sung: phone, change_content, new_address.
class ResidenceChangeTemplate extends StatelessWidget {
  final FormTemplateData data;

  const ResidenceChangeTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Tờ khai thay đổi thông tin cư trú',
        subtitle: '(Mẫu CT01)',
        code: data.code,
      ),
      const FormRecipient('Công an phường / xã ......................'),
      const SizedBox(height: 8),

      const FormSectionTitle('1. THÔNG TIN NGƯỜI KÊ KHAI'),
      CitizenInfoBlock(
        data: data,
        showBack: false,
        residenceLabel: '- Nơi thường trú hiện tại: ',
      ),
      FormDottedLine(
          prefix: '- Số điện thoại liên hệ: ', value: data.sv('phone')),

      const SizedBox(height: 8),
      const FormSectionTitle('2. NỘI DUNG ĐỀ NGHỊ'),
      FormDottedLine(value: data.sv('change_content')),

      const SizedBox(height: 4),
      const FormSectionTitle('3. ĐỊA CHỈ NƠI CƯ TRÚ MỚI'),
      FormDottedLine(value: data.sv('new_address')),

      const SizedBox(height: 8),
      const FormSectionTitle('4. NHỮNG THÀNH VIÊN TRONG HỘ GIA ĐÌNH CÙNG THAY ĐỔI'),
      const FormTable(
        headers: ['TT', 'Họ, chữ đệm và tên', 'Ngày sinh', 'Quan hệ với chủ hộ'],
        rows: [
          ['1', '', '', ''],
          ['2', '', '', ''],
        ],
      ),

      const SizedBox(height: 8),
      const FormStaticText(
        'Tôi xin cam đoan những thông tin kê khai trên là đúng sự thật và chịu '
        'trách nhiệm trước pháp luật về nội dung đã kê khai.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Ý kiến của chủ hộ',
        rightTitle: 'Người kê khai',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
