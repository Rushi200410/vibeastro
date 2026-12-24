part of '../main.dart';

class AddProfile extends StatefulWidget {
  const AddProfile({super.key});
  @override
  State<AddProfile> createState() => _AddState();
}

class _AddState extends State<AddProfile> {
  final name = TextEditingController();
  bool anon = false, busy = false, vedic = false;
  DateTime? date;
  TimeOfDay? time;
  String? city;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (date == null || (!anon && name.text.trim().isEmpty)) {
      return toast(context, 'Enter a name (or go anonymous) and a date of birth.');
    }
    buzz();
    setState(() => busy = true);
    await Future.delayed(const Duration(seconds: 3));
    try {
      await save({
        'id': newId(), 'name': name.text.trim(), 'anon': anon,
        'dob': date!.toIso8601String().substring(0, 10),
        'time': time == null ? null : '${time!.hour}:${time!.minute.toString().padLeft(2, '0')}',
        'chart': chart(date!, time == null ? null : time!.hour * 60 + time!.minute, city, vedic),
        'chats': [], 'used': 0,
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, 'Chart calculation failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (busy) return const CosmicLoader();
    return Scaffold(
      appBar: AppBar(title: const Text('New profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
        CheckboxListTile(value: anon, title: const Text('Keep my name private'),
            onChanged: (v) => setState(() => anon = v!)),
        OutlinedButton(
          onPressed: () async {
            final d = await showDatePicker(context: context, initialDate: DateTime(2004),
                firstDate: DateTime(1900), lastDate: DateTime.now());
            if (d != null) setState(() => date = d);
          },
          child: Text(date?.toIso8601String().substring(0, 10) ?? 'Date of birth'),
        ),
        OutlinedButton(
          onPressed: () async {
            final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 12, minute: 0));
            if (t != null) setState(() => time = t);
          },
          child: Text(time?.format(context) ?? 'Time of birth (unknown)'),
        ),
        if (time != null) TextButton(onPressed: () => setState(() => time = null),
            child: const Text("I don't know the exact time")),
        Autocomplete<String>(
          optionsBuilder: (v) => cities.keys.where((c) => c.toLowerCase().contains(v.text.toLowerCase())),
          onSelected: (v) => city = v,
          fieldViewBuilder: (_, controller, focus, __) => TextField(
            controller: controller, focusNode: focus,
            onChanged: (v) => city = cities.containsKey(v) ? v : null,
            decoration: const InputDecoration(labelText: 'Place of birth (pick from list, or leave empty)',
                helperText: 'Time and place unlock your Rising sign and houses'),
          ),
        ),
        SwitchListTile(value: vedic, title: const Text('Vedic (sidereal) chart'),
            onChanged: (v) => setState(() => vedic = v)),
        const SizedBox(height: 24),
        FilledButton(onPressed: submit, child: const Text('Read my chart')),
      ]),
    );
  }
}

