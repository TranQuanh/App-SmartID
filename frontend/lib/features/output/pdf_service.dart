import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/form_type.dart';
import '../../data/models/id_card.dart';
import 'form_paper.dart';

/// Lỗi xuất PDF đã diễn giải sẵn cho người dùng.
class PdfExportException implements Exception {
  final String message;
  const PdfExportException(this.message);
  @override
  String toString() => message;
}

/// Xuất biểu mẫu hoàn chỉnh ra PDF A4 và mở hộp thoại chia sẻ / in.
///
/// PDF GIỐNG HỆT màn xem trước: vẽ chính widget [FormPaper] (template của
/// biểu mẫu) ngoài màn hình thành ảnh độ phân giải cao rồi đặt vào trang PDF.
/// Không dựng lại bố cục bằng `pdf/widgets`, không cần tải phông qua mạng
/// (dùng phông chữ app đã có sẵn).
class PdfService {
  const PdfService._();

  /// Bề rộng logic (dp) khi vẽ tờ giấy để in — gần tỉ lệ A4 hơn màn hình
  /// điện thoại nên chữ in ra to, rõ. Nội dung/bố cục vẫn là template gốc.
  static const double _paperWidth = 520;

  /// Độ nét ảnh: 3 điểm ảnh / dp (≈ 280 dpi trên khổ A4).
  static const double _pixelRatio = 3;

  /// Lề trang PDF (point).
  static const double _margin = 28;

  static Future<void> exportForm({
    required BuildContext context,
    required FormType formType,
    required IdCardData card,
    required Map<String, String> supp,
    required String code,
  }) async {
    final paper = FormPaper(
        formType: formType, card: card, supp: supp, code: code);

    final ui.Image image;
    try {
      image = await _renderWidget(context, paper);
    } catch (e) {
      throw PdfExportException('Không dựng được biểu mẫu để xuất PDF: $e');
    }

    final List<pw.MemoryImage> pages;
    try {
      pages = await _toPageImages(image);
    } finally {
      image.dispose();
    }

    final doc = pw.Document();
    for (final page in pages) {
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(_margin),
        build: (_) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Image(page, fit: pw.BoxFit.contain),
        ),
      ));
    }

    final safeCode = code.replaceAll('#', '');
    // sharePdf mở native share sheet: Zalo, Messenger, email, in, lưu file…
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'SmartID_${formType.id}_$safeCode.pdf',
    );
  }

  /// Vẽ [widget] ngoài màn hình (không cần hiển thị) thành ảnh.
  ///
  /// Dùng Theme / MediaQuery / View của [context] để chữ, màu và phông giống
  /// hệt khi hiển thị trong app.
  static Future<ui.Image> _renderWidget(
      BuildContext context, Widget widget) async {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final view = View.of(context);

    final boundary = RenderRepaintBoundary();
    const logical = Size(_paperWidth, 20000);
    final renderView = RenderView(
      view: view,
      child: RenderPositionedBox(
          alignment: Alignment.topCenter, child: boundary),
      configuration: ViewConfiguration(
        logicalConstraints: BoxConstraints(
            maxWidth: logical.width, maxHeight: logical.height),
        physicalConstraints: BoxConstraints(
            maxWidth: logical.width, maxHeight: logical.height),
        devicePixelRatio: 1.0,
      ),
    );

    final pipelineOwner = PipelineOwner()..rootNode = renderView;
    renderView.prepareInitialFrame();

    final focusManager = FocusManager();
    final buildOwner =
        BuildOwner(focusManager: focusManager, onBuildScheduled: () {});

    final root = RenderObjectToWidgetAdapter<RenderBox>(
      container: boundary,
      child: MediaQuery(
        data: media,
        child: Theme(
          data: theme,
          child: Directionality(
            textDirection: TextDirection.ltr,
            // Material trong suốt: cùng DefaultTextStyle như dưới Scaffold.
            child: Material(
              type: MaterialType.transparency,
              // Cho chiều cao tự do để tờ giấy cao đúng bằng nội dung.
              child: UnconstrainedBox(
                constrainedAxis: Axis.horizontal,
                alignment: Alignment.topCenter,
                child: SizedBox(width: _paperWidth, child: widget),
              ),
            ),
          ),
        ),
      ),
    ).attachToRenderTree(buildOwner);

    buildOwner.buildScope(root);
    buildOwner.finalizeTree();
    pipelineOwner.flushLayout();
    pipelineOwner.flushCompositingBits();
    pipelineOwner.flushPaint();

    try {
      return await boundary.toImage(pixelRatio: _pixelRatio);
    } finally {
      focusManager.dispose();
    }
  }

  /// Chia ảnh tờ giấy thành các trang A4. Nếu chỉ dài hơn một trang chút ít
  /// (≤ 15%) thì thu nhỏ vừa 1 trang thay vì cắt sang trang 2.
  static Future<List<pw.MemoryImage>> _toPageImages(ui.Image image) async {
    final availW = PdfPageFormat.a4.width - 2 * _margin;
    final availH = PdfPageFormat.a4.height - 2 * _margin;
    final heightAtFullWidth = image.height * availW / image.width;

    if (heightAtFullWidth <= availH * 1.15) {
      return [pw.MemoryImage(await _png(image))];
    }

    final sliceH = (availH / availW * image.width).floor();
    final pages = <pw.MemoryImage>[];
    for (var top = 0; top < image.height; top += sliceH) {
      final h = math.min(sliceH, image.height - top);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, top.toDouble(), image.width.toDouble(), h.toDouble()),
        Rect.fromLTWH(0, 0, image.width.toDouble(), h.toDouble()),
        Paint(),
      );
      final slice =
          await recorder.endRecording().toImage(image.width, h);
      try {
        pages.add(pw.MemoryImage(await _png(slice)));
      } finally {
        slice.dispose();
      }
    }
    return pages;
  }

  static Future<Uint8List> _png(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw const PdfExportException('Không mã hoá được ảnh biểu mẫu.');
    }
    return data.buffer.asUint8List();
  }
}
