const maxRevision = 2147483647;

sealed class Payload {
  String get wire;
}

final class Legacy extends Payload {
  @override
  final String wire;
  Legacy(this.wire);
}

final class Split extends Payload {
  final String title, subtitle;
  Split(this.title, this.subtitle);
  @override
  String get wire => '$title|$subtitle';

  static Split? fromLegacy(String raw) {
    final delimiter = raw.indexOf('|');
    if (delimiter <= 0 ||
        delimiter == raw.length - 1 ||
        raw.indexOf('|', delimiter + 1) >= 0) {
      return null;
    }
    return Split(raw.substring(0, delimiter), raw.substring(delimiter + 1));
  }
}

final class Note {
  final String id;
  int revision;
  Payload fields;
  Note(this.id, this.revision, String raw) : fields = Legacy(raw) {
    if (id.isEmpty || revision < 0 || revision > maxRevision) {
      throw ArgumentError('invalid note identity or revision');
    }
  }
}

final class Edit {
  final String noteId;
  final int baseRevision;
  Payload fields;
  Edit(this.noteId, this.baseRevision, String raw) : fields = Legacy(raw);
}

final class Editor {
  final Map<String, Note> notes = {};
  final List<Edit> pending = [];
  int schema = 1;

  Editor(List<Note> original, List<Edit> initial) {
    for (final note in original) {
      if (notes.containsKey(note.id)) throw ArgumentError('duplicate note');
      notes[note.id] = note;
    }
    pending.addAll(initial);
  }

  String? _validateTargets({required bool writing}) {
    final seen = <String>{};
    for (final edit in pending) {
      final note = notes[edit.noteId];
      if (note == null) return 'missing-target';
      if (note.revision != edit.baseRevision) return 'stale-edit';
      if (!seen.add(edit.noteId)) return 'duplicate-edit';
      if (writing && note.revision == maxRevision) return 'revision-limit';
    }
    return null;
  }

  String reload() {
    if (schema == 2) return 'already';
    final stagedNotes = <(Note, Split)>[];
    final stagedEdits = <(Edit, Split)>[];
    for (final note in notes.values) {
      final value = Split.fromLegacy(note.fields.wire);
      if (value == null) return 'invalid-note';
      stagedNotes.add((note, value));
    }
    final invalid = _validateTargets(writing: false);
    if (invalid != null) return invalid;
    for (final edit in pending) {
      final value = Split.fromLegacy(edit.fields.wire);
      if (value == null) return 'invalid-edit';
      stagedEdits.add((edit, value));
    }

    // Only plain field assignments occur after this point. No client
    // callback runs between publishing the candidate records and schema 2.
    for (final (note, value) in stagedNotes) {
      note.fields = value;
    }
    for (final (edit, value) in stagedEdits) {
      edit.fields = value;
    }
    schema = 2;
    return 'ok';
  }

  String enqueue(Edit edit) {
    if (schema == 2) {
      final value = Split.fromLegacy(edit.fields.wire);
      if (value == null) return 'invalid-edit';
      edit.fields = value;
    }
    pending.add(edit);
    return 'ok';
  }

  String apply() {
    if (schema != 2) return 'reload-first';
    final invalid = _validateTargets(writing: true);
    if (invalid != null) return invalid;
    for (final edit in pending) {
      final note = notes[edit.noteId]!;
      note.fields = edit.fields;
      note.revision += 1;
    }
    pending.clear();
    return 'ok';
  }

  String dump() {
    final notesTrace = notes.values
        .map(
          (n) =>
              [n.id, n.revision, n.fields.runtimeType, n.fields.wire].join(':'),
        )
        .join(';');
    final queueTrace = pending
        .map(
          (e) => [
            e.noteId,
            e.baseRevision,
            e.fields.runtimeType,
            e.fields.wire,
          ].join(':'),
        )
        .join(';');
    return '$schema,$notesTrace,$queueTrace';
  }
}

void require(bool condition, String label) {
  if (!condition) throw StateError(label);
}

void checkedFailure(
  Editor editor,
  String label,
  String reason,
  String Function() operation,
) {
  final before = editor.dump();
  require(operation() == reason, label);
  require(editor.dump() == before, '$label unexpectedly changed the editor');
  print('$label,$reason,unchanged');
}

