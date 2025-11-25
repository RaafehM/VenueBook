enum SortDirection { descending, ascending }

extension SortDirectionLabels on SortDirection {
  String get label =>
      this == SortDirection.descending ? 'Newest first' : 'Oldest first';
}


