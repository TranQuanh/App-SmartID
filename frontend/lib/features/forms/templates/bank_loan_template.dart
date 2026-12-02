import 'package:flutter/material.dart';

import 'form_template_registry.dart';
import 'form_widgets.dart';
import 'template_parts.dart';

/// Template Giấy đề nghị vay vốn tiêu dùng (slug `bank_loan`).
///
/// Trường bổ sung: phone, monthly_income, loan_amount, loan_purpose.
class BankLoanTemplate extends StatelessWidget {
  final FormTemplateData data;

  const BankLoanTemplate({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return FormPaperWrapper(children: [
      const FormNationalHeader(),
      const SizedBox(height: 14),
      FormTitle(
        title: 'Giấy đề nghị vay vốn',
        subtitle: '(Vay tiêu dùng cá nhân không tài sản bảo đảm)',
        code: data.code,
      ),
      const FormRecipient('Ngân hàng thương mại cổ phần ......................'),
      const SizedBox(height: 8),

      const FormSectionTitle('I. THÔNG TIN KHÁCH HÀNG'),
      CitizenInfoBlock(data: data),
      FormDottedLine(
          prefix: '- Số điện thoại liên hệ: ', value: data.sv('phone')),
      FormDottedLine(
          prefix: '- Thu nhập bình quân hằng tháng: ',
          value: data.sv('monthly_income')),

      const SizedBox(height: 8),
      const FormSectionTitle('II. THÔNG TIN KHOẢN VAY ĐỀ NGHỊ'),
      FormDottedLine(
          prefix: '- Số tiền đề nghị vay: ', value: data.sv('loan_amount')),
      FormDottedLine(
          prefix: '- Mục đích sử dụng vốn vay: ',
          value: data.sv('loan_purpose')),
      const FormDottedLine(prefix: '- Thời hạn vay: '),
      const SizedBox(height: 4),
      const FormSectionTitle('Phương thức trả nợ:', bold: false),
      const Wrap(spacing: 18, runSpacing: 6, children: [
        FormCheckOption('Trả góp hằng tháng', checked: true),
        FormCheckOption('Trả gốc cuối kỳ'),
      ]),

      const SizedBox(height: 8),
      const FormSectionTitle('III. CAM KẾT CỦA KHÁCH HÀNG'),
      const FormStaticText(
        'Tôi cam kết các thông tin kê khai trên là đúng sự thật; sử dụng vốn vay '
        'đúng mục đích; trả nợ gốc và lãi đầy đủ, đúng hạn theo hợp đồng tín '
        'dụng và đồng ý cho ngân hàng kiểm tra, xác minh các thông tin đã cung cấp.',
        italic: true,
        fontSize: 11.5,
      ),

      FormSignatureRow(
        leftTitle: 'Cán bộ tín dụng',
        rightTitle: 'Người đề nghị vay',
        rightName: data.cv('fullName'),
        dateStr: formTodayLine(),
      ),
    ]);
  }
}
