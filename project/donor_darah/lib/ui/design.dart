import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import '../data/api.dart';

const wine = Color(0xff821635),
    ink = Color(0xff211e21),
    paper = Color(0xfffaf8f5),
    border = Color(0xffe8e2dd);
Future<void> dates() => initializeDateFormatting('id_ID');
ThemeData theme() {
  final cs = ColorScheme.fromSeed(
    seedColor: wine,
  ).copyWith(primary: wine, surface: paper, onSurface: ink);
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xffc9c0bf)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(80, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xfff4dbe2),
    ),
  );
}

const groups = {'A': 'A', 'B': 'B', 'AB': 'AB', 'O': 'O'},
    rhValues = {'positive': 'Positif (+)', 'negative': 'Negatif (−)'};
String group(Data d) =>
    '${d["golongan_darah"] ?? "?"}${d["rhesus"] == "positive"
        ? "+"
        : d["rhesus"] == "negative"
        ? "−"
        : ""}';
String fmt(Object? value, {bool time = true}) {
  final v = DateTime.tryParse('$value');
  return v == null
      ? 'Belum tersedia'
      : DateFormat(
          time ? 'd MMM yyyy · HH:mm' : 'd MMMM yyyy',
          'id_ID',
        ).format(v.toLocal());
}

const states = {
  'pending': 'Menunggu verifikasi',
  'approved': 'Disetujui',
  'rejected': 'Ditolak',
  'cancelled': 'Dibatalkan',
  'attended': 'Hadir',
  'eligible': 'Layak donor',
  'ineligible': 'Tidak layak donor',
  'completed': 'Selesai',
  'no_show': 'Tidak hadir',
  'submitted': 'Diajukan',
  'under_review': 'Sedang ditinjau',
  'waiting_for_stock': 'Menunggu stok',
  'ready_for_pickup': 'Siap diambil',
  'scheduled': 'Dijadwalkan',
  'ready': 'Siap diserahkan',
  'suspended': 'Ditangguhkan',
  'draft': 'Draf',
  'normal': 'Normal',
  'urgent': 'Mendesak',
  'emergency': 'Darurat',
};
String label(Object? x) => states[x] ?? x?.toString() ?? 'Belum tersedia';
Future<T?> open<T>(BuildContext c, Widget w) =>
    Navigator.push<T>(c, MaterialPageRoute(builder: (_) => w));
void notice(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.text});
  final String title;
  final String? text;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(c).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: -1.0,
          ),
        ),
        if (text != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(text!, style: const TextStyle(height: 1.45)),
          ),
      ],
    ),
  );
}

class CardBox extends StatelessWidget {
  const CardBox(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

class Pill extends StatelessWidget {
  const Pill(this.value, {super.key});
  final String? value;
  @override
  Widget build(BuildContext c) {
    final ok = [
      'approved',
      'eligible',
      'ready',
      'ready_for_pickup',
      'completed',
    ].contains(value);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: ok ? const Color(0xffdeeee3) : const Color(0xfff4e8dd),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label(value),
        style: TextStyle(
          color: ok ? const Color(0xff21533a) : const Color(0xff67412d),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class Failure extends StatelessWidget {
  const Failure(this.message, {super.key, this.retry});
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext c) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xfffae7e6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

class Button extends StatelessWidget {
  const Button(this.title, this.tap, {super.key, this.busy = false});
  final String title;
  final VoidCallback? tap;
  final bool busy;
  @override
  Widget build(BuildContext c) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : tap,
      child: busy
          ? const SizedBox.square(
              dimension: 19,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(title),
    ),
  );
}

Widget line(String name, Object? v) {
  if (v == null || v.toString().isEmpty) {
    return const SizedBox.shrink();
  }
  return Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$name  ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: v.toString()),
        ],
      ),
    ),
  );
}

