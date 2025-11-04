import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BarData {
  final String label;
  final double value;
  final Color? color;
  BarData({required this.label, required num value, this.color})
      : value = value.toDouble();
}

typedef XLabelFormatter = String Function(BarData data, int index);
typedef YLabelFormatter = String Function(double value);

class AxisConfig {
  final bool showAxis;
  final bool showGrid;
  final int ySteps;
  final TextStyle yLabelStyle;
  final TextStyle xLabelStyle;
  final YLabelFormatter yLabelFormatter;
  final XLabelFormatter xLabelFormatter;

  const AxisConfig({
    this.showAxis = true,
    this.showGrid = true,
    this.ySteps = 5,
    this.yLabelStyle = const TextStyle(fontSize: 10, color: Colors.black87),
    this.xLabelStyle = const TextStyle(fontSize: 10, color: Colors.black87),
    this.yLabelFormatter = _defaultYFormatter,
    this.xLabelFormatter = _defaultXFormatter,
  });

  static String _defaultYFormatter(double v) => v.toStringAsFixed(0);
  static String _defaultXFormatter(BarData d, int _) => d.label;
}

class BarChartStyle {
  final EdgeInsets padding;
  final Color axisColor;
  final double axisStrokeWidth;
  final Color gridColor;
  final double gridStrokeWidth;

  final Radius barRadius;
  final double barGap;
  final double? barWidth;
  final Color defaultBarColor;
  final Color hoverBarColor;
  final Color tapFlashColor; // cor do flash de clique
  final TextStyle valueLabelStyle;

  const BarChartStyle({
    this.padding = const EdgeInsets.fromLTRB(44, 16, 16, 40),
    this.axisColor = const Color(0xFF9E9E9E),
    this.axisStrokeWidth = 1,
    this.gridColor = const Color(0xFFE0E0E0),
    this.gridStrokeWidth = 1,
    this.barRadius = const Radius.circular(6),
    this.barGap = 10,
    this.barWidth,
    this.defaultBarColor = const Color(0xFF90CAF9),
    this.hoverBarColor = const Color(0xFF64B5F6),
    this.tapFlashColor = const Color(0xFF1976D2),
    this.valueLabelStyle = const TextStyle(
      fontSize: 10,
      color: Colors.black87,
      fontWeight: FontWeight.w500,
    ),
  });
}

class BarChart extends StatefulWidget {
  final List<BarData> data;

  /// Se for null, não é clicável.
  final void Function(int index, BarData entry)? onBarTap;

  /// Duração opcional de “flash” visual ao clicar (ms). 0 = sem flash.
  final int tapHighlightMs;

  /// Hover visual (desktop/web).
  final bool enableHover;

  final AxisConfig axis;
  final BarChartStyle style;

  const BarChart({
    super.key,
    required this.data,
    this.onBarTap,
    this.tapHighlightMs = 0,
    this.enableHover = true,
    this.axis = const AxisConfig(),
    this.style = const BarChartStyle(),
  });

  @override
  State<BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<BarChart> {
  final List<Rect> _barRects = [];
  int? _hoverIndex;
  int? _tapFlashIndex;
  Timer? _tapTimer;

  @override
  void dispose() {
    _tapTimer?.cancel();
    super.dispose();
  }

  void _startTapFlash(int index) {
    if (widget.tapHighlightMs <= 0) return;
    _tapTimer?.cancel();
    setState(() => _tapFlashIndex = index);
    _tapTimer = Timer(Duration(milliseconds: widget.tapHighlightMs), () {
      if (mounted) setState(() => _tapFlashIndex = null);
    });
  }

  void _handleTapUp(TapUpDetails d) {
    if (widget.onBarTap == null) return;
    final local = d.localPosition;
    for (int i = 0; i < _barRects.length; i++) {
      if (_barRects[i].contains(local)) {
        _startTapFlash(i);
        widget.onBarTap?.call(i, widget.data[i]);
        return;
      }
    }
  }

  void _handleHover(PointerHoverEvent e, Size size) {
    if (!widget.enableHover) return;
    final local = e.localPosition;
    int? idx;
    for (int i = 0; i < _barRects.length; i++) {
      if (_barRects[i].contains(local)) {
        idx = i;
        break;
      }
    }
    if (idx != _hoverIndex) {
      setState(() => _hoverIndex = idx);
    }
  }

  void _clearHover(PointerExitEvent _) {
    if (_hoverIndex != null) setState(() => _hoverIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final isClickable = widget.onBarTap != null;
      final customPaint = CustomPaint(
        size: Size(c.maxWidth, c.maxHeight),
        painter: _BarChartPainter(
          data: widget.data,
          axis: widget.axis,
          style: widget.style,
          hoverIndex: _hoverIndex,
          tapFlashIndex: _tapFlashIndex,
          onBarsLayout: (rects) {
            _barRects
              ..clear()
              ..addAll(rects);
          },
        ),
      );

      return MouseRegion(
        onHover: (e) => _handleHover(e, Size(c.maxWidth, c.maxHeight)),
        onExit: _clearHover,
        cursor: (isClickable && _hoverIndex != null)
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: isClickable
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: _handleTapUp, // clique completo; sem estado persistente
                child: customPaint,
              )
            : customPaint,
      );
    });
  }
}

