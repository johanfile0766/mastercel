import 'package:flutter/material.dart';
import 'database/app_db.dart';
import 'features/accounting/accounting_screen.dart';
import 'features/basic/basic_calc_screen.dart';
import 'features/date_trip/date_trip_screen.dart';
import 'features/electronics/electronics_screen.dart';
import 'features/equation_solver/equation_solver_screen.dart';
import 'features/graphing/graphing_screen.dart';
import 'features/loan/loan_screen.dart';
import 'features/matrix/matrix_screen.dart';
import 'features/placeholder/mode_placeholder_screen.dart';
import 'features/programmer_unit/programmer_unit_screen.dart';
import 'features/scientific/scientific_screen.dart';
import 'features/split_bill/split_bill_screen.dart';
import 'features/tax_margin/tax_margin_screen.dart';
import 'features/trading_ev/trading_ev_screen.dart';
import 'features/unit_cost/unit_cost_screen.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/shared_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDb.instance.init();
  runApp(const OmniCalcOfflineApp());
}

enum _ModeGroup {
  core('คำนวณหลัก'),
  finance('การเงินและความคุ้มค่า'),
  engineering('วิศวกรรมและคณิตศาสตร์'),
  daily('เครื่องมือประจำวัน');

  final String label;
  const _ModeGroup(this.label);
}

class _CalcModeMeta {
  final String id;
  final String label;
  final IconData icon;
  final _ModeGroup group;
  final String phaseLabel;
  final String description;

  const _CalcModeMeta({
    required this.id,
    required this.label,
    required this.icon,
    required this.group,
    required this.phaseLabel,
    required this.description,
  });
}