mixin Fields<T extends StatefulWidget> on State<T> {
  final form = GlobalKey<FormState>();
  final texts = <String, TextEditingController>{};
  bool busy = false, reveal = false;
  String? error;
  TextEditingController ctrl(String key, [String initial = '']) =>
      texts.putIfAbsent(key, () => TextEditingController(text: initial));
  String val(String key) => ctrl(key).text.trim();
  Widget field(
    String key,
    String title, {
    bool secret = false,
    bool required = true,
    TextInputType? type,
    int lines = 1,
    int? max,
    String initial = '',
    String? Function(String)? check,
    Iterable<String>? autofill,
    bool digits = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: ValueKey(key),
      controller: ctrl(key, initial),
      autofillHints: autofill,
      inputFormatters: digits ? [FilteringTextInputFormatter.digitsOnly] : null,
      enabled: !busy,
      keyboardType: type,
      obscureText: secret && !reveal,
      autocorrect: !secret,
      enableSuggestions: !secret,
      maxLines: lines,
      maxLength: max,
      decoration: InputDecoration(
        labelText: title,
        suffixIcon: secret
            ? IconButton(
                tooltip: 'Tampilkan atau sembunyikan kata sandi',
                onPressed: () => setState(() => reveal = !reveal),
                icon: Icon(
                  reveal
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
      validator: (s) {
        if (required && (s == null || s.trim().isEmpty)) {
          return 'Isi $title.';
        }
        if (type == TextInputType.emailAddress &&
            !(s ?? '').contains(RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$'))) {
          return 'Periksa alamat email.';
        }
        return check?.call(s ?? '');
      },
    ),
  );
  Widget choice(
    String title,
    String? current,
    Map<String, String> items,
    ValueChanged<String> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: DropdownButtonFormField<String>(
      key: ValueKey(title),
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: title),
      items: items.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: busy
          ? null
          : (v) {
              if (v != null) {
                change(v);
              }
            },
      validator: (v) => v == null ? 'Pilih $title.' : null,
    ),
  );
  Widget fields(List<Widget> children) => Form(
    key: form,
    child: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [...children, if (error != null) Failure(error!)],
            ),
          ),
        ),
      ),
    ),
  );
  bool valid() {
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isEmpty) {
      return true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && invalid.first.mounted) {
        Scrollable.ensureVisible(invalid.first.context, alignment: .22);
      }
    });
    return false;
  }

  Future<void> act(Future<void> Function() fn) async {
    if (busy) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) {
        setState(() => error = clean(e));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  void dispose() {
    for (final c in texts.values) {
      c.dispose();
    }
    super.dispose();
  }
}

class OrganizationLink extends StatelessWidget {
  const OrganizationLink(this.title, this.url, {super.key});
  final String title, url;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return const SizedBox.shrink();
    }
    return TextButton(
      onPressed: () async {
        try {
          await device.invokeMethod<void>('organizationLink', uri.toString());
        } catch (_) {
          if (context.mounted) {
            notice(context, 'Halaman tidak dapat dibuka di perangkat ini.');
          }
        }
      },
      child: Text(title),
    );
  }
}

class BirthField extends StatelessWidget {
  const BirthField(this.date, this.onChanged, {super.key});
  final DateTime? date;
  final ValueChanged<DateTime>? onChanged;
  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final year = today.year - 17;
    final last = DateTime(
      year,
      today.month,
      today.day.clamp(1, DateUtils.getDaysInMonth(year, today.month)),
    );
    final first = DateTime(1900);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FormField<DateTime>(
        initialValue: date,
        validator: (v) => v == null || v.isBefore(first) || v.isAfter(last)
            ? 'Pilih tanggal lahir yang sesuai.'
            : null,
        builder: (field) => Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onChanged == null
                ? null
                : () async {
                    final current = field.value;
                    final selected = await showDatePicker(
                      context: context,
                      firstDate: first,
                      lastDate: last,
                      initialDate:
                          current != null &&
                              !current.isAfter(last) &&
                              !current.isBefore(first)
                          ? current
                          : last,
                      initialDatePickerMode: DatePickerMode.year,
                      helpText: 'Pilih tanggal lahir',
                    );
                    if (field.mounted && selected != null) {
                      field.didChange(selected);
                      onChanged?.call(selected);
                    }
                  },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Tanggal lahir',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
                errorText: field.errorText,
              ),
              child: Text(
                field.value == null
                    ? 'Pilih tanggal'
                    : fmt(field.value!.toIso8601String(), time: false),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FormPair extends StatelessWidget {
  const FormPair(this.first, this.second, {super.key});
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      if (size.maxWidth < 368 ||
          MediaQuery.textScalerOf(context).scale(16) > 21) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );
}
