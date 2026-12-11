import 'package:meta/meta.dart';

import 'fs_entry.dart';

/// Field used to order directory entries.
enum FsSortField {
  /// Natural numeric-aware alphabetical comparison of entry names.
  name,

  /// File byte size (`null` sizes treated as `0`).
  size,

  /// Last modification timestamp.
  modified,

  /// Lowercase file extension (`extension`), breaking ties by name.
  type,
}

/// Direction of an [FsSortConfig].
enum FsSortOrder {
  /// Smallest / A-to-Z / oldest first.
  ascending,

  /// Largest / Z-to-A / newest first.
  descending,
}

/// Sorting rules applied to [FsEntry] lists.
@immutable
class FsSortConfig {
  /// Primary field to sort by.
  final FsSortField field;

  /// Sort direction.
  final FsSortOrder order;

  /// When `true`, directories always appear before regular files regardless of
  /// [order].
  final bool foldersFirst;

  /// Creates an [FsSortConfig].
  const FsSortConfig({
    this.field = FsSortField.name,
    this.order = FsSortOrder.ascending,
    this.foldersFirst = true,
  });

  /// Compares [a] and [b] according to [foldersFirst], [field], and [order].
  int compare(FsEntry a, FsEntry b) {
    if (foldersFirst && a.isDirectory != b.isDirectory) {
      return a.isDirectory ? -1 : 1;
    }

    int result;
    switch (field) {
      case FsSortField.name:
        result = compareNaturalNames(a.name, b.name);
      case FsSortField.size:
        final sizeA = a.size ?? 0;
        final sizeB = b.size ?? 0;
        result = sizeA.compareTo(sizeB);
        if (result == 0) result = compareNaturalNames(a.name, b.name);
      case FsSortField.modified:
        final modA = a.modifiedAt?.millisecondsSinceEpoch ?? 0;
        final modB = b.modifiedAt?.millisecondsSinceEpoch ?? 0;
        result = modA.compareTo(modB);
        if (result == 0) result = compareNaturalNames(a.name, b.name);
      case FsSortField.type:
        result = a.extension.compareTo(b.extension);
        if (result == 0) result = compareNaturalNames(a.name, b.name);
    }

    return order == FsSortOrder.ascending ? result : -result;
  }

  /// Returns a newly sorted list containing all items from [entries].
  List<FsEntry> sort(Iterable<FsEntry> entries) {
    final copy = List<FsEntry>.of(entries);
    copy.sort(compare);
    return copy;
  }

  /// Compares two strings using case-insensitive natural numeric order so
  /// `"track2.mp3"` precedes `"track10.mp3"`.
  static int compareNaturalNames(String a, String b) {
    final la = a.toLowerCase();
    final lb = b.toLowerCase();
    var ia = 0;
    var ib = 0;

    while (ia < la.length && ib < lb.length) {
      final ca = la.codeUnitAt(ia);
      final cb = lb.codeUnitAt(ib);
      final da = _isDigit(ca);
      final db = _isDigit(cb);

      if (da && db) {
        var endA = ia;
        while (endA < la.length && _isDigit(la.codeUnitAt(endA))) {
          endA++;
        }
        var endB = ib;
        while (endB < lb.length && _isDigit(lb.codeUnitAt(endB))) {
          endB++;
        }

        final segA = la.substring(ia, endA);
        final segB = lb.substring(ib, endB);
        final trimmedA = segA.replaceFirst(RegExp(r'^0+'), '');
        final trimmedB = segB.replaceFirst(RegExp(r'^0+'), '');

        if (trimmedA.length != trimmedB.length) {
          return trimmedA.length.compareTo(trimmedB.length);
        }
        final numCmp = trimmedA.compareTo(trimmedB);
        if (numCmp != 0) return numCmp;
        // Break ties like "02" vs "2" deterministically.
        if (segA.length != segB.length) {
          return segA.length.compareTo(segB.length);
        }
        ia = endA;
        ib = endB;
        continue;
      }

      if (ca != cb) return ca.compareTo(cb);
      ia++;
      ib++;
    }

    final lenCmp = la.length.compareTo(lb.length);
    if (lenCmp != 0) return lenCmp;
    return a.compareTo(b);
  }

  static bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;

  /// Returns a copy of this configuration with the specified fields updated.
  FsSortConfig copyWith({
    FsSortField? field,
    FsSortOrder? order,
    bool? foldersFirst,
  }) {
    return FsSortConfig(
      field: field ?? this.field,
      order: order ?? this.order,
      foldersFirst: foldersFirst ?? this.foldersFirst,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FsSortConfig &&
          runtimeType == other.runtimeType &&
          field == other.field &&
          order == other.order &&
          foldersFirst == other.foldersFirst;

  @override
  int get hashCode => Object.hash(field, order, foldersFirst);
}
