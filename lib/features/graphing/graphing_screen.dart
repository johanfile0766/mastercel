import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../engines/graphing_engine.dart';

class _PlottedSeries {
  final String expression;
  final CompiledFunction compiled;
  final Color color;
  bool visible = true;

  _PlottedSeries({
    required this.expression,
    required this.compiled,
    required this.color,
  });
}

class GraphingScreen extends StatefulWidget {
  final String? incomingExpression;
  final ValueChanged<String> onSendToMemory;

  const GraphingScreen({
    super.key,
    this.incomingExpression,
    required this.onSendToMemory,
  });

  @override
  State<GraphingScreen> createState() => _GraphingScreenState();
}

class _GraphingScreenState extends State<GraphingScreen> {
  static const List<Color> _palette = [
    Colors.tealAccent,
    Colors.amberAccent,
    Colors.pinkAccent,
    Colors.lightBlueAccent,
    Colors.lightGreenAccent,
  ];

  final _exprCtrl = TextEditingController();
  final List<_PlottedSeries> _series = [];
  String? _error;

  // Viewport in math coordinates
  double _centerX = 0.0;
  double _centerY = 0.0;
  double _scale = 40.0; // pixels per 1 math unit

  // Gesture baseline
  double _baseScale = 40.0;
  Offset _lastFocalPoint = Offset.zero;

  String? _lastAppliedIncoming;

  @override
  void initState() {
    super.initState();
    _compileAndAppend('sin(x)');
    _compileAndAppend('x^2 - 4');
    if (widget.incomingExpression != null) {
      _lastAppliedIncoming = widget.incomingExpression;
      _safeCompileAndAppend(widget.incomingExpression!);
    }
  }

