import 'package:flutter/material.dart';

/// Trường bổ sung của một loại biểu mẫu — nằm ngoài thông tin trên thẻ CCCD,
/// do người dùng nhập tay ở màn hình đối chiếu.
///
/// P2: đến từ server qua `GET /api/v1/forms` (`required_fields` JSONB
/// `[{key,label,hint}, ...]`) — nguồn duy nhất; bản mock dùng `kFormTypes`.
class SuppField {
  final String key;
  final String label;
  final String hint;

  const SuppField({required this.key, required this.label, required this.hint});

  factory SuppField.fromJson(Map<String, dynamic> json) => SuppField(
        key: json['key']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        hint: json['hint']?.toString() ?? '',
      );
}

/// Một loại biểu mẫu: định nghĩa tiêu đề, mô tả, các trường bổ sung.
///
/// Màu/glyph KHÔNG có trên server — giữ phía client theo slug để hiển thị ổn
/// định; slug lạ (admin thêm mới) dùng bộ mặc định.
class FormType {
  final String id; // slug
  final String title;
  final String desc;
  final bool requiresFront;
  final bool requiresBack;
  final List<SuppField> supp;
  final String glyph;
  final Color color;
  final Color tint;
  final List<dynamic> layout; // JSON layout for supplemental fields rendering

  const FormType({
    required this.id,
    required this.title,
    required this.desc,
    this.requiresFront = true,
    this.requiresBack = true,
    this.supp = const [],
    this.glyph = '📋',
    this.color = const Color(0xFF1656C4),
    this.tint = const Color(0xFFEAF0FB),
    this.layout = const [],
  });

  /// Dựng từ phản hồi `GET /api/v1/forms`. `required_fields` là list
  /// `{key,label,hint}`. Glyph/màu lấy từ bảng tra theo slug.
  factory FormType.fromJson(Map<String, dynamic> json) {
    final style = _kFormStyle[json['slug']?.toString()] ??
        const _FormStyle('📋', Color(0xFF1656C4), Color(0xFFEAF0FB));
    final fields = <SuppField>[];
    final raw = json['required_fields'];
    if (raw is List) {
      for (final f in raw) {
        if (f is Map<String, dynamic>) fields.add(SuppField.fromJson(f));
      }
    }
    final layoutRaw = json['layout'];
    final List<dynamic> layoutList = layoutRaw is List ? List<dynamic>.from(layoutRaw) : <dynamic>[];

    return FormType(
      id: json['slug']?.toString() ?? '',
      title: json['name']?.toString() ?? '',
      desc: json['description']?.toString() ?? '',
      requiresFront: json['requires_front'] is bool
          ? json['requires_front'] as bool
          : true,
      requiresBack: json['requires_back'] is bool
          ? json['requires_back'] as bool
          : true,
      supp: fields,
      glyph: style.glyph,
      color: style.color,
      tint: style.tint,
      layout: layoutList,
    );
  }
}

/// Màu/glyph client-side cho các slug quen thuộc — không phải hợp đồng API.
class _FormStyle {
  final String glyph;
  final Color color;
  final Color tint;
  const _FormStyle(this.glyph, this.color, this.tint);
}

const _kFormStyle = <String, _FormStyle>{
  'atm_open': _FormStyle('🏦', Color(0xFF0B6E4F), Color(0xFFE5F4EE)),
  'health_declare': _FormStyle('🩺', Color(0xFFB3261E), Color(0xFFFBEAE9)),
  'service_contract': _FormStyle('📄', Color(0xFF1656C4), Color(0xFFEAF0FB)),
  'bank_loan': _FormStyle('💰', Color(0xFFB26A00), Color(0xFFFFF3E0)),
  'sim_register': _FormStyle('📱', Color(0xFF6A1B9A), Color(0xFFF3E5F5)),
  'residence_change': _FormStyle('🏠', Color(0xFF00796B), Color(0xFFE0F2F1)),
  'job_application': _FormStyle('💼', Color(0xFF283593), Color(0xFFE8EAF6)),
  'social_insurance': _FormStyle('🧾', Color(0xFF00838F), Color(0xFFE0F7FA)),
  'hotel_checkin': _FormStyle('🏨', Color(0xFF5D4037), Color(0xFFEFEBE9)),
  'vehicle_register': _FormStyle('🛵', Color(0xFF455A64), Color(0xFFECEFF1)),
};

