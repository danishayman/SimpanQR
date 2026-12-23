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

/// Put categories in order, and add, rename and delete the user's own.
class SectionsPage extends StatefulWidget {
  const SectionsPage({
    super.key,
    required this.sections,
    required this.count,
    required this.onAdd,
    required this.onRename,
    required this.onDelete,
    required this.onMove,
  });
  final List<Section> Function() sections;
  final int Function(Section) count;
  final Future<void> Function() onAdd;
  final Future<void> Function(Section) onRename, onDelete;
  final Future<void> Function(int from, int to) onMove;
  @override
  State<SectionsPage> createState() => _SectionsPageState();
}

class _SectionsPageState extends State<SectionsPage> {
  Future<void> run(Future<void> action) async {
    await action;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.sections();
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ReorderableListView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
              buildDefaultDragHandles: false,
              header:
                  all.length < 2
                      ? null
                      : const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Text('Drag the handles to change the order.'),
                      ),
              footer: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: FilledButton.icon(
                  onPressed: () => run(widget.onAdd()),
                  icon: const Icon(Icons.add),
                  label: const Text('New category'),
                ),
              ),
              onReorder: (from, to) {
                final moved = widget.onMove(from, to > from ? to - 1 : to);
                setState(() {});
                run(moved);
              },
              children: [
                for (final (i, s) in all.indexed)
                  ListTile(
                    key: ValueKey(s.id),
                    contentPadding: const EdgeInsets.only(left: 16, right: 4),
                    title: Text(s.title, style: const TextStyle(fontSize: 17)),
                    subtitle: Text(switch (widget.count(s)) {
                      1 => '1 card',
                      final n => '$n cards',
                    }),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (s.custom) ...[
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
                        if (all.length > 1)
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