void main() {
  final note = Note('n1', 4, 'menu|blue');
  final other = Note('n2', 8, 'captions|open');
  final pending = Edit('n1', 4, 'menu|green');
  final editor = Editor([note, other], [pending]);
  require(editor.reload() == 'ok', 'reload');
  require(
    identical(editor.notes['n1'], note) && identical(editor.notes['n2'], other),
    'note identity',
  );
  require(identical(editor.pending.single, pending), 'edit identity');
  require(
    note.fields is Split && pending.fields is Split && note.revision == 4,
    'upgraded fields',
  );
  require(editor.reload() == 'already', 'second reload');
  print(
    [
      'reload',
      'ok',
      editor.schema,
      note.id,
      note.revision,
      note.fields.wire,
      pending.fields.wire,
    ].join(','),
  );
  final replacement = Note(note.id, note.revision, note.fields.wire);
  replacement.fields = note.fields;
  require(
    replacement.id == note.id && !identical(replacement, note),
    'reusing a key does not preserve identity',
  );
  print('replacement,same-key,new-reference');
  require(
    editor.apply() == 'ok' &&
        note.revision == 5 &&
        note.fields.wire == 'menu|green',
    'first apply',
  );
  require(
    identical(editor.notes['n1'], note) && editor.pending.isEmpty,
    'apply retained the note',
  );
  print(['apply', 'ok', note.id, note.revision, note.fields.wire].join(','));
  require(
    editor.enqueue(Edit('n1', 5, 'menu|amber')) == 'ok',
    'create version-2 edit',
  );
  require(
    editor.apply() == 'ok' &&
        note.revision == 6 &&
        note.fields.wire == 'menu|amber',
    'second apply',
  );
  print(
    ['next-edit', 'ok', note.id, note.revision, note.fields.wire].join(','),
  );

  final invalidNote = Editor([
    Note('n1', 4, 'menu|blue'),
    Note('n2', 2, 'extra||delimiter'),
  ], []);
  checkedFailure(invalidNote, 'note', 'invalid-note', invalidNote.reload);
  final invalidEdit = Editor(
    [Note('n1', 4, 'menu|blue'), Note('n2', 2, 'caption|first')],
    [Edit('n1', 4, 'menu|green'), Edit('n2', 2, '|missing')],
  );
  checkedFailure(invalidEdit, 'draft', 'invalid-edit', invalidEdit.reload);
  final stale = Editor(
    [Note('n1', 4, 'menu|blue')],
    [Edit('n1', 3, 'menu|green')],
  );
  checkedFailure(stale, 'stale-before', 'stale-edit', stale.reload);
  final missing = Editor(
    [Note('n1', 4, 'menu|blue')],
    [Edit('n2', 4, 'menu|green')],
  );
  checkedFailure(missing, 'target', 'missing-target', missing.reload);
  final duplicate = Editor(
    [Note('n1', 4, 'menu|blue')],
    [Edit('n1', 4, 'menu|green'), Edit('n1', 4, 'menu|red')],
  );
  checkedFailure(duplicate, 'duplicate', 'duplicate-edit', duplicate.reload);
  final edited = Note('n2', 4, 'caption|first');
  final competing = Editor(
    [Note('n1', 4, 'menu|blue'), edited],
    [Edit('n1', 4, 'menu|green'), Edit('n2', 4, 'caption|olive')],
  );
  require(competing.reload() == 'ok', 'prepare stale-after');
  edited.fields = Split('caption', 'white');
  edited.revision += 1;
  checkedFailure(competing, 'stale-after', 'stale-edit', competing.apply);
  final limit = Editor(
    [Note('n1', maxRevision, 'menu|blue')],
    [Edit('n1', maxRevision, 'menu|green')],
  );
  require(limit.reload() == 'ok', 'prepare maximum revision');
  checkedFailure(limit, 'limit', 'revision-limit', limit.apply);
  for (final bad in ['', 'plain', '|empty', 'empty|', 'extra|mark|text']) {
    require(Split.fromLegacy(bad) == null, 'ambiguous input $bad');
  }
}
