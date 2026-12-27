import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:kids_learning_app/core/database/database_helper.dart' as db_helper;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ChildReportView extends StatefulWidget {
  final bool isUrdu;
  final String activeName;
  final String activeAge;
  final String activeClass;
  final int? activeChildId;
  final VoidCallback? onBackToHome;

  const ChildReportView({
    super.key,
    required this.isUrdu,
    required this.activeName,
    required this.activeAge,
    required this.activeClass,
    this.activeChildId,
    this.onBackToHome,
  });

  @override
  State<ChildReportView> createState() => _ChildReportViewState();
}

class _ChildReportViewState extends State<ChildReportView>
    with WidgetsBindingObserver {
  Future<db_helper.ChildReportData>? _reportFuture;
  db_helper.ChildReportData? _latestReportData;
  int? _allTimeStars;
  int? _resolvedChildId;
  late String _todayDate;
  late String _selectedDate;
  List<String> _pastDates = <String>[];
  bool _isLoadingReport = true;
  bool _isExportingPdf = false;
  bool _didInitialDependenciesRun = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _todayDate = db_helper.DatabaseHelper.todayDateKey();
    _selectedDate = _todayDate;
    _pastDates = <String>[];
    _reportFuture = _fetchReportForCurrentChild(_selectedDate);
    _loadReport();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitialDependenciesRun) {
      _didInitialDependenciesRun = true;
      return;
    }
    if (mounted) {
      _loadReport(targetDate: _selectedDate);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _todayDate = db_helper.DatabaseHelper.todayDateKey();
      _loadReport(targetDate: _selectedDate);
    }
  }

  @override
  void didUpdateWidget(covariant ChildReportView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeChildId != widget.activeChildId ||
        oldWidget.activeName != widget.activeName ||
        oldWidget.activeAge != widget.activeAge ||
        oldWidget.activeClass != widget.activeClass) {
      _todayDate = db_helper.DatabaseHelper.todayDateKey();
      _selectedDate = _todayDate;
      _loadReport(targetDate: _todayDate);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<int> _resolveChildId() async {
    return db_helper.DatabaseHelper.instance
        .resolveTargetChildId(widget.activeChildId);
  }

  Future<db_helper.ChildReportData> _fetchReportForCurrentChild(
    String targetDate,
  ) async {
    final childId = await _resolveChildId();
    return db_helper.DatabaseHelper.instance.getReportForChild(
      childId,
      date: targetDate,
    );
  }

  Future<void> _loadReport({String? targetDate}) async {
    final currentToday = db_helper.DatabaseHelper.todayDateKey();
    final activeDate = (targetDate != null && targetDate.trim().isNotEmpty)
        ? targetDate.trim()
        : (_selectedDate.isNotEmpty ? _selectedDate : currentToday);

    if (mounted) {
      setState(() {
        _todayDate = currentToday;
        _selectedDate = activeDate;
        _isLoadingReport = true;
      });
    }

    int childId = 1;
    try {
      childId = await _resolveChildId();
    } catch (_) {
      childId = widget.activeChildId ?? 1;
    }

    List<String> allDates = <String>[currentToday];
    try {
      final fetched = await db_helper.DatabaseHelper.instance
          .getAvailableProgressDates(childId);
      allDates = <String>{currentToday, activeDate, ...fetched}.toList();
    } catch (_) {
      allDates = <String>{currentToday, activeDate}.toList();
    }

    allDates.sort((a, b) => b.compareTo(a));
    final pastOnly = allDates.where((d) => d != currentToday).toList();

    final future = db_helper.DatabaseHelper.instance.getReportForChild(
      childId,
      date: activeDate,
    );

    db_helper.ChildReportData? resolvedData;
    int? resolvedAllTimeStars;
    try {
      resolvedData = await future;
      final allTimeReport = await db_helper.DatabaseHelper.instance
          .getReportForChild(childId);
      resolvedAllTimeStars = allTimeReport.totalStars;
    } catch (_) {
      resolvedData = null;
    }

    if (!mounted) return;
    setState(() {
      _resolvedChildId = childId;
      _todayDate = currentToday;
      _pastDates = pastOnly;
      _reportFuture = future;
      if (resolvedData != null) {
        _latestReportData = resolvedData;
      }
      if (resolvedAllTimeStars != null) {
        _allTimeStars = resolvedAllTimeStars;
      }
      _isLoadingReport = false;
    });
  }

  void _handleBackPress() {
    if (widget.onBackToHome != null) {
      widget.onBackToHome!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  String _escapePdfText(String input) {
    final sanitized = input
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '-')
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
    return sanitized;
  }

  Uint8List _buildReportPdfBytes({
    required int childId,
    required String childName,
    required String age,
    required String className,
    required String reportDate,
    required db_helper.ChildReportData report,
  }) {
    final subjects = <MapEntry<String, String>>[
      const MapEntry('english', 'English (Phonics, ABCs & Vocabulary)'),
      const MapEntry('urdu', 'Urdu Haroof (Haroof-e-Tahaji & Sounds)'),
      const MapEntry('math', 'Counting (Numbers & Counting)'),
      const MapEntry('body_parts', 'Body Parts (Identifying Body Parts)'),
      const MapEntry('shapes_and_colors', 'Shapes and Colors (Recognition)'),
      const MapEntry('islamic', 'Islamic Learning (Duas, Manners & Basics)'),
      const MapEntry('moral_stories', 'Moral Stories (Stories with Moral Lessons)'),
    ];

    final effectiveStars = _allTimeStars ?? report.totalStars;

    final lines = <String>[
      'WONDERKIDS DAILY LEARNING REPORT',
      'Report Date: $reportDate',
      'Generated: ${DateTime.now().toIso8601String().split(".").first}',
      '------------------------------------------------------------',
      'Child Name : $childName (ID: $childId)',
      'Age & Class: Ages $age | $className',
      'Milestone  : ${report.overallMilestonePercent}% (${report.modulesCleared}/${report.totalModules} Modules Cleared)',
      'Stars Won  : $effectiveStars | Badges: ${report.badgesWon} | Time: ${report.totalMinutes}m',
      '------------------------------------------------------------',
      'SUBJECT MASTERY BREAKDOWN ($reportDate):',
    ];

    for (final entry in subjects) {
      final summary = report.bySubject[entry.key];
      final pct = summary?.completionPercent ?? 0;
      final stars = summary?.totalStars ?? 0;
      final done = summary?.completedLessons ?? 0;
      final total = summary?.totalLessons ?? 1;
      lines.add(
        '${entry.value}: $pct% ($done/$total lessons, $stars stars)',
      );
    }

    final streamBuffer = StringBuffer()
      ..writeln('BT')
      ..writeln('/F1 11 Tf')
      ..writeln('45 755 Td')
      ..writeln('16 TL');

    for (int i = 0; i < lines.length; i++) {
      final safeLine = _escapePdfText(lines[i]);
      if (i == 0) {
        streamBuffer.writeln('/F1 15 Tf ($safeLine) Tj /F1 11 Tf');
      } else {
        streamBuffer.writeln('T* ($safeLine) Tj');
      }
    }
    streamBuffer.writeln('ET');

    final contentStream = streamBuffer.toString();
    final objects = <String>[
      '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj',
      '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj',
      '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >> endobj',
      '4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj',
      '5 0 obj << /Length ${contentStream.length} >> stream\n$contentStream\nendstream endobj',
    ];

    final pdfBuffer = StringBuffer()..writeln('%PDF-1.4');
    final offsets = <int>[0];

    for (final obj in objects) {
      offsets.add(pdfBuffer.length);
      pdfBuffer.writeln(obj);
    }

    final xrefStart = pdfBuffer.length;
    pdfBuffer.writeln('xref');
    pdfBuffer.writeln('0 ${objects.length + 1}');
    pdfBuffer.writeln('0000000000 65535 f ');
    for (int i = 1; i < offsets.length; i++) {
      final padded = offsets[i].toString().padLeft(10, '0');
      pdfBuffer.writeln('$padded 00000 n ');
    }
    pdfBuffer.writeln('trailer << /Size ${objects.length + 1} /Root 1 0 R >>');
    pdfBuffer.writeln('startxref');
    pdfBuffer.writeln('$xrefStart');
    pdfBuffer.write('%%EOF');

    return Uint8List.fromList(pdfBuffer.toString().codeUnits);
  }

  Future<void> _downloadPdfReport(db_helper.ChildReportData? currentReport) async {
    if (_isExportingPdf) return;
    setState(() {
      _isExportingPdf = true;
    });

    try {
      final childId = await _resolveChildId();
      final reportData = currentReport ??
          _latestReportData ??
          await db_helper.DatabaseHelper.instance.getReportForChild(
            childId,
            date: _selectedDate,
          );

      Directory targetDir;
      try {
        targetDir = await getApplicationDocumentsDirectory();
      } catch (_) {
        targetDir = await getTemporaryDirectory();
      }

      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final cleanName = widget.activeName
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final safeName = cleanName.isEmpty ? 'child' : cleanName;
      final safeDate = _selectedDate.replaceAll(RegExp(r'[^0-9-]'), '');
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = p.join(
        targetDir.path,
        'wonderkids_report_${safeName}_${childId}_${safeDate}_$stamp.pdf',
      );

      final pdfBytes = _buildReportPdfBytes(
        childId: childId,
        childName: widget.activeName,
        age: widget.activeAge,
        className: widget.activeClass,
        reportDate: _selectedDate,
        report: reportData,
      );

      final file = File(filePath);
      await file.writeAsBytes(pdfBytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isUrdu
                ? 'پی ڈی ایف محفوظ ہو گئی: ${p.basename(filePath)}'
                : 'PDF saved to Documents: ${p.basename(filePath)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF006D39),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isUrdu
                ? 'پی ڈی ایف بنانے میں مسئلہ آیا: $e'
                : 'Failed to export PDF: $e',
          ),
          backgroundColor: const Color(0xFFBA1A1A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExportingPdf = false;
        });
      }
    }
  }

  db_helper.SubjectMasterySummary? _findSubjectSummary(
    Map<String, db_helper.SubjectMasterySummary> bySubject,
    List<String> keys,
  ) {
    for (final k in keys) {
      final item = bySubject[k];
      if (item != null) return item;
    }
    return null;
  }

  Widget _buildTopHeaderBar() {
    final dropdownValue =
        _pastDates.contains(_selectedDate) ? _selectedDate : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: _handleBackPress,
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                Icons.arrow_back,
                color: Color(0xFF1B1C19),
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'WonderKids',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF006689),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.isUrdu ? 'پروگریس رپورٹ' : 'Progress Report',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => _loadReport(targetDate: _todayDate),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _selectedDate == _todayDate
                        ? const Color(0xFF006689)
                        : const Color(0xFFEAE8E2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    widget.isUrdu ? 'آج: $_todayDate' : 'Today: $_todayDate',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _selectedDate == _todayDate
                          ? Colors.white
                          : const Color(0xFF1B1C19),
                    ),
                  ),
                ),
              ),
              if (_pastDates.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  height: 30,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFD5D2CA)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: dropdownValue,
                      hint: Text(
                        widget.isUrdu ? 'پچھلی تاریخیں' : 'Past Dates',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3E484F),
                        ),
                      ),
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        size: 18,
                        color: Color(0xFF006689),
                      ),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B1C19),
                      ),
                      items: _pastDates.map((d) {
                        return DropdownMenuItem<String>(
                          value: d,
                          child: Text(d),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null && value.isNotEmpty) {
                          _loadReport(targetDate: value);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectCard(
    String emoji,
    String title,
    String subtitle,
    double progressValue,
    String percentText,
    Color badgeBgColor,
    Color progressColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B1C19),
                        ),
                      ),
                    ),
                    Text(
                      percentText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: progressColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF3E484F),
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progressValue.clamp(0.0, 1.0),
                    backgroundColor: const Color(0xFFEAE8E2),
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    minHeight: 8,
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
    return Material(
      color: const Color(0xFFFBF9F3),
      child: FutureBuilder<db_helper.ChildReportData>(
        key: ValueKey(
          'report_future_${_resolvedChildId ?? widget.activeChildId ?? 1}_$_selectedDate',
        ),
        future: _reportFuture,
        builder: (context, snapshot) {
          final db_helper.ChildReportData? report =
              snapshot.data ?? _latestReportData;

          final int milestonePercent = report?.overallMilestonePercent ?? 0;
          final double milestoneValue = report?.overallMilestoneFraction ?? 0.0;
          final int modulesCleared = report?.modulesCleared ?? 0;
          final int totalModules = report?.totalModules ?? 22;
          final int starsEarned = _allTimeStars ?? report?.totalStars ?? 0;
          final int badgesWon = starsEarned ~/ 10;
          final int totalMinutes = report?.totalMinutes ?? 0;
          final Map<String, db_helper.SubjectMasterySummary> bySubject =
              report?.bySubject ?? const {};

          double subjectFraction(List<String> keys) =>
              _findSubjectSummary(bySubject, keys)?.completionFraction ?? 0.0;

          String subjectPercentText(List<String> keys) =>
              '${_findSubjectSummary(bySubject, keys)?.completionPercent ?? 0}%';

          final bool isWaiting = _isLoadingReport ||
              snapshot.connectionState == ConnectionState.waiting;

          final String journeyLabel = isWaiting
              ? (widget.isUrdu ? 'لوڈ ہو رہا ہے...' : 'Loading...')
              : (starsEarned > 0 || modulesCleared > 0
                  ? (widget.isUrdu ? 'جاری سفر' : 'Active Journey')
                  : (widget.isUrdu ? 'نیا سفر' : 'New Journey'));

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopHeaderBar(),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 24,
                            backgroundColor: Color(0xFFC2E8FF),
                            child:
                                Icon(Icons.insights, color: Color(0xFF006689)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.activeName} ${widget.isUrdu ? 'کی کارکردگی کی رپورٹ' : 'Learning Report'}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                                Text(
                                  '${widget.isUrdu ? 'عمر' : 'Ages'} ${widget.activeAge} • ${widget.activeClass} • $_selectedDate',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _loadReport(targetDate: _selectedDate),
                            tooltip: widget.isUrdu ? 'تازہ کریں' : 'Refresh',
                            icon: const Icon(
                              Icons.refresh,
                              color: Color(0xFF006689),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F3EE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  widget.isUrdu
                                      ? 'نصاب میں پیش رفت'
                                      : 'Curriculum Milestone',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF006D39),
                                  ),
                                ),
                                Text(
                                  '$milestonePercent%',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF006D39),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: milestoneValue,
                                backgroundColor: const Color(0xFFEAE8E2),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF24BC6B),
                                ),
                                minHeight: 10,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  modulesCleared > 0
                                      ? (widget.isUrdu
                                          ? 'بہترین پیش رفت!'
                                          : 'Great Progress!')
                                      : (widget.isUrdu
                                          ? 'سیکھنا شروع کریں!'
                                          : 'Ready to Start Learning!'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
                                Text(
                                  widget.isUrdu
                                      ? '$modulesCleared / $totalModules ماڈیولز مکمل'
                                      : '$modulesCleared / $totalModules Modules Cleared',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFDDB6).withOpacity(0.5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Color(0xFF845400),
                                    size: 18,
                                  ),
                                  Text(
                                    '$starsEarned',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2A1800),
                                    ),
                                  ),
                                  Text(
                                    widget.isUrdu
                                        ? 'ستارے جیتے'
                                        : 'Stars Earned',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF845400),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF73FDA3).withOpacity(0.3),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.military_tech,
                                    color: Color(0xFF006D39),
                                    size: 18,
                                  ),
                                  Text(
                                    '$badgesWon',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF00210D),
                                    ),
                                  ),
                                  Text(
                                    widget.isUrdu ? 'بیجز ملے' : 'Badges Won',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF006D39),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFC2E8FF).withOpacity(0.5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.timer,
                                    color: Color(0xFF006689),
                                    size: 18,
                                  ),
                                  Text(
                                    '${totalMinutes}m',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF001E2C),
                                    ),
                                  ),
                                  Text(
                                    widget.isUrdu ? 'حد: 45m' : 'Cap: 45m',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF006689),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isUrdu
                          ? 'مضامین پر مہارت (7 ماڈیولز)'
                          : 'Subject Mastery (7 Modules)',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B1C19),
                      ),
                    ),
                    Text(
                      journeyLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF3E484F),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildSubjectCard(
                  '🔤',
                  widget.isUrdu ? 'انگریزی' : 'English',
                  widget.isUrdu
                      ? 'حروف، فونکس اور الفاظ'
                      : 'Phonics, ABCs & Vocabulary',
                  subjectFraction(['english', 'english_abc']),
                  subjectPercentText(['english', 'english_abc']),
                  const Color(0xFFC2E8FF),
                  const Color(0xFF2BB0E6),
                ),
                _buildSubjectCard(
                  '🌙',
                  widget.isUrdu ? 'اردو حروف' : 'Urdu Haroof',
                  widget.isUrdu
                      ? 'الف، ب، پ اور حروف تہجی'
                      : 'Haroof-e-Tahaji & Sounds',
                  subjectFraction(['urdu', 'urdu_haroof']),
                  subjectPercentText(['urdu', 'urdu_haroof']),
                  const Color(0xFF73FDA3),
                  const Color(0xFF24BC6B),
                ),
                _buildSubjectCard(
                  '🔢',
                  widget.isUrdu ? 'گنتی' : 'Counting',
                  widget.isUrdu ? 'اعداد اور گنتی' : 'Numbers & Counting',
                  subjectFraction(['math', 'maths', 'counting']),
                  subjectPercentText(['math', 'maths', 'counting']),
                  const Color(0xFFFFDDB6),
                  const Color(0xFFFFAA1D),
                ),
                _buildSubjectCard(
                  '🧍',
                  widget.isUrdu ? 'جسم کے حصے' : 'Body Parts',
                  widget.isUrdu
                      ? 'جسم کے اعضاء کی پہچان'
                      : 'Identifying Body Parts',
                  subjectFraction(['body_parts']),
                  subjectPercentText(['body_parts']),
                  const Color(0xFFFFDAD6),
                  const Color(0xFFBA1A1A),
                ),
                _buildSubjectCard(
                  '🎨',
                  widget.isUrdu ? 'اشکال اور رنگ' : 'Shapes and Colors',
                  widget.isUrdu
                      ? 'مختلف اشکال اور رنگ'
                      : 'Shapes & Colors Recognition',
                  subjectFraction(['shapes_and_colors', 'shapes_colors']),
                  subjectPercentText(['shapes_and_colors', 'shapes_colors']),
                  const Color(0xFFFFB958),
                  const Color(0xFF845400),
                ),
                _buildSubjectCard(
                  '🤲',
                  widget.isUrdu ? 'اسلامی تعلیم' : 'Islamic Learning',
                  widget.isUrdu
                      ? 'دعائیں، آداب اور بنیادی باتیں'
                      : 'Duas, Manners & Basics',
                  subjectFraction(['islamic', 'islamic_learning']),
                  subjectPercentText(['islamic', 'islamic_learning']),
                  const Color(0xFF53DF8a),
                  const Color(0xFF006D39),
                ),
                _buildSubjectCard(
                  '📖',
                  widget.isUrdu ? 'اخلاقی کہانیاں' : 'Moral Stories',
                  widget.isUrdu
                      ? 'سبق آموز اور اخلاقی کہانیاں'
                      : 'Stories with Moral Lessons',
                  subjectFraction(['moral_stories']),
                  subjectPercentText(['moral_stories']),
                  const Color(0xFFE4E2DD),
                  const Color(0xFF006689),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0EEE8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF006689),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.picture_as_pdf,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.isUrdu
                                      ? 'تعلیمی رپورٹ (PDF)'
                                      : 'Daily Learning Report (PDF)',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1B1C19),
                                  ),
                                ),
                                Text(
                                  widget.isUrdu
                                      ? 'تفصیلی رپورٹ اور خلاصہ'
                                      : 'Detailed phonics & screen duration summary',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF3E484F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: _isExportingPdf
                              ? null
                              : () => _downloadPdfReport(report),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF006689),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          icon: _isExportingPdf
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF006689),
                                  ),
                                )
                              : const Icon(Icons.download, size: 18),
                          label: Text(
                            _isExportingPdf
                                ? (widget.isUrdu
                                    ? 'محفوظ ہو رہا ہے...'
                                    : 'Saving PDF...')
                                : (widget.isUrdu
                                    ? 'PDF ڈاؤن لوڈ کریں'
                                    : 'Download PDF'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }
}