const List<_CalcModeMeta> _allModes = [
  // Group A: Core Calculators (4)
  _CalcModeMeta(
    id: 'basic',
    label: 'เครื่องคิดเลขพื้นฐาน',
    icon: Icons.calculate,
    group: _ModeGroup.core,
    phaseLabel: 'Phase 2 (พร้อมใช้งาน)',
    description: 'คำนวณมาตรฐาน พร้อม History Tape แตะเพื่อนำผลลัพธ์กลับมาใช้',
  ),
  _CalcModeMeta(
    id: 'scientific',
    label: 'วิทยาศาสตร์',
    icon: Icons.science,
    group: _ModeGroup.core,
    phaseLabel: 'Phase 2 (พร้อมใช้งาน)',
    description: 'Casio 991 & Modern Dark, DEG/RAD/GRAD, ตรีโกณมิติ, log/ln, d/dx',
  ),
  _CalcModeMeta(
    id: 'graphing',
    label: 'กราฟ 2D',
    icon: Icons.show_chart,
    group: _ModeGroup.core,
    phaseLabel: 'Phase 3 (พร้อมใช้งาน)',
    description: 'พล็อตฟังก์ชัน f(x) และสมการโดยนัย F(x,y)=0 (วงกลม/ไฮเพอร์โบลา)',
  ),
  _CalcModeMeta(
    id: 'matrix',
    label: 'เมทริกซ์',
    icon: Icons.grid_4x4,
    group: _ModeGroup.core,
    phaseLabel: 'Phase 2 (พร้อมใช้งาน)',
    description: 'กำหนดขนาด m×n อิสระ: A±B, A×B, det, transpose, trace, inverse, LU',
  ),
  // Group B: Finance & Value (5)
  _CalcModeMeta(
    id: 'unit_cost',
    label: 'ต้นทุนต่อหน่วย & มูลค่า',
    icon: Icons.price_check,
    group: _ModeGroup.finance,
    phaseLabel: 'Phase 1 (พร้อมใช้งาน)',
    description: 'เปรียบเทียบราคาต่อหน่วยและต้นทุนต่อ 100 หน่วยมูลค่า',
  ),
  _CalcModeMeta(
    id: 'loan',
    label: 'สินเชื่อและโปะหนี้',
    icon: Icons.request_quote,
    group: _ModeGroup.finance,
    phaseLabel: 'Phase 3 (พร้อมใช้งาน)',
    description: 'แปลง Flat ↔ Effective Rate, ตารางผ่อน, กราฟเทียบโปะ vs ไม่โปะ',
  ),
  _CalcModeMeta(
    id: 'accounting',
    label: 'บัญชี (Decimal)',
    icon: Icons.account_balance_wallet,
    group: _ModeGroup.finance,
    phaseLabel: 'Phase 2 (พร้อมใช้งาน)',
    description: 'ทศนิยมคงที่ 2–4 ตำแหน่ง, GT, MU, M+/M-/MRC, TAX+/TAX-',
  ),
  _CalcModeMeta(
    id: 'tax_margin',
    label: 'ภาษีไทยและจุดคุ้มทุน',
    icon: Icons.receipt_long,
    group: _ModeGroup.finance,
    phaseLabel: 'Phase 3 (พร้อมใช้งาน)',
    description: 'VAT 7%, หัก ณ ที่จ่าย 1/2/3/5%, Markup vs Margin, ค่าธรรมเนียม',
  ),
  _CalcModeMeta(
    id: 'trading_ev',
    label: 'เทรด EV & DCA',
    icon: Icons.candlestick_chart,
    group: _ModeGroup.finance,
    phaseLabel: 'Phase 3 (พร้อมใช้งาน)',
    description: 'DCA เฉลี่ยหลายไม้, Break-even หลังค่าธรรมเนียม, EV และ R:R',
  ),
  // Group C: Engineering & Math (3)
  _CalcModeMeta(
    id: 'equation_solver',
    label: 'แก้สมการ & สถิติ',
    icon: Icons.functions,
    group: _ModeGroup.engineering,
    phaseLabel: 'Phase 1 (พร้อมใช้งาน)',
    description: 'พหุนามดีกรี 1–3, ระบบสมการ 2×2/3×3, สถิติ & Regression',
  ),
  _CalcModeMeta(
    id: 'electronics',
    label: 'อิเล็กทรอนิกส์ & เมคา',
    icon: Icons.electrical_services,
    group: _ModeGroup.engineering,
    phaseLabel: 'Phase 4 (พร้อมใช้งาน)',
    description: 'กฎโอห์ม, ตัวแบ่งแรงดัน, RC, แบตเตอรี่, อัตราทดเกียร์, ขนาดสายไฟ',
  ),
  _CalcModeMeta(
    id: 'programmer_unit',
    label: 'โปรแกรมเมอร์ & หน่วย',
    icon: Icons.memory,
    group: _ModeGroup.engineering,
    phaseLabel: 'Phase 4 (พร้อมใช้งาน)',
    description: 'BIN/OCT/DEC/HEX, Bitwise, Two\'s Complement, ADC Map',
  ),
  // Group D: Daily Utilities (2)
  _CalcModeMeta(
    id: 'split_bill',
    label: 'หารบิลและเคลียร์หนี้',
    icon: Icons.groups,
    group: _ModeGroup.daily,
    phaseLabel: 'Phase 4 (พร้อมใช้งาน)',
    description: 'แบ่งรายการอาหาร VAT/SC/ค่าส่ง พร้อมอัลกอริทึมโอนเงินน้อยสุด',
  ),
  _CalcModeMeta(
    id: 'date_trip',
    label: 'วันที่และค่าน้ำมันทริป',
    icon: Icons.calendar_month,
    group: _ModeGroup.daily,
    phaseLabel: 'Phase 4 (พร้อมใช้งาน)',
    description: 'นับวัน/สัปดาห์, บวกลบวันประกัน, คำนวณค่าน้ำมันต่อ กม. และต่อทริป',
  ),
];

class OmniCalcOfflineApp extends StatefulWidget {
  const OmniCalcOfflineApp({super.key});

  @override
  State<OmniCalcOfflineApp> createState() => _OmniCalcOfflineAppState();
}

