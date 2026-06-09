// TODO Implement this library.
// lib/services/attendance_sheet_generator.dart
// ignore_for_file: depend_on_referenced_packages

import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class AttendanceSheetGenerator {
  static final _db = FirebaseFirestore.instance;

  /// Main entry point — call this from MonthlySheetScreen
  static Future<void> generateMonthlySheet({
    required String course,
    required int month,
    required int year,
  }) async {
    // ── Step 1: Fetch all sessions for this course in this month ──
    final sessions = await _fetchSessions(course, month, year);

    if (sessions.isEmpty) {
      throw Exception(
          'No sessions found for "$course" in ${_monthName(month)} $year. '
          'Make sure sessions were created for this month.');
    }

    // ── Step 2: Fetch all students enrolled in this course ──
    final allStudents = await _fetchStudents(course);

    if (allStudents.isEmpty) {
      throw Exception(
          'No students found enrolled in "$course". '
          'Make sure students have role="student" and matching course in Firestore.');
    }

    // ── Step 3: Fetch attendance records for each session ──
    // Map: sessionId → { studentId → 'P' or 'A' }
    final Map<String, Map<String, String>> attendanceMatrix =
        await _buildAttendanceMatrix(sessions);

    // ── Step 4: Build and style the Excel file ──
    final file = await _buildExcelFile(
      course: course,
      month: month,
      year: year,
      sessions: sessions,
      allStudents: allStudents,
      attendanceMatrix: attendanceMatrix,
    );

    // ── Step 5: Share the file ──
    final monthLabel = DateFormat('MMMM_yyyy').format(DateTime(year, month));
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '$course Attendance Report — $monthLabel',
      text: 'Attendance sheet for $course — ${_monthName(month)} $year',
    );
  }

  // ─────────────────────────────────────────────
  // STEP 1 — Fetch sessions
  // ─────────────────────────────────────────────
  static Future<List<QueryDocumentSnapshot>> _fetchSessions(
      String course, int month, int year) async {
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final snapshot = await _db
        .collection('sessions')
        .where('course', isEqualTo: course)
        .where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('date')
        .get();

    return snapshot.docs;
  }

  // ─────────────────────────────────────────────
  // STEP 2 — Fetch all students for this course
  // ─────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> _fetchStudents(
      String course) async {
    final snapshot = await _db
        .collection('users')
        .where('role', isEqualTo: 'student')
        .where('course', isEqualTo: course)
        .orderBy('name')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['uid'] = doc.id; // inject doc id as uid
      return data;
    }).toList();
  }

  // ─────────────────────────────────────────────
  // STEP 3 — Build attendance matrix
  // ─────────────────────────────────────────────
  static Future<Map<String, Map<String, String>>> _buildAttendanceMatrix(
      List<QueryDocumentSnapshot> sessions) async {
    final Map<String, Map<String, String>> matrix = {};

    for (final session in sessions) {
      final attendanceDocs = await _db
          .collection('sessions')
          .doc(session.id)
          .collection('attendance')
          .get();

      matrix[session.id] = {};

      for (final doc in attendanceDocs.docs) {
        final d = doc.data();
        final studentId = d['studentId'] as String? ?? doc.id;
        final status = d['status'] as String? ?? 'A';
        matrix[session.id]![studentId] = status;
      }
    }

    return matrix;
  }

  // ─────────────────────────────────────────────
  // STEP 4 — Build Excel file
  // ─────────────────────────────────────────────
  static Future<File> _buildExcelFile({
    required String course,
    required int month,
    required int year,
    required List<QueryDocumentSnapshot> sessions,
    required List<Map<String, dynamic>> allStudents,
    required Map<String, Map<String, String>> attendanceMatrix,
  }) async {
    final excel = Excel.createExcel();

    // Remove default sheet and create ours
    excel.delete('Sheet1');
    final sheet = excel['Attendance'];

    // ── Title row ──
    _writeTitleRow(sheet, course, month, year,
        sessions.length + 4); // +4 for name, id, total, %

    // ── Header row ──
    _writeHeaderRow(sheet, sessions);

    // ── Data rows ──
    _writeDataRows(
      sheet: sheet,
      sessions: sessions,
      allStudents: allStudents,
      attendanceMatrix: attendanceMatrix,
    );

    // ── Column widths ──
    _setColumnWidths(sheet, sessions.length);

    // ── Save file ──
    final dir = await getTemporaryDirectory();
    final monthLabel =
        DateFormat('MMMM_yyyy').format(DateTime(year, month));
    final sanitizedCourse = course.replaceAll(RegExp(r'[^\w]'), '_');
    final filePath =
        '${dir.path}/${sanitizedCourse}_Attendance_$monthLabel.xlsx';

    final fileBytes = excel.encode();
    if (fileBytes == null) throw Exception('Failed to encode Excel file.');

    final file = File(filePath);
    await file.writeAsBytes(fileBytes);
    return file;
  }

  // ─────────────────────────────────────────────
  // Title row — merged across all columns
  // ─────────────────────────────────────────────
  static void _writeTitleRow(Sheet sheet, String course, int month,
      int year, int totalCols) {
    final titleCell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0));
    titleCell.value = TextCellValue(
        '$course — Attendance Report — ${_monthName(month)} $year');
    titleCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 14,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#1E3A5F'),
      horizontalAlign: HorizontalAlign.Center,
    );

    // Merge title across all columns
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(
          columnIndex: totalCols - 1, rowIndex: 0),
    );
  }

  // ─────────────────────────────────────────────
  // Header row — Student Name | Enrollment | Date1 | Date2 | ... | Total P | %
  // ─────────────────────────────────────────────
  static void _writeHeaderRow(
      Sheet sheet, List<QueryDocumentSnapshot> sessions) {
    final headers = <String>[
      'Student Name',
      'Enrollment No',
      ...sessions.map((s) {
        final date =
            (s.data() as Map<String, dynamic>)['date'] as Timestamp;
        return DateFormat('dd MMM').format(date.toDate());
      }),
      'Total Present',
      'Attendance %',
    ];

    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 1));
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
        backgroundColorHex: ExcelColor.fromHexString('#2E4F8A'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }
  }

  // ─────────────────────────────────────────────
  // Data rows — one row per student
  // ─────────────────────────────────────────────
  static void _writeDataRows({
    required Sheet sheet,
    required List<QueryDocumentSnapshot> sessions,
    required List<Map<String, dynamic>> allStudents,
    required Map<String, Map<String, String>> attendanceMatrix,
  }) {
    final int totalSessions = sessions.length;

    for (int studentIndex = 0;
        studentIndex < allStudents.length;
        studentIndex++) {
      final student = allStudents[studentIndex];
      final String uid = student['uid'] ?? '';
      final String name = student['name'] ?? 'Unknown';
      final String enrollment = student['enrollmentNo'] ?? '—';

      int totalPresent = 0;

      // Excel row index (0=title, 1=header, 2+ = data)
      final int rowIndex = studentIndex + 2;

      // Alternating row background
      final bool isEvenRow = studentIndex % 2 == 0;

      // ── Col 0: Student Name ──
      _writeCell(sheet, rowIndex, 0, name,
          bgHex: isEvenRow ? '#F8F9FA' : '#FFFFFF');

      // ── Col 1: Enrollment No ──
      _writeCell(sheet, rowIndex, 1, enrollment,
          bgHex: isEvenRow ? '#F8F9FA' : '#FFFFFF',
          align: HorizontalAlign.Center);

      // ── Cols 2..n: P or A for each session ──
      for (int s = 0; s < sessions.length; s++) {
        final sessionId = sessions[s].id;
        // Absent by default if student has no record (null coalescing)
        final String status =
            attendanceMatrix[sessionId]?[uid] ?? 'A';

        if (status == 'P') totalPresent++;

        final cell = sheet.cell(CellIndex.indexByColumnRow(
            columnIndex: s + 2, rowIndex: rowIndex));
        cell.value = TextCellValue(status);
        cell.cellStyle = CellStyle(
          bold: true,
          horizontalAlign: HorizontalAlign.Center,
          fontColorHex: status == 'P'
              ? ExcelColor.fromHexString('#1A7A4A') // dark green
              : ExcelColor.fromHexString('#CC0000'), // dark red
          backgroundColorHex: status == 'P'
              ? ExcelColor.fromHexString('#E6F4EA') // light green
              : ExcelColor.fromHexString('#FCE8E8'), // light red
        );
      }

      // ── Total Present column ──
      _writeCell(
        sheet,
        rowIndex,
        sessions.length + 2,
        '$totalPresent / $totalSessions',
        align: HorizontalAlign.Center,
        bold: true,
      );

      // ── Attendance % column ──
      final double percentage = totalSessions > 0
          ? (totalPresent / totalSessions) * 100
          : 0.0;
      final String percentText =
          '${percentage.toStringAsFixed(1)}%';
      final bool isLowAttendance = percentage < 75.0;

      final percentCell = sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: sessions.length + 3, rowIndex: rowIndex));
      percentCell.value = TextCellValue(percentText);
      percentCell.cellStyle = CellStyle(
        bold: true,
        horizontalAlign: HorizontalAlign.Center,
        fontColorHex: isLowAttendance
            ? ExcelColor.fromHexString('#CC0000')
            : ExcelColor.fromHexString('#1A7A4A'),
        backgroundColorHex: isLowAttendance
            ? ExcelColor.fromHexString('#FFE0E0') // red highlight
            : ExcelColor.fromHexString('#E6F4EA'), // green highlight
      );

      // ── If low attendance, highlight entire row ──
      if (isLowAttendance) {
        for (int col = 0; col <= sessions.length + 3; col++) {
          final cell = sheet.cell(CellIndex.indexByColumnRow(
              columnIndex: col, rowIndex: rowIndex));
          // Only override background on non-P/A cells
          if (col < 2 || col > sessions.length + 1) {
            cell.cellStyle = CellStyle(
              backgroundColorHex:
                  ExcelColor.fromHexString('#FFE0E0'),
              fontColorHex:
                  ExcelColor.fromHexString('#CC0000'),
              bold: col > sessions.length + 1,
              horizontalAlign: col > 1
                  ? HorizontalAlign.Center
                  : HorizontalAlign.Left,
            );
          }
        }
      }
    }
  }

  // ─────────────────────────────────────────────
  // Column widths
  // ─────────────────────────────────────────────
  static void _setColumnWidths(Sheet sheet, int sessionCount) {
    sheet.setColumnWidth(0, 24); // Student Name
    sheet.setColumnWidth(1, 16); // Enrollment No
    for (int i = 0; i < sessionCount; i++) {
      sheet.setColumnWidth(i + 2, 10); // Date columns
    }
    sheet.setColumnWidth(sessionCount + 2, 14); // Total Present
    sheet.setColumnWidth(sessionCount + 3, 14); // Attendance %
  }

  // ─────────────────────────────────────────────
  // Helper — write a plain text cell with optional style
  // ─────────────────────────────────────────────
  static void _writeCell(
    Sheet sheet,
    int row,
    int col,
    String value, {
    String bgHex = '#FFFFFF',
    HorizontalAlign align = HorizontalAlign.Left,
    bool bold = false,
  }) {
    final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row));
    cell.value = TextCellValue(value);
    cell.cellStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString(bgHex),
      horizontalAlign: align,
      bold: bold,
    );
  }

  // ─────────────────────────────────────────────
  // Helper — month number to name
  // ─────────────────────────────────────────────
  static String _monthName(int month) {
    const names = [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return names[month];
  }
}