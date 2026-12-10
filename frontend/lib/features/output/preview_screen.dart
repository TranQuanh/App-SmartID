import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/form_type.dart';
import '../../data/models/id_card.dart';
import '../../data/models/submitted_record.dart';
import '../../data/session/session_store.dart';
import '../records/edit_record_screen.dart';
import 'form_paper.dart';
import 'pdf_service.dart';
import 'success_screen.dart';

/// Màn hình 6 — Biểu mẫu hoàn chỉnh dạng văn bản hành chính + tải PDF.
///
/// [readOnly] = true khi mở lại một hồ sơ đã gửi từ tab Hồ sơ.
/// [record] cần được truyền khi [readOnly]=true để bật nút Sửa.
class PreviewScreen extends StatefulWidget {
  final FormType formType;
  final IdCardData card;
  final Map<String, String> supp;
  final String code;
  final bool readOnly;
  /// Hồ sơ gốc — chỉ dùng khi [readOnly]=true (để mở màn hình sửa).
  final SubmittedRecord? record;

  const PreviewScreen({
    super.key,
    required this.formType,
    required this.card,
    required this.supp,
    required this.code,
    this.readOnly = false,
    this.record,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  /// Chặn bấm "Gửi hồ sơ" hai lần.
  bool _submitting = false;

  /// Dữ liệu hiển thị hiện tại — có thể cập nhật sau khi sửa.
  late IdCardData _card;
  late Map<String, String> _supp;
  late SubmittedRecord? _record;

  @override
  void initState() {
    super.initState();
    _card = widget.card;
    _supp = widget.supp;
    _record = widget.record;
  }

  /// Xử lý gửi hồ sơ sau khi USER tự xác nhận đã kiểm tra thông tin.
  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final reviewConfirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận gửi hồ sơ'),
        content: const Text(
            'Bạn đã kiểm tra và sửa thông tin trích xuất chưa?\n'
            'Bấm "Đồng ý" để gửi hồ sơ lên hệ thống.\n'
            'Bấm "Hủy" để quay lại kiểm tra tiếp.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Hủy')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Đồng ý', style: TextStyle(color: AppColors.valid))),
        ],
      ),
    );

    if (!mounted) return;
    // Không nhả lock ở đây — phải giữ đến khi submitRecord() hoàn tất (FE-002).
    // Lock chỉ được nhả trong catch (lỗi) hoặc sau khi navigate thành công.
    if (reviewConfirmed == null || !reviewConfirmed) {
      // User bấm Hủy → nhả lock để cho phép thử lại.
      setState(() => _submitting = false);
      return;
    }

    try {
      final saved = await sessionStore.submitRecord(
        formType: widget.formType,
        card: _card,
        supp: _supp,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => SuccessScreen(
          formType: widget.formType,
          card: _card,
          supp: _supp,
          code: saved.code,
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('Không gửi được hồ sơ: $e');
    }
  }

  bool _exporting = false;

  Future<void> _download() async {
    if (_exporting) return;
    _exporting = true;
    try {
      await PdfService.exportForm(
        context: context,
        formType: widget.formType,
        card: _card,
        supp: _supp,
        code: widget.code,
      );
    } on PdfExportException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Không xuất được PDF: $e');
    } finally {
      _exporting = false;
    }
  }

  /// Mở màn hình sửa hồ sơ. Khi lưu thành công sẽ cập nhật dữ liệu hiển thị.
  Future<void> _openEdit() async {
    if (_record == null) return;
    // Tạo record tạm với dữ liệu hiện tại (phòng khi đã sửa trước đó).
    final currentRecord = SubmittedRecord(
      id: _record!.id,
      code: _record!.code,
      formId: _record!.formId,
      name: _card.fullName,
      date: _record!.date,
      card: _card,
      supp: _supp,
    );
    final result = await Navigator.of(context).push<SubmittedRecord>(
      MaterialPageRoute(
        builder: (_) => EditRecordScreen(
          formType: widget.formType,
          record: currentRecord,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _card = result.card;
        _supp = result.supp;
        _record = result;
      });
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF33405C),
      body: Column(
        children: [
          _header(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // Cùng widget với file PDF (PdfService) → bản in giống hệt.
                FormPaper(
                  formType: widget.formType,
                  card: _card,
                  supp: _supp,
                  code: widget.code,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          _actions(),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      color: AppColors.navy,
      padding: EdgeInsets.fromLTRB(
          18, MediaQuery.of(context).padding.top + 12, 18, 12),
      child: Row(
        children: [
          // Nút back (DEF-35: nhãn cho trình đọc màn hình)
          Semantics(
            button: true,
            label: 'Quay lại',
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back, size: 18, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Tiêu đề
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Biểu mẫu hoàn chỉnh',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text(
                  widget.readOnly
                      ? 'Hồ sơ · ${widget.code}'
                      : 'Xem trước trước khi gửi',
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      color: AppColors.onNavy),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Nút Sửa — chỉ hiển thị ở chế độ readOnly có record
          if (widget.readOnly && _record != null) ...[
            const SizedBox(width: 10),
            InkWell(
              onTap: _openEdit,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.cobalt.withValues(alpha: .85),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text('Sửa',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _actions() {
    return Container(
      color: AppColors.navy,
      padding: EdgeInsets.fromLTRB(
          18, 12, 18, MediaQuery.of(context).padding.bottom + 14),
      child: widget.readOnly ? _readOnlyActions() : _submitActions(),
    );
  }

  /// Thanh hành động chế độ xem hồ sơ đã tạo: Chia sẻ PDF · Xong.
  /// Nút Sửa đã chuyển lên header.
  Widget _readOnlyActions() {
    return Row(
      children: [
        // Nút Chia sẻ PDF — mở native share sheet (Zalo, Mess, email, in...)
        Expanded(
          child: SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _download,
              icon: const Icon(Icons.share_outlined, size: 20),
              label: const Text('Chia sẻ PDF',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.star,
                foregroundColor: AppColors.navy,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Nút Xong
        Expanded(
          child: SizedBox(
            height: 54,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(
                    color: Colors.white.withValues(alpha: .35), width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: const Text('Xong',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ],
    );
  }

  /// Thanh hành động chế độ gửi hồ sơ mới: Chia sẻ PDF · Gửi hồ sơ.
  Widget _submitActions() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _download,
              icon: const Icon(Icons.share_outlined, size: 20),
              label: const Text('Chia sẻ PDF',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.star,
                foregroundColor: AppColors.navy,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.flagRed,
                disabledBackgroundColor: AppColors.flagRedSoft,
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.button)),
              ),
              child: const Text('Gửi hồ sơ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ],
    );
  }

}