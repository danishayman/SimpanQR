import 'package:flutter/material.dart';
import '../vault/vault.dart';

/// Asks for a category name that is not taken yet.
Future<String?> askSection(
  BuildContext context,
  List<Section> all, {
  Section? current,
}) {
  var text = current?.title ?? '';
  String? problem;
  return showDialog<String>(
    context: context,
    builder:
        (ctx) => StatefulBuilder(
          builder: (ctx, refresh) {
            void done() {
              final title = text.trim();
              final taken = all.any(
                (s) =>
                    s != current &&
                    s.title.toLowerCase() == title.toLowerCase(),
              );
              if (title.isEmpty || taken) {
                refresh(
                  () =>
                      problem =
                          taken
                              ? 'You already have this category'
                              : 'Enter a name',
                );
              } else {
                Navigator.pop(ctx, title);
              }
            }

            return AlertDialog(
              scrollable: true,
              title: Text(current == null ? 'New category' : 'Rename category'),
              content: TextFormField(
                initialValue: text,
                autofocus: true,
                maxLength: 24,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'For example, Family',
                  errorText: problem,
                ),
                onChanged: (s) {
                  text = s;
                  if (problem != null) refresh(() => problem = null);
                },
                onFieldSubmitted: (_) => done(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: done,
                  child: Text(current == null ? 'Add' : 'Save'),
                ),
              ],
            );
          },
        ),
  );
}

/// Add, rename and delete the user's own categories.
class SectionsPage extends StatefulWidget {
  const SectionsPage({
    super.key,
    required this.sections,
    required this.count,
    required this.onAdd,
    required this.onRename,
    required this.onDelete,
  });
  final List<Section> Function() sections;
  final int Function(Section) count;
  final Future<void> Function() onAdd;
  final Future<void> Function(Section) onRename, onDelete;
  @override
  State<SectionsPage> createState() => _SectionsPageState();
}

class _SectionsPageState extends State<SectionsPage> {
  Future<void> run(Future<void> action) async {
    await action;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Categories')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
            children: [
              for (final s in widget.sections())
                ListTile(
                  title: Text(s.title, style: const TextStyle(fontSize: 17)),
                  subtitle: Text(switch (widget.count(s)) {
                    1 => '1 card',
                    final n => '$n cards',
                  }),
                  trailing:
                      s.custom
                          ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Rename ${s.title}',
                                onPressed: () => run(widget.onRename(s)),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete ${s.title}',
                                onPressed: () => run(widget.onDelete(s)),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          )
                          : null,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: FilledButton.icon(
                  onPressed: () => run(widget.onAdd()),
                  icon: const Icon(Icons.add),
                  label: const Text('New category'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
