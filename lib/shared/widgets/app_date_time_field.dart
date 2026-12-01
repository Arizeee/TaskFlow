import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum DateTimeFieldMode { date, time, dateTime }

/// Calendar/clock input. Controllers keep the API form's existing format.
/// A cancelled picker never changes the previous value.
class AppDateTimeField extends StatefulWidget {
  const AppDateTimeField({
    super.key,
    required this.controller,
    required this.label,
    this.mode = DateTimeFieldMode.date,
    this.optional = false,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final DateTimeFieldMode mode;
  final bool optional;
  final FormFieldValidator<String>? validator;

  @override
  State<AppDateTimeField> createState() => _AppDateTimeFieldState();
}

class _AppDateTimeFieldState extends State<AppDateTimeField> {
  bool _picking = false;
  String get _pattern => switch (widget.mode) {
    DateTimeFieldMode.date => 'yyyy-MM-dd',
    DateTimeFieldMode.time => 'HH:mm',
    DateTimeFieldMode.dateTime => 'yyyy-MM-dd HH:mm:ss',
  };

  Future<void> _pick() async {
    if (_picking) return;
    _picking = true;
    try {
      var selected = DateTime.now();
      try {
        selected = DateFormat(_pattern).parseStrict(widget.controller.text);
      } on FormatException {
        // An empty optional field opens at today/current time.
      }
      if (widget.mode != DateTimeFieldMode.time) {
        final date = await showDatePicker(
          context: context,
          initialDate: selected,
          firstDate: DateTime(selected.year < 1900 ? selected.year : 1900),
          lastDate: DateTime(
            selected.year > 2100 ? selected.year : 2100,
            12,
            31,
          ),
          helpText: 'Pilih tanggal',
          cancelText: 'Batal',
          confirmText: 'Pilih',
        );
        if (date == null || !mounted) return;
        selected = DateTime(
          date.year,
          date.month,
          date.day,
          selected.hour,
          selected.minute,
        );
      }
      if (widget.mode != DateTimeFieldMode.date) {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(selected),
          helpText: 'Pilih jam',
          cancelText: 'Batal',
          confirmText: 'Pilih',
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
        if (time == null || !mounted) return;
        selected = DateTime(
          selected.year,
          selected.month,
          selected.day,
          time.hour,
          time.minute,
        );
      }
      if (mounted)
        widget.controller.text = DateFormat(_pattern).format(selected);
    } finally {
      _picking = false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller,
        builder: (context, value, _) => TextFormField(
          controller: widget.controller,
          readOnly: true,
          onTap: _pick,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.mode == DateTimeFieldMode.time
                ? 'Pilih jam'
                : 'Pilih tanggal',
            prefixIcon: Icon(
              widget.mode == DateTimeFieldMode.time
                  ? Icons.schedule_rounded
                  : Icons.calendar_month_outlined,
            ),
            suffixIcon: widget.optional && value.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Kosongkan',
                    onPressed: widget.controller.clear,
                    icon: const Icon(Icons.close_rounded),
                  )
                : const Icon(Icons.expand_more_rounded),
          ),
          validator:
              widget.validator ??
              (value) => !widget.optional && (value == null || value.isEmpty)
                  ? '${widget.label} wajib diisi'
                  : null,
        ),
      );
}
