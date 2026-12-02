import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Đơn xin việc (slug `job_application`).
///
/// Trường bổ sung: company, position, education, phone, email.
class JobApplicationTemplate extends StatelessWidget {
  final FormTemplateData data;

  const JobApplicationTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final company = data.sv('company');
    final position = data.sv('position');

    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(title: 'Đơn xin việc', code: data.code),
      FormRecipient(company.isEmpty
          ? 'Ban Giám đốc Công ty ......................'
          : 'Ban Giám đốc $company'),
      const SizedBox(height: 8),

      const FormSectionTitle('I. THÔNG TIN ỨNG VIÊN'),
      CitizenInfoBlock(
        data: data,
        showBack: false,
        nameLabel: 'Tôi tên là',
        residenceLabel: '- Địa chỉ thường trú: ',
      ),
      FormInlineRow(items: [
        InlineFieldItem(label: 'Điện thoại', value: data.sv('phone'), flex: 2),
        InlineFieldItem(label: 'Email', value: data.sv('email'), flex: 3),
      ]),
      const SizedBox(height: 5),
      FormDottedLine(
          prefix: '- Trình độ học vấn / chuyên môn: ',
          value: data.sv('education')),

      const SizedBox(height: 8),
      const FormSectionTitle('II. VỊ TRÍ ỨNG TUYỂN'),
      FormStaticText(
        'Qua thông tin tuyển dụng, tôi được biết Quý Công ty đang có nhu cầu '
        'tuyển dụng vị trí ${position.isEmpty ? '......................' : position}. '
        'Tôi nhận thấy bản thân phù hợp với yêu cầu công việc và mong muốn được '
        'đóng góp vào sự phát triển của Quý Công ty.',
        fontSize: 12,
      ),
      FormDottedLine(prefix: '- Vị trí ứng tuyển: ', value: position),

      const SizedBox(height: 8),
      const FormStaticText(
        'Tôi xin cam đoan những thông tin trên là đúng sự thật. Nếu được tuyển '
        'dụng, tôi sẽ chấp hành nghiêm chỉnh nội quy, quy chế của Công ty và '
        'hoàn thành tốt nhiệm vụ được giao.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        rightTitle: 'Người làm đơn',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
