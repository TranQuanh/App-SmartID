import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Tờ khai tham gia BHXH, BHYT (mẫu TK1-TS, slug `social_insurance`).
///
/// Trường bổ sung: phone, workplace, hospital.
class SocialInsuranceTemplate extends StatelessWidget {
  final FormTemplateData data;

  const SocialInsuranceTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Tờ khai tham gia, điều chỉnh thông tin bảo hiểm xã hội, bảo hiểm y tế',
        subtitle: '(Mẫu TK1-TS)',
        code: data.code,
      ),
      const FormRecipient('Bảo hiểm xã hội quận / huyện ......................'),
      const SizedBox(height: 8),

      const FormSectionTitle('I. THÔNG TIN NGƯỜI THAM GIA'),
      CitizenInfoBlock(data: data),
      FormDottedLine(
          prefix: '- Số điện thoại liên hệ: ', value: data.sv('phone')),

      const SizedBox(height: 8),
      const FormSectionTitle('II. THÔNG TIN THAM GIA'),
      FormDottedLine(
          prefix: '- Đơn vị công tác: ', value: data.sv('workplace')),
      FormDottedLine(
          prefix: '- Nơi đăng ký khám chữa bệnh ban đầu: ',
          value: data.sv('hospital')),
      const SizedBox(height: 4),
      const FormSectionTitle('Loại hình tham gia:', bold: false),
      const Wrap(spacing: 18, runSpacing: 6, children: [
        FormCheckOption('BHXH bắt buộc', checked: true),
        FormCheckOption('BHXH tự nguyện'),
        FormCheckOption('BHYT hộ gia đình'),
      ]),

      const SizedBox(height: 8),
      const FormStaticText(
        'Tôi cam đoan những nội dung kê khai là đúng và chịu trách nhiệm trước '
        'pháp luật về những nội dung đã kê khai.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Xác nhận của đơn vị',
        rightTitle: 'Người kê khai',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
