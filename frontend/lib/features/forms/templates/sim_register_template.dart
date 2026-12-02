import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Phiếu đăng ký thông tin thuê bao di động (slug `sim_register`).
///
/// Trường bổ sung: subscriber_number, carrier.
class SimRegisterTemplate extends StatelessWidget {
  final FormTemplateData data;

  const SimRegisterTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Phiếu đăng ký thông tin thuê bao di động',
        subtitle: '(Áp dụng cho thuê bao trả trước và trả sau)',
        code: data.code,
      ),
      const SizedBox(height: 10),

      const FormSectionTitle('I. THÔNG TIN CHỦ THUÊ BAO'),
      CitizenInfoBlock(data: data, nameLabel: 'Họ và tên chủ thuê bao'),

      const SizedBox(height: 8),
      const FormSectionTitle('II. THÔNG TIN THUÊ BAO ĐĂNG KÝ'),
      FormDottedLine(
          prefix: '- Số thuê bao: ', value: data.sv('subscriber_number')),
      FormDottedLine(prefix: '- Nhà mạng: ', value: data.sv('carrier')),
      const SizedBox(height: 4),
      const FormSectionTitle('Hình thức thuê bao:', bold: false),
      const Wrap(spacing: 18, runSpacing: 6, children: [
        FormCheckOption('Trả trước', checked: true),
        FormCheckOption('Trả sau'),
      ]),

      const SizedBox(height: 8),
      const FormSectionTitle('III. CAM KẾT'),
      const FormStaticText(
        'Tôi xác nhận số thuê bao trên do tôi trực tiếp sử dụng, thông tin đăng '
        'ký là chính xác và đồng ý để nhà mạng đối chiếu với Cơ sở dữ liệu quốc '
        'gia về dân cư theo quy định của pháp luật về viễn thông.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Giao dịch viên',
        rightTitle: 'Chủ thuê bao',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