const _phoneField = SuppField(
  key: 'phone',
  label: 'Số điện thoại liên hệ',
  hint: 'Nhập số điện thoại đang sử dụng',
);

/// Danh sách biểu mẫu dùng cho chế độ MOCK (`ApiConfig.useMock`) — không có
/// server. Ở chế độ thật, danh mục phải lấy từ `GET /api/v1/forms`.
const kFormTypes = <FormType>[
  FormType(
    id: 'atm_open',
    title: 'Đăng ký mở thẻ ATM',
    desc: 'Kê khai thông tin cá nhân khi mở tài khoản thanh toán.',
    glyph: '🏦',
    color: Color(0xFF0B6E4F),
    tint: Color(0xFFE5F4EE),
    supp: [
      SuppField(
        key: 'phone',
        label: 'Số điện thoại liên hệ',
        hint: 'Nhập số điện thoại đang sử dụng',
      ),
      SuppField(
        key: 'occupation',
        label: 'Nghề nghiệp hiện tại',
        hint: 'Ví dụ: Nhân viên văn phòng',
      ),
    ],
    layout: [], // default empty layout; can be customized later
  ),
  FormType(
    id: 'health_declare',
    title: 'Khai báo y tế',
    desc: 'Tờ khai sức khỏe phục vụ khám chữa bệnh.',
    glyph: '🩺',
    color: Color(0xFFB3261E),
    tint: Color(0xFFFBEAE9),
    supp: [
      SuppField(
        key: 'phone',
        label: 'Số điện thoại liên hệ',
        hint: 'Nhập số điện thoại đang sử dụng',
      ),
      SuppField(
        key: 'symptoms',
        label: 'Triệu chứng (nếu có)',
        hint: 'Nhập triệu chứng hoặc ghi "Không"',
      ),
    ],
    layout: [],
  ),
  FormType(
    id: 'service_contract',
    title: 'Hợp đồng dịch vụ',
    desc: 'Đăng ký ký hợp đồng cung cấp dịch vụ.',
    glyph: '📄',
    color: Color(0xFF1656C4),
    tint: Color(0xFFEAF0FB),
    supp: [
      SuppField(
        key: 'phone',
        label: 'Số điện thoại liên hệ',
        hint: 'Nhập số điện thoại đang sử dụng',
      ),
      SuppField(
        key: 'company',
        label: 'Công ty / đơn vị',
        hint: 'Nhập tên công ty nếu ký thay tổ chức',
      ),
    ],
    layout: [],
  ),
  FormType(
    id: 'bank_loan',
    title: 'Đề nghị vay vốn tiêu dùng',
    desc: 'Giấy đề nghị vay vốn cá nhân tại ngân hàng.',
    glyph: '💰',
    color: Color(0xFFB26A00),
    tint: Color(0xFFFFF3E0),
    supp: [
      _phoneField,
      SuppField(
        key: 'monthly_income',
        label: 'Thu nhập bình quân hằng tháng',
        hint: 'Ví dụ: 15.000.000 đồng',
      ),
      SuppField(
        key: 'loan_amount',
        label: 'Số tiền đề nghị vay',
        hint: 'Ví dụ: 50.000.000 đồng',
      ),
      SuppField(
        key: 'loan_purpose',
        label: 'Mục đích vay',
        hint: 'Ví dụ: Mua sắm thiết bị gia đình',
      ),
    ],
  ),
  FormType(
    id: 'sim_register',
    title: 'Đăng ký thông tin thuê bao',
    desc: 'Chuẩn hoá thông tin chủ thuê bao di động theo CCCD.',
    glyph: '📱',
    color: Color(0xFF6A1B9A),
    tint: Color(0xFFF3E5F5),
    supp: [
      SuppField(
        key: 'subscriber_number',
        label: 'Số thuê bao',
        hint: 'Số điện thoại cần đăng ký',
      ),
      SuppField(
        key: 'carrier',
        label: 'Nhà mạng',
        hint: 'Ví dụ: Viettel, VinaPhone, MobiFone',
      ),
    ],
  ),
  FormType(
    id: 'residence_change',
    title: 'Thay đổi thông tin cư trú',
    desc: 'Tờ khai thay đổi thông tin cư trú (mẫu CT01).',
    glyph: '🏠',
    color: Color(0xFF00796B),
    tint: Color(0xFFE0F2F1),
    supp: [
      _phoneField,
      SuppField(
        key: 'change_content',
        label: 'Nội dung đề nghị',
        hint: 'Ví dụ: Đăng ký tạm trú',
      ),
      SuppField(
        key: 'new_address',
        label: 'Địa chỉ nơi cư trú mới',
        hint: 'Số nhà, đường, phường/xã, tỉnh/thành phố',
      ),
    ],
  ),
  FormType(
    id: 'job_application',
    title: 'Đơn xin việc',
    desc: 'Đơn ứng tuyển kèm thông tin cá nhân của ứng viên.',
    glyph: '💼',
    color: Color(0xFF283593),
    tint: Color(0xFFE8EAF6),
    supp: [
      SuppField(
        key: 'company',
        label: 'Công ty ứng tuyển',
        hint: 'Tên công ty nhận đơn',
      ),
      SuppField(
        key: 'position',
        label: 'Vị trí ứng tuyển',
        hint: 'Ví dụ: Nhân viên kinh doanh',
      ),
      SuppField(
        key: 'education',
        label: 'Trình độ học vấn / chuyên môn',
        hint: 'Ví dụ: Cử nhân Quản trị kinh doanh',
      ),
      _phoneField,
      SuppField(
        key: 'email',
        label: 'Email',
        hint: 'Địa chỉ email liên hệ',
      ),
    ],
  ),
  FormType(
    id: 'social_insurance',
    title: 'Tham gia BHXH, BHYT',
    desc: 'Tờ khai tham gia bảo hiểm xã hội, bảo hiểm y tế (TK1-TS).',
    glyph: '🧾',
    color: Color(0xFF00838F),
    tint: Color(0xFFE0F7FA),
    supp: [
      _phoneField,
      SuppField(
        key: 'workplace',
        label: 'Đơn vị công tác',
        hint: 'Tên cơ quan, công ty đang làm việc',
      ),
      SuppField(
        key: 'hospital',
        label: 'Nơi đăng ký khám chữa bệnh ban đầu',
        hint: 'Ví dụ: Bệnh viện Đa khoa quận 1',
      ),
    ],
  ),
  FormType(
    id: 'hotel_checkin',
    title: 'Khai báo lưu trú',
    desc: 'Phiếu khai báo lưu trú tại khách sạn, nhà nghỉ.',
    glyph: '🏨',
    color: Color(0xFF5D4037),
    tint: Color(0xFFEFEBE9),
    supp: [
      _phoneField,
      SuppField(
        key: 'room_number',
        label: 'Số phòng',
        hint: 'Ví dụ: 305',
      ),
      SuppField(
        key: 'checkin_date',
        label: 'Ngày đến',
        hint: 'DD/MM/YYYY',
      ),
      SuppField(
        key: 'checkout_date',
        label: 'Ngày đi (dự kiến)',
        hint: 'DD/MM/YYYY',
      ),
    ],
  ),
  FormType(
    id: 'vehicle_register',
    title: 'Đăng ký xe máy',
    desc: 'Giấy khai đăng ký xe mô tô, xe gắn máy.',
    glyph: '🛵',
    color: Color(0xFF455A64),
    tint: Color(0xFFECEFF1),
    supp: [
      _phoneField,
      SuppField(
        key: 'vehicle_brand',
        label: 'Nhãn hiệu, số loại',
        hint: 'Ví dụ: Honda Vision',
      ),
      SuppField(
        key: 'vehicle_color',
        label: 'Màu sơn',
        hint: 'Ví dụ: Đỏ đen',
      ),
      SuppField(
        key: 'engine_number',
        label: 'Số máy',
        hint: 'In trên lốc máy / hoá đơn',
      ),
      SuppField(
        key: 'chassis_number',
        label: 'Số khung',
        hint: 'In trên khung xe / hoá đơn',
      ),
    ],
  ),
];

/// Tra loại biểu mẫu theo id; trả về biểu mẫu đầu tiên nếu không tìm thấy.
FormType formTypeById(String id) {
  for (final f in kFormTypes) {
    if (f.id == id) return f;
  }
  return kFormTypes.first;
}