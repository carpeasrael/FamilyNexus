import 'package:family_nexus/domain/cash_book.dart';
import 'package:family_nexus/domain/cash_book_store.dart';

/// Speicher im Arbeitsspeicher für Tests (#311).
class MemoryCashBookStore implements CashBookStore {
  final Map<String, CashBookMeta> _books = <String, CashBookMeta>{};
  final Set<String> _complete = <String>{};
  final Set<String> _unpublishedBooks = <String>{};
  final Map<(String, String, String), CashEntry> _entries = <(String, String, String), CashEntry>{};
  final Map<(String, String, String), int> _published = <(String, String, String), int>{};

  @override
  Future<CashBookMeta?> getBook(String roomId) async => _books[roomId];

  @override
  Future<List<CashBookMeta>> books() async => _books.values.toList();

  @override
  Future<void> putBook(CashBookMeta meta, {bool published = true}) async {
    _books[meta.roomId] = meta;
    published ? _unpublishedBooks.remove(meta.roomId) : _unpublishedBooks.add(meta.roomId);
  }

  @override
  Future<List<CashBookMeta>> pendingBooks(String owner) async => <CashBookMeta>[
        for (final b in _books.values)
          if (b.owner == owner && b.version >= 1 && _unpublishedBooks.contains(b.roomId)) b,
      ];

  @override
  Future<void> markBookPublished(CashBookMeta sent) async {
    if (_books[sent.roomId] == sent) _unpublishedBooks.remove(sent.roomId);
  }

  @override
  Future<void> requeueBook(String roomId) async {
    final b = _books[roomId];
    if (b != null && b.version >= 1) _unpublishedBooks.add(roomId);
  }

  @override
  Future<void> deleteBook(String roomId) async {
    _books.remove(roomId);
    _unpublishedBooks.remove(roomId);
    _complete.remove(roomId);
    _entries.removeWhere((k, _) => k.$1 == roomId);
    _published.removeWhere((k, _) => k.$1 == roomId);
  }

  @override
  Future<bool> isComplete(String roomId) async => _complete.contains(roomId);

  @override
  Future<void> setComplete(String roomId, bool complete) async => complete ? _complete.add(roomId) : _complete.remove(roomId);

  @override
  Future<CashEntry?> getEntry(String roomId, String author, String id) async => _entries[(roomId, author, id)];

  @override
  Future<List<CashEntry>> entries(String roomId) async => <CashEntry>[
        for (final en in _entries.entries)
          if (en.key.$1 == roomId) en.value,
      ];

  // Die folgenden Methoden rechnen auf dem internen Bestand, nicht über `entries()`/`pending()`: Zählende Unterklassen
  // zählten sonst Selbstaufrufe mit.
  Iterable<CashEntry> _of(String roomId) => _entries.entries.where((en) => en.key.$1 == roomId).map((en) => en.value);

  Iterable<(String, String)> _waiting(String author) => _entries.entries
      .where((en) => en.key.$2 == author && en.value.version > (_published[en.key] ?? 0))
      .map((en) => (en.key.$1, en.key.$3));

  @override
  Future<List<CashEntry>> entriesInMonth(String roomId, int year, int month) async => <CashEntry>[
        for (final e in _of(roomId))
          if (!e.deleted && e.date.year == year && e.date.month == month) e,
      ];

  @override
  Future<int> monthTotal(String roomId, int year, int month) async => CashTotals.month(_of(roomId), year, month);

  @override
  Future<int> yearTotal(String roomId, int year) async => CashTotals.year(_of(roomId), year);

  @override
  Future<Map<String, int>> pendingCounts(String author) async {
    final counts = <String, int>{};
    for (final (room, _) in _waiting(author)) {
      counts[room] = (counts[room] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<Set<(String, String)>> pendingKeys(String author) async => _waiting(author).toSet();

  @override
  Future<int> countByAuthor(String roomId, String author) async =>
      _entries.keys.where((k) => k.$1 == roomId && k.$2 == author).length;

  @override
  Future<void> putEntry(String roomId, CashEntry entry, {int? publishedVersion}) async {
    final k = (roomId, entry.author, entry.id);
    _entries[k] = entry;
    if (publishedVersion != null || !_published.containsKey(k)) _published[k] = publishedVersion ?? 0;
  }

  @override
  Future<List<({String roomId, CashEntry entry})>> pending(String author) async => <({String roomId, CashEntry entry})>[
        for (final en in _entries.entries)
          if (en.key.$2 == author && en.value.version > (_published[en.key] ?? 0)) (roomId: en.key.$1, entry: en.value),
      ];

  @override
  Future<void> markPublished(String roomId, String author, String id, int version) async {
    final k = (roomId, author, id);
    if (version > (_published[k] ?? 0)) _published[k] = version;
  }

  @override
  Future<int> requeueOwn(String roomId, String author) async {
    var added = 0;
    for (final en in _entries.entries) {
      if (en.key.$1 == roomId && en.key.$2 == author && !en.value.deleted) {
        if ((_published[en.key] ?? 0) >= en.value.version) added++;
        _published[en.key] = 0;
      }
    }
    return added;
  }

  @override
  Future<void> wipe() async {
    _books.clear();
    _unpublishedBooks.clear();
    _complete.clear();
    _entries.clear();
    _published.clear();
  }
}
