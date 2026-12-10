/// The mini app compares status codes with numeric strings in display branches.
int? parseSignDisplayStatus(Object? value) => switch (value) {
  int number => number,
  String text => int.tryParse(text.trim()),
  _ => null,
};