class _OmniCalcOfflineAppState extends State<OmniCalcOfflineApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  String _accentKey = 'teal';
  double _fontScale = 1.0;
  String _startupModeId = 'basic';

  @override
  void initState() {
    super.initState();
    AppDb.instance.revision.addListener(_loadSettings);
    _loadSettings();
  }

  @override
  void dispose() {
    AppDb.instance.revision.removeListener(_loadSettings);
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final savedTheme = await AppDb.instance.getPreset('theme_mode');
    final savedAccent = await AppDb.instance.getPreset('accent_color');
    final savedFont = await AppDb.instance.getPreset('font_scale');
    final savedStartup = await AppDb.instance.getPreset('startup_mode');
    if (!mounted) return;
    setState(() {
      if (savedTheme == 'light') {
        _themeMode = ThemeMode.light;
      } else if (savedTheme == 'system') {
        _themeMode = ThemeMode.system;
      } else if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      }
      if (savedAccent != null && savedAccent.isNotEmpty) {
        _accentKey = savedAccent;
      }
      final parsedFont = double.tryParse(savedFont ?? '');
      if (parsedFont != null && parsedFont >= 0.9 && parsedFont <= 1.4) {
        _fontScale = parsedFont;
      }
      if (savedStartup != null &&
          _allModes.any((m) => m.id == savedStartup)) {
        _startupModeId = savedStartup;
      }
    });
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final str = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await AppDb.instance.savePreset('theme_mode', str);
  }

  Future<void> _setAccentKey(String key) async {
    setState(() => _accentKey = key);
    await AppDb.instance.savePreset('accent_color', key);
  }

  Future<void> _setFontScale(double scale) async {
    setState(() => _fontScale = scale);
    await AppDb.instance.savePreset('font_scale', scale.toString());
  }

  Future<void> _setStartupMode(String modeId) async {
    setState(() => _startupModeId = modeId);
    await AppDb.instance.savePreset('startup_mode', modeId);
  }

  @override
  Widget build(BuildContext context) {
    final seed = accentColorFromKey(_accentKey);
    return MaterialApp(
      title: 'OmniCalc Offline',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(_fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: _HomeShell(
        themeMode: _themeMode,
        accentKey: _accentKey,
        fontScale: _fontScale,
        startupModeId: _startupModeId,
        onThemeModeChanged: _setThemeMode,
        onAccentChanged: _setAccentKey,
        onFontScaleChanged: _setFontScale,
        onStartupModeChanged: _setStartupMode,
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  final ThemeMode themeMode;
  final String accentKey;
  final double fontScale;
  final String startupModeId;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onAccentChanged;
  final ValueChanged<double> onFontScaleChanged;
  final ValueChanged<String> onStartupModeChanged;

  const _HomeShell({
    required this.themeMode,
    required this.accentKey,
    required this.fontScale,
    required this.startupModeId,
    required this.onThemeModeChanged,
    required this.onAccentChanged,
    required this.onFontScaleChanged,
    required this.onStartupModeChanged,
  });

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _selectedIndex = 0; // Start on Basic Calculator by default
  bool _appliedStartupMode = false;
  String _globalMemory = '0';
  String? _pendingGraphExpression;

  @override
  void initState() {
    super.initState();
    _loadInitialStartupAndMemory();
  }

  Future<void> _loadInitialStartupAndMemory() async {
    final savedStartup = await AppDb.instance.getPreset('startup_mode');
    final savedMem = await AppDb.instance.getPreset('global_memory');
    if (!mounted) return;
    setState(() {
      if (!_appliedStartupMode && savedStartup != null) {
        final idx = _allModes.indexWhere((m) => m.id == savedStartup);
        if (idx >= 0) _selectedIndex = idx;
        _appliedStartupMode = true;
      }
      if (savedMem != null && savedMem.isNotEmpty) {
        _globalMemory = savedMem;
      }
    });
  }

  void _setMemory(String value) {
    setState(() => _globalMemory = value);
    AppDb.instance.savePreset('global_memory', value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('บันทึกค่า M = $value แล้ว'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SettingsSheet(
        themeMode: widget.themeMode,
        accentKey: widget.accentKey,
        fontScale: widget.fontScale,
        startupModeId: widget.startupModeId,
        modeOptions: _allModes
            .map((m) => ModeOption(id: m.id, label: m.label))
            .toList(growable: false),
        memoryValue: _globalMemory,
        onThemeModeChanged: widget.onThemeModeChanged,
        onAccentChanged: widget.onAccentChanged,
        onFontScaleChanged: widget.onFontScaleChanged,
        onStartupModeChanged: widget.onStartupModeChanged,
        onMemoryChanged: _setMemory,
      ),
    );
  }

  void _openInGraphing(String expression) {
    final graphingIdx = _allModes.indexWhere((m) => m.id == 'graphing');
    setState(() {
      _pendingGraphExpression = expression;
      if (graphingIdx >= 0) _selectedIndex = graphingIdx;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('ส่งสมการ "$expression" ไปโหมดกราฟ 2D แล้ว'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<Widget> _buildPages() {
    return List.generate(_allModes.length, (i) {
      final mode = _allModes[i];
      if (mode.id == 'basic') {
        return BasicCalcScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'accounting') {
        return AccountingScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'scientific') {
        return ScientificScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'graphing') {
        return GraphingScreen(
          incomingExpression: _pendingGraphExpression,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'matrix') {
        return MatrixScreen(
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'unit_cost') {
        return UnitCostScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'loan') {
        return LoanScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'tax_margin') {
        return TaxMarginScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'trading_ev') {
        return TradingEvScreen(
          memoryValue: _globalMemory,
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'equation_solver') {
        return EquationSolverScreen(
          onSendToMemory: _setMemory,
          onOpenInGraphing: _openInGraphing,
        );
      }
      if (mode.id == 'electronics') {
        return ElectronicsScreen(
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'programmer_unit') {
        return ProgrammerUnitScreen(
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'split_bill') {
        return SplitBillScreen(
          onSendToMemory: _setMemory,
        );
      }
      if (mode.id == 'date_trip') {
        return DateTripScreen(
          onSendToMemory: _setMemory,
        );
      }
      return ModePlaceholderScreen(
        title: mode.label,
        phaseLabel: mode.phaseLabel,
        description: mode.description,
        icon: mode.icon,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentMode = _allModes[_selectedIndex];
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: Text(currentMode.label),
        actions: [
          MemoryChip(
            value: _globalMemory,
            onClear: _globalMemory == '0' ? null : () => _setMemory('0'),
          ),
          IconButton(
            tooltip: 'การตั้งค่า',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      drawer: isWide ? null : _buildDrawer(context),
      body: Row(
        children: [
          if (isWide) _buildRail(),
          if (isWide) const VerticalDivider(width: 1),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _buildPages(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRail() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final mode in _allModes)
                  NavigationRailDestination(
                    icon: Icon(mode.icon),
                    label: Text(
                      mode.label.length > 10
                          ? '${mode.label.substring(0, 10)}…'
                          : mode.label,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final children = <Widget>[
      const DrawerHeader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.calculate_outlined, size: 40),
            SizedBox(height: 8),
            Text('OmniCalc Offline',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('100% ออฟไลน์ • 14 โหมด'),
          ],
        ),
      ),
    ];

    for (final group in _ModeGroup.values) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            group.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ),
      );
      for (var i = 0; i < _allModes.length; i++) {
        final mode = _allModes[i];
        if (mode.group != group) continue;
        children.add(
          ListTile(
            leading: Icon(mode.icon),
            title: Text(mode.label),
            selected: i == _selectedIndex,
            onTap: () {
              setState(() => _selectedIndex = i);
              Navigator.pop(context);
            },
          ),
        );
      }
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: children,
      ),
    );
  }
}
