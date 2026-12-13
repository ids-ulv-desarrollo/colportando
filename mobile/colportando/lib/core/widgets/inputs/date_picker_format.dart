import 'package:colportando/core/constants/strings_constants.dart';
import 'package:flutter/material.dart';

class DatePickerFormat extends StatelessWidget {
  const DatePickerFormat({super.key});

  // Muestra el selector de fecha y retorna la fecha seleccionada.
  Future<DateTime?> show(BuildContext context) {
    return showDialog<DateTime>(context: context, builder: (_) => this);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final minDate = DateTime(2000);
    final maxDate = DateTime(2050);

    return DatePickerDialog(
      // Evita error si la fecha actual está fuera del rango.
      initialDate: now.isAfter(maxDate)
          ? maxDate
          : (now.isBefore(minDate) ? minDate : now),
      firstDate: minDate,
      lastDate: maxDate,
      helpText: "Seleccionar fecha",
      cancelText: StringsConstants.cancel,
      confirmText: StringsConstants.confirm,
    );
  }
}