class _BarChartPainter extends CustomPainter {
  final List<BarData> data;
  final AxisConfig axis;
  final BarChartStyle style;
  final int? hoverIndex;
  final int? tapFlashIndex;
  final void Function(List<Rect> barRects)? onBarsLayout;

  _BarChartPainter({
    required this.data,
    required this.axis,
    required this.style,
    required this.hoverIndex,
    required this.tapFlashIndex,
    this.onBarsLayout,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Rect.fromLTWH(
      style.padding.left,
      style.padding.top,
      size.width - style.padding.left - style.padding.right,
      size.height - style.padding.top - style.padding.bottom,
    );

    // eixos
    if (axis.showAxis) {
      final axisPaint = Paint()
        ..color = style.axisColor
        ..strokeWidth = style.axisStrokeWidth;
      canvas.drawLine(Offset(chart.left, chart.top), Offset(chart.left, chart.bottom), axisPaint);
      canvas.drawLine(Offset(chart.left, chart.bottom), Offset(chart.right, chart.bottom), axisPaint);
    }

    // escala Y
    final maxVal = data.isEmpty ? 0.0 : data.map((e) => e.value).reduce(math.max).toDouble();
    final safeMax = maxVal == 0 ? 1.0 : maxVal;

    // grid + labels Y
    if (axis.ySteps > 0) {
      for (int i = 0; i <= axis.ySteps; i++) {
        final t = i / axis.ySteps;
        final y = chart.bottom - chart.height * t;

        if (axis.showGrid) {
          final gridPaint = Paint()
            ..color = style.gridColor
            ..strokeWidth = style.gridStrokeWidth;
          canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
        }

        final yLabel = axis.yLabelFormatter(safeMax * t);
        final tp = TextPainter(
          text: TextSpan(text: yLabel, style: axis.yLabelStyle),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
        )..layout(maxWidth: style.padding.left - 6);
        tp.paint(canvas, Offset(chart.left - tp.width - 6, y - tp.height / 2));
      }
    }

    // largura das barras
    final count = data.length;
    final autoBarWidth =
        count == 0 ? 0.0 : (chart.width - (style.barGap * (count + 1))) / count;
    final barWidth = style.barWidth == null
        ? autoBarWidth
        : math.min(style.barWidth!, chart.width);

    // desenhar barras
    final barRects = <Rect>[];
    for (int i = 0; i < data.length; i++) {
      final d = data[i];
      final left = chart.left + style.barGap + i * (barWidth + style.barGap);
      final heightFactor = (d.value / safeMax).clamp(0.0, 1.0);
      final h = heightFactor * chart.height;
      final barRect = Rect.fromLTWH(left, chart.bottom - h, barWidth, h);
      barRects.add(barRect);

      // cor: flash de clique > hover > cor do item > default
      Color color = d.color ?? style.defaultBarColor;
      if (i == hoverIndex) color = style.hoverBarColor;
      if (i == tapFlashIndex) color = style.tapFlashColor;

      final rr = RRect.fromRectAndRadius(barRect, style.barRadius);
      canvas.drawRRect(rr, Paint()..color = color);

      // valor acima
      if (barWidth >= 16 && h >= 10) {
        final tp = TextPainter(
          text: TextSpan(text: d.value.toStringAsFixed(0), style: style.valueLabelStyle),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout(maxWidth: barWidth + 24);
        tp.paint(
          canvas,
          Offset(barRect.left + (barWidth - tp.width) / 2, barRect.top - tp.height - 2),
        );
      }

      // label X
      final xText = axis.xLabelFormatter(d, i);
      final xTp = TextPainter(
        text: TextSpan(text: xText, style: axis.xLabelStyle),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: math.max(barWidth + 8, 24));
      xTp.paint(canvas, Offset(barRect.left + (barWidth - xTp.width) / 2, chart.bottom + 4));
    }

    onBarsLayout?.call(barRects);
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) {
    return old.data != data ||
        old.axis != axis ||
        old.style != style ||
        old.hoverIndex != hoverIndex ||
        old.tapFlashIndex != tapFlashIndex;
  }
}
