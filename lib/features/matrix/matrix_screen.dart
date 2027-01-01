import 'package:equations/equations.dart';
import 'package:flutter/material.dart';
import '../../engines/matrix_engine.dart';

class MatrixScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;

  const MatrixScreen({
    super.key,
    required this.onSendToMemory,
  });

  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen> {
  static const int _maxDim = 10;

  int _rowsA = 2;
  int _colsA = 2;
  int _rowsB = 2;
  int _colsB = 2;

  late List<List<TextEditingController>> _aCtrls;
  late List<List<TextEditingController>> _bCtrls;
  late List<TextEditingController> _vecBCtrls;

  String _output = '';
  String? _scalarMemoryCandidate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _aCtrls = List.generate(
      _maxDim,
      (r) => List.generate(
        _maxDim,
        (c) => TextEditingController(text: r == c ? '1' : '0'),
      ),
    );
    _bCtrls = List.generate(
      _maxDim,
      (r) => List.generate(
        _maxDim,
        (c) => TextEditingController(text: r == c ? '2' : '0'),
      ),
    );
    _vecBCtrls = List.generate(_maxDim, (_) => TextEditingController(text: '1'));
  }

  @override
  void dispose() {
    for (final row in _aCtrls) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final row in _bCtrls) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final c in _vecBCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  RealMatrix _readMatrix(
    List<List<TextEditingController>> ctrls,
    int rows,
    int cols,
    String name,
  ) {
    final data = <List<double>>[];
    for (var r = 0; r < rows; r++) {
      final row = <double>[];
      for (var c = 0; c < cols; c++) {
        final v = double.tryParse(ctrls[r][c].text.trim().replaceAll(',', ''));
        if (v == null || !v.isFinite) {
          throw ArgumentError('ค่าใน $name[${r + 1},${c + 1}] ไม่ถูกต้อง');
        }
        row.add(v);
      }
      data.add(row);
    }
    return MatrixEngine.fromList(data);
  }

  void _run(void Function() action) {
    setState(() {
      _error = null;
      _output = '';
      _scalarMemoryCandidate = null;
    });
    try {
      action();
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    } catch (e) {
      setState(() => _error = 'เกิดข้อผิดพลาดในการคำนวณเมทริกซ์: $e');
    }
  }

  Widget _dimControl({
    required String label,
    required int rows,
    required int cols,
    required ValueChanged<int> onRowsChanged,
    required ValueChanged<int> onColsChanged,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$label ($rows×$cols)',
            style: Theme.of(context).textTheme.titleSmall),
        _stepper('แถว', rows, onRowsChanged),
        const Text('×'),
        _stepper('หลัก', cols, onColsChanged),
      ],
    );
  }

  Widget _stepper(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label:', style: const TextStyle(fontSize: 12)),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline, size: 18),
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
        ),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline, size: 18),
          onPressed: value < _maxDim ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }

  Widget _buildGrid(
    List<List<TextEditingController>> ctrls,
    int rows,
    int cols,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var r = 0; r < rows; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  for (var c = 0; c < cols; c++)
                    SizedBox(
                      width: 64,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: TextField(
                          controller: ctrls[r][c],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dimControl(
                  label: 'เมทริกซ์ A',
                  rows: _rowsA,
                  cols: _colsA,
                  onRowsChanged: (v) => setState(() => _rowsA = v),
                  onColsChanged: (v) => setState(() => _colsA = v),
                ),
                const SizedBox(height: 6),
                _buildGrid(_aCtrls, _rowsA, _colsA),
                const Divider(height: 20),
                _dimControl(
                  label: 'เมทริกซ์ B',
                  rows: _rowsB,
                  cols: _colsB,
                  onRowsChanged: (v) => setState(() => _rowsB = v),
                  onColsChanged: (v) => setState(() => _colsB = v),
                ),
                const SizedBox(height: 6),
                _buildGrid(_bCtrls, _rowsB, _colsB),
                const Divider(height: 20),
                Text('เวกเตอร์ b (สำหรับแก้ Ax = b เมื่อ A เป็นจัตุรัส $_rowsA×$_rowsA)',
                    style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var r = 0; r < _rowsA; r++)
                        SizedBox(
                          width: 68,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: TextField(
                              controller: _vecBCtrls[r],
                              textAlign: TextAlign.center,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                                signed: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'b${r + 1}',
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: () => _run(() {
                final res = MatrixEngine.add(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                  _readMatrix(_bCtrls, _rowsB, _colsB, 'B'),
                );
                setState(() => _output = MatrixEngine.formatMatrix(res));
              }),
              child: const Text('A + B'),
            ),
            FilledButton.tonal(
              onPressed: () => _run(() {
                final res = MatrixEngine.subtract(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                  _readMatrix(_bCtrls, _rowsB, _colsB, 'B'),
                );
                setState(() => _output = MatrixEngine.formatMatrix(res));
              }),
              child: const Text('A − B'),
            ),
            FilledButton.tonal(
              onPressed: () => _run(() {
                final res = MatrixEngine.multiply(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                  _readMatrix(_bCtrls, _rowsB, _colsB, 'B'),
                );
                setState(() => _output = MatrixEngine.formatMatrix(res));
              }),
              child: const Text('A × B'),
            ),
            FilledButton(
              onPressed: () => _run(() {
                final d = MatrixEngine.determinant(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                final text = d.toStringAsFixed(3);
                setState(() {
                  _output = 'det(A) = $text';
                  _scalarMemoryCandidate = text;
                });
              }),
              child: const Text('det(A)'),
            ),
            FilledButton(
              onPressed: () => _run(() {
                final t = MatrixEngine.trace(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                final text = t.toStringAsFixed(3);
                setState(() {
                  _output = 'trace(A) = $text';
                  _scalarMemoryCandidate = text;
                });
              }),
              child: const Text('trace(A)'),
            ),
            FilledButton.tonal(
              onPressed: () => _run(() {
                final res = MatrixEngine.transpose(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                setState(() => _output = MatrixEngine.formatMatrix(res));
              }),
              child: const Text('Aᵀ'),
            ),
            FilledButton(
              onPressed: () => _run(() {
                final res = MatrixEngine.inverse(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                setState(() => _output = MatrixEngine.formatMatrix(res));
              }),
              child: const Text('A⁻¹'),
            ),
            FilledButton.tonal(
              onPressed: () => _run(() {
                final lu = MatrixEngine.luDecomposition(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                setState(() {
                  _output = 'L:\n${MatrixEngine.formatMatrix(lu[0])}\n\n'
                      'U:\n${MatrixEngine.formatMatrix(lu[1])}';
                });
              }),
              child: const Text('LU(A)'),
            ),
            FilledButton.tonal(
              onPressed: () => _run(() {
                final eigs = MatrixEngine.eigenvalues(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                );
                final text = eigs
                    .map((e) {
                      if (e.imaginary.abs() < 1e-9) {
                        return e.real.toStringAsFixed(3);
                      }
                      final sign = e.imaginary < 0 ? '-' : '+';
                      return '${e.real.toStringAsFixed(3)} $sign ${e.imaginary.abs().toStringAsFixed(3)}i';
                    })
                    .join(', ');
                setState(() => _output = 'Eigenvalues(A):\n$text');
              }),
              child: const Text('Eigenvalues'),
            ),
            FilledButton(
              onPressed: () => _run(() {
                final vecB = <double>[];
                for (var i = 0; i < _rowsA; i++) {
                  final v = double.tryParse(
                      _vecBCtrls[i].text.trim().replaceAll(',', ''));
                  if (v == null || !v.isFinite) {
                    throw ArgumentError('ค่าใน b[${i + 1}] ไม่ถูกต้อง');
                  }
                  vecB.add(v);
                }
                final sol = MatrixEngine.solveLinearSystem(
                  _readMatrix(_aCtrls, _rowsA, _colsA, 'A'),
                  vecB,
                );
                final lines = List.generate(
                  sol.length,
                  (i) => 'x${i + 1} = ${sol[i].toStringAsFixed(3)}',
                ).join('\n');
                setState(() => _output = 'คำตอบ Ax = b:\n$lines');
              }),
              child: const Text('แก้ Ax = b'),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        if (_output.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ผลลัพธ์', style: theme.textTheme.titleMedium),
                      if (_scalarMemoryCandidate != null)
                        TextButton.icon(
                          onPressed: () =>
                              widget.onSendToMemory(_scalarMemoryCandidate!),
                          icon: const Icon(Icons.memory, size: 16),
                          label: const Text('ส่งไป M'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SelectableText(
                      _output,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