  @override
  void didUpdateWidget(covariant GraphingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.incomingExpression != null &&
        widget.incomingExpression != _lastAppliedIncoming) {
      _lastAppliedIncoming = widget.incomingExpression;
      _safeCompileAndAppend(widget.incomingExpression!);
    }
  }

  void _safeCompileAndAppend(String raw) {
    try {
      _compileAndAppend(raw);
    } on ArgumentError catch (e) {
      _error = e.message.toString();
    }
  }

  @override
  void dispose() {
    _exprCtrl.dispose();
    super.dispose();
  }

  bool _compileAndAppend(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final compiled = CompiledFunction.compile(trimmed);
    final color = _palette[_series.length % _palette.length];
    _series.add(
      _PlottedSeries(
        expression: trimmed,
        compiled: compiled,
        color: color,
      ),
    );
    return true;
  }

  void _addExpression(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    try {
      setState(() {
        _error = null;
        _compileAndAppend(trimmed);
        _exprCtrl.clear();
      });
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    }
  }

  void _resetView() {
    setState(() {
      _centerX = 0.0;
      _centerY = 0.0;
      _scale = 40.0;
    });
  }

  void _zoomBy(double factor) {
    setState(() {
      _scale = (_scale * factor).clamp(5.0, 500.0);
    });
  }

  Future<void> _editSeriesAt(int index) async {
    final current = _series[index];
    final ctrl = TextEditingController(text: current.expression);
    String? dialogError;

    final updated = await showDialog<_PlottedSeries>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void submit() {
            final raw = ctrl.text.trim();
            if (raw.isEmpty) {
              setDialogState(() => dialogError = 'กรุณากรอกสมการ');
              return;
            }
            try {
              final compiled = CompiledFunction.compile(raw);
              final next = _PlottedSeries(
                expression: raw,
                compiled: compiled,
                color: current.color,
              )..visible = current.visible;
              Navigator.of(ctx).pop(next);
            } on ArgumentError catch (e) {
              setDialogState(() => dialogError = e.message.toString());
            }
          }

          return AlertDialog(
            title: Text('แก้ไขสมการ #${index + 1}'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'สมการ เช่น 5y^2 - 3x^2 = 4 หรือ sin(x)',
                errorText: dialogError,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('ยกเลิก'),
              ),
              FilledButton(
                onPressed: submit,
                child: const Text('บันทึก'),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();

    if (updated != null && mounted) {
      setState(() {
        _series[index] = updated;
        _error = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _exprCtrl,
                  decoration: InputDecoration(
                    labelText:
                        'เพิ่มฟังก์ชันหรือสมการ เช่น 5y^2 - 3x^2 = 4, x^2 + y^2 = 9, sin(x)',
                    errorText: _error,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: _addExpression,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _addExpression(_exprCtrl.text),
                icon: const Icon(Icons.add),
                label: const Text('พล็อต'),
              ),
            ],
          ),
        ),
        if (_series.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: _series.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final s = _series[index];
                final label = s.compiled.isImplicit
                    ? s.expression
                    : 'f${index + 1}(x) = ${s.expression}';
                return Material(
                  color: s.visible
                      ? theme.colorScheme.secondaryContainer
                      : theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: s.visible
                          ? s.color.withValues(alpha: 0.7)
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: s.visible ? 'ซ่อนเส้นกราฟ' : 'แสดงเส้นกราฟ',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          s.visible ? Icons.visibility : Icons.visibility_off,
                          size: 16,
                          color: s.color,
                        ),
                        onPressed: () =>
                            setState(() => s.visible = !s.visible),
                      ),
                      InkWell(
                        onTap: () => _editSeriesAt(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                label,
                                style: TextStyle(
                                  decoration: s.visible
                                      ? null
                                      : TextDecoration.lineThrough,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit, size: 14),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'ลบสมการ',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () =>
                            setState(() => _series.removeAt(index)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 6),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onScaleStart: (details) {
                    _baseScale = _scale;
                    _lastFocalPoint = details.localFocalPoint;
                  },
                  onScaleUpdate: (details) {
                    setState(() {
                      final delta = details.localFocalPoint - _lastFocalPoint;
                      _lastFocalPoint = details.localFocalPoint;
                      _centerX -= delta.dx / _scale;
                      _centerY += delta.dy / _scale;
                      _scale = (_baseScale * details.scale).clamp(5.0, 500.0);
                    });
                  },
                  child: ClipRect(
                    child: CustomPaint(
                      painter: _Graph2DPainter(
                        series: _series.where((s) => s.visible).toList(),
                        centerX: _centerX,
                        centerY: _centerY,
                        scale: _scale,
                        gridColor: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.35),
                        axisColor: theme.colorScheme.onSurfaceVariant,
                        labelColor: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Column(
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'graph_zoom_in',
                      tooltip: 'ซูมเข้า',
                      onPressed: () => _zoomBy(1.3),
                      child: const Icon(Icons.add),
                    ),
                    const SizedBox(height: 6),
                    FloatingActionButton.small(
                      heroTag: 'graph_zoom_out',
                      tooltip: 'ซูมออก',
                      onPressed: () => _zoomBy(1 / 1.3),
                      child: const Icon(Icons.remove),
                    ),
                    const SizedBox(height: 6),
                    FloatingActionButton.small(
                      heroTag: 'graph_reset',
                      tooltip: 'รีเซ็ตมุมมอง',
                      onPressed: _resetView,
                      child: const Icon(Icons.center_focus_strong),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Card(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Text(
                      'จุดตัดแกน X แสดงด้วยจุดสีขาว • ลากเพื่อเลื่อน / หยิกเพื่อซูม',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Graph2DPainter extends CustomPainter {
  final List<_PlottedSeries> series;
  final double centerX;
  final double centerY;
  final double scale;
  final Color gridColor;
  final Color axisColor;
  final Color labelColor;

  _Graph2DPainter({
    required this.series,
    required this.centerX,
    required this.centerY,
    required this.scale,
    required this.gridColor,
    required this.axisColor,
    required this.labelColor,
  });

  double _worldToScreenX(double wx, Size size) =>
      size.width * 0.5 + (wx - centerX) * scale;

  double _worldToScreenY(double wy, Size size) =>
      size.height * 0.5 - (wy - centerY) * scale;

  double _screenToWorldX(double sx, Size size) =>
      centerX + (sx - size.width * 0.5) / scale;

  double _niceStep(double rawStep) {
    final exponent = (math.log(rawStep) / math.ln10).floor();
    final base = math.pow(10, exponent).toDouble();
    final frac = rawStep / base;
    if (frac <= 1.5) return base;
    if (frac <= 3.5) return 2 * base;
    if (frac <= 7.5) return 5 * base;
    return 10 * base;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 40 || size.height < 22) return;
    final xMin = _screenToWorldX(0, size);
    final xMax = _screenToWorldX(size.width, size);
    final yMax = centerY + (size.height * 0.5) / scale;
    final yMin = centerY - (size.height * 0.5) / scale;

    final gridStep = _niceStep(60.0 / scale);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.6;

    // Vertical grid & X labels
    final firstX = (xMin / gridStep).floor() * gridStep;
    for (var x = firstX; x <= xMax; x += gridStep) {
      final sx = _worldToScreenX(x, size);
      canvas.drawLine(Offset(sx, 0), Offset(sx, size.height), gridPaint);
      if (x.abs() > 1e-9) {
        final axisY = _worldToScreenY(0, size).clamp(4.0, size.height - 18.0);
        _drawLabel(canvas, _formatTick(x), Offset(sx + 2, axisY + 2));
      }
    }

    // Horizontal grid & Y labels
    final firstY = (yMin / gridStep).floor() * gridStep;
    for (var y = firstY; y <= yMax; y += gridStep) {
      final sy = _worldToScreenY(y, size);
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), gridPaint);
      if (y.abs() > 1e-9) {
        final axisX = _worldToScreenX(0, size).clamp(4.0, size.width - 36.0);
        _drawLabel(canvas, _formatTick(y), Offset(axisX + 4, sy - 12));
      }
    }

    // Axes
    final originX = _worldToScreenX(0, size);
    final originY = _worldToScreenY(0, size);
    if (originX >= 0 && originX <= size.width) {
      canvas.drawLine(
          Offset(originX, 0), Offset(originX, size.height), axisPaint);
    }
    if (originY >= 0 && originY <= size.height) {
      canvas.drawLine(
          Offset(0, originY), Offset(size.width, originY), axisPaint);
    }

    // Plot each compiled function (zero parsing inside paint!)
    final interceptDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final s in series) {
      final linePaint = Paint()
        ..color = s.color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;

      if (s.compiled.isImplicit) {
        _paintImplicitCurve(
          canvas,
          size,
          s.compiled,
          linePaint,
          xMin,
          xMax,
          yMin,
          yMax,
        );
        continue;
      }

      final path = Path();
      final intercepts = <double>[];
      var penDown = false;
      double? prevSy;
      double? prevWx;
      double? prevWy;
      const stepPx = 1.5;

      for (double sx = 0; sx <= size.width; sx += stepPx) {
        final wx = _screenToWorldX(sx, size);
        final wy = s.compiled.evaluate(wx);
        if (wy == null || wy.isNaN || wy.isInfinite) {
          penDown = false;
          prevSy = null;
          prevWx = null;
          prevWy = null;
          continue;
        }
        final sy = _worldToScreenY(wy, size);
        final isAsymptoteJump =
            prevSy != null && (sy - prevSy).abs() > size.height * 0.9;
        if (isAsymptoteJump) {
          penDown = false;
        } else if (prevWx != null && prevWy != null) {
          // Reuse already-evaluated samples to detect X-intercepts
          if ((prevWy < 0 && wy > 0) || (prevWy > 0 && wy < 0)) {
            final t = prevWy.abs() / (prevWy.abs() + wy.abs());
            final rootX = prevWx + t * (wx - prevWx);
            if (intercepts.every((e) => (e - rootX).abs() > 1e-2)) {
              intercepts.add(rootX);
            }
          } else if (wy.abs() < 1e-4 &&
              intercepts.every((e) => (e - wx).abs() > 1e-2)) {
            intercepts.add(wx);
          }
        }

        if (sy < -size.height * 2 || sy > size.height * 3) {
          penDown = false;
          prevSy = null;
          prevWx = wx;
          prevWy = wy;
          continue;
        }

        if (!penDown) {
          path.moveTo(sx, sy);
          penDown = true;
        } else {
          path.lineTo(sx, sy);
        }
        prevSy = sy;
        prevWx = wx;
        prevWy = wy;
      }
      canvas.drawPath(path, linePaint);

      // Highlight X-intercepts detected during path sampling
      final axisY = _worldToScreenY(0, size);
      if (axisY >= -10 && axisY <= size.height + 10) {
        for (final r in intercepts) {
          final rx = _worldToScreenX(r, size);
          canvas.drawCircle(Offset(rx, axisY), 4.5, interceptDotPaint);
          _drawLabel(
            canvas,
            '(${r.toStringAsFixed(2)}, 0)',
            Offset(rx + 4, axisY - 16),
          );
        }
      }
    }
  }

  /// Draws implicit equation `F(x, y) = 0` (hyperbola, circle, ellipse, etc.)
  /// via Marching Squares zero-contour interpolation (no parsing inside paint).
  void _paintImplicitCurve(
    Canvas canvas,
    Size size,
    CompiledFunction fn,
    Paint paint,
    double xMin,
    double xMax,
    double yMin,
    double yMax,
  ) {
    const cols = 72;
    const rows = 72;
    final dx = (xMax - xMin) / cols;
    final dy = (yMax - yMin) / rows;
    if (dx <= 0 || dy <= 0) return;

    // Sample grid of (cols + 1) x (rows + 1)
    final grid = List<List<double?>>.generate(
      rows + 1,
      (r) {
        final wy = yMin + r * dy;
        return List<double?>.generate(
          cols + 1,
          (c) => fn.evaluateXY(xMin + c * dx, wy),
        );
      },
    );

    Offset? interp(
      double x1,
      double y1,
      double v1,
      double x2,
      double y2,
      double v2,
    ) {
      // Strict sign classification (>= 0 vs < 0) avoids dropped/duplicate zero-vertex edges
      if ((v1 >= 0) == (v2 >= 0)) return null;
      final diff = v2 - v1;
      if (diff.abs() < 1e-12 || diff.abs() > 1e4) return null;
      final t = (-v1 / diff).clamp(0.0, 1.0);
      final wx = x1 + t * (x2 - x1);
      final wy = y1 + t * (y2 - y1);
      return Offset(_worldToScreenX(wx, size), _worldToScreenY(wy, size));
    }

    for (var r = 0; r < rows; r++) {
      final y0 = yMin + r * dy;
      final y1 = y0 + dy;
      for (var c = 0; c < cols; c++) {
        final v00 = grid[r][c];
        final v10 = grid[r][c + 1];
        final v11 = grid[r + 1][c + 1];
        final v01 = grid[r + 1][c];
        if (v00 == null || v10 == null || v11 == null || v01 == null) continue;

        final x0 = xMin + c * dx;
        final x1 = x0 + dx;

        final pts = <Offset>[];
        final eBottom = interp(x0, y0, v00, x1, y0, v10);
        final eRight = interp(x1, y0, v10, x1, y1, v11);
        final eTop = interp(x0, y1, v01, x1, y1, v11);
        final eLeft = interp(x0, y0, v00, x0, y1, v01);

        if (eBottom != null) pts.add(eBottom);
        if (eRight != null) pts.add(eRight);
        if (eTop != null) pts.add(eTop);
        if (eLeft != null) pts.add(eLeft);

        if (pts.length == 2) {
          canvas.drawLine(pts[0], pts[1], paint);
        } else if (pts.length == 4) {
          // Saddle disambiguation: when center matches v00 & v11, isolate v10 (0-1) & v01 (2-3)
          final center = fn.evaluateXY((x0 + x1) * 0.5, (y0 + y1) * 0.5);
          if (center != null && (center >= 0) == (v00 >= 0)) {
            canvas.drawLine(pts[0], pts[1], paint);
            canvas.drawLine(pts[2], pts[3], paint);
          } else {
            canvas.drawLine(pts[0], pts[3], paint);
            canvas.drawLine(pts[1], pts[2], paint);
          }
        }
      }
    }
  }

  String _formatTick(double v) {
    if ((v - v.roundToDouble()).abs() < 1e-6) return v.round().toString();
    return v.toStringAsFixed(1);
  }

  void _drawLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: labelColor, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _Graph2DPainter oldDelegate) {
    if (oldDelegate.centerX != centerX ||
        oldDelegate.centerY != centerY ||
        oldDelegate.scale != scale ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.axisColor != axisColor ||
        oldDelegate.labelColor != labelColor ||
        oldDelegate.series.length != series.length) {
      return true;
    }
    for (var i = 0; i < series.length; i++) {
      if (oldDelegate.series[i].expression != series[i].expression ||
          oldDelegate.series[i].color != series[i].color) {
        return true;
      }
    }
    return false;
  }
}
