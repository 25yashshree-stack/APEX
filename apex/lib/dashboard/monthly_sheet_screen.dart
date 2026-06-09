// lib/screens/teacher/monthly_sheet_screen.dart
import 'package:flutter/material.dart';
import '../../services/attendance_sheet_generator.dart';

class MonthlySheetScreen extends StatefulWidget {
  final String course;
  const MonthlySheetScreen({required this.course, super.key});

  @override
  State<MonthlySheetScreen> createState() => _MonthlySheetScreenState();
}

class _MonthlySheetScreenState extends State<MonthlySheetScreen> {
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _generating = false;
  String _statusMessage = '';
  bool _isError = false;

  final List<String> _months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December'
  ];

  final List<int> _years = [2024, 2025, 2026];

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _statusMessage = '';
      _isError = false;
    });

    try {
      await AttendanceSheetGenerator.generateMonthlySheet(
        course: widget.course,
        month: _selectedMonth,
        year: _selectedYear,
      );
      setState(() {
        _statusMessage =
            '✅ Sheet generated and shared for ${_months[_selectedMonth - 1]} $_selectedYear';
        _isError = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Failed to generate sheet: $e';
        _isError = true;
      });
    }

    setState(() => _generating = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Attendance Sheet'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Header info card ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.indigo.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Colors.indigo[700], size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'How it works',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.check_circle,
                    color: Colors.green,
                    text: '"P" = Student marked present via GPS',
                  ),
                  const SizedBox(height: 6),
                  _InfoRow(
                    icon: Icons.cancel,
                    color: Colors.red,
                    text: '"A" = Absent (no record or out of range)',
                  ),
                  const SizedBox(height: 6),
                  _InfoRow(
                    icon: Icons.highlight,
                    color: Colors.orange,
                    text: 'Rows below 75% attendance are highlighted red',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Course display (read-only) ──
            const Text(
              'Course',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                widget.course,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),

            const SizedBox(height: 20),

            // ── Month selector ──
            const Text(
              'Month',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: _selectedMonth,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
              items: List.generate(
                12,
                (i) => DropdownMenuItem(
                  value: i + 1,
                  child: Text(_months[i]),
                ),
              ),
              onChanged: (v) => setState(() => _selectedMonth = v!),
            ),

            const SizedBox(height: 20),

            // ── Year selector ──
            const Text(
              'Year',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              value: _selectedYear,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
              items: _years
                  .map((y) => DropdownMenuItem(
                        value: y,
                        child: Text('$y'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedYear = v!),
            ),

            const SizedBox(height: 32),

            // ── Generate button ──
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                icon: _generating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(
                  _generating ? 'Generating...' : 'Generate & Share Excel',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _generating ? null : _generate,
              ),
            ),

            // ── Status message after generation ──
            if (_statusMessage.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isError
                      ? Colors.red.shade50
                      : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isError ? Colors.red : Colors.green,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isError ? Icons.error_outline : Icons.check_circle,
                      color: _isError ? Colors.red : Colors.green,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: TextStyle(
                          color: _isError
                              ? Colors.red[800]
                              : Colors.green[800],
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),

            // ── Preview legend ──
            const Text(
              'Excel Sheet Preview',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _ExcelPreviewTable(),
          ],
        ),
      ),
    );
  }
}

// ── Small helper widgets ──

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _InfoRow(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}

/// Visual mock of what the exported Excel sheet looks like
class _ExcelPreviewTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      clipBehavior: Clip.hardEdge,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
              const Color(0xFF1E3A5F)),
          headingTextStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13),
          dataRowColor: WidgetStateProperty.resolveWith((states) => null),
          columnSpacing: 20,
          columns: const [
            DataColumn(label: Text('Student Name')),
            DataColumn(label: Text('01 Jun')),
            DataColumn(label: Text('03 Jun')),
            DataColumn(label: Text('Total P')),
            DataColumn(label: Text('% Attend')),
          ],
          rows: [
            _previewRow(
                'Rahul Sharma', ['P', 'P'], 2, '100%', false),
            _previewRow(
                'Sneha Patel', ['P', 'A'], 1, '50%', true),
            _previewRow(
                'Amit Kumar', ['A', 'A'], 0, '0%', true),
            _previewRow(
                'Priya Singh', ['P', 'P'], 2, '100%', false),
          ],
        ),
      ),
    );
  }

  DataRow _previewRow(String name, List<String> statuses,
      int total, String percent, bool lowAttendance) {
    return DataRow(
      color: WidgetStateProperty.all(
        lowAttendance ? Colors.red.shade50 : null,
      ),
      cells: [
        DataCell(Text(name,
            style: const TextStyle(fontSize: 13))),
        ...statuses.map((s) => DataCell(
              Text(
                s,
                style: TextStyle(
                  color: s == 'P' ? Colors.green[700] : Colors.red[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            )),
        DataCell(Text('$total',
            style: const TextStyle(fontSize: 13))),
        DataCell(Text(
          percent,
          style: TextStyle(
            color: lowAttendance ? Colors.red[700] : Colors.green[700],
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        )),
      ],
    );
  }
}