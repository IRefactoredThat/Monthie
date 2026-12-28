final class const EventType({
  final int id = EventType.newId,
  required final String title,
  required final int color,
}) {
  /// The type that always exists and takes over the events of a deleted type.
  static const defaultId = 1;

  /// The id of a type that isn't saved yet.
  static const newId = 0;

  /// Color of a default event type and a type that comes without one.
  static const defaultColor = 0xFF7C6FE0;

  /// Whether this type has an id of its own, which it gets once it's saved.
  bool get hasId => id != newId;

  @override
  bool operator ==(Object other) =>
      other is EventType &&
      other.id == id &&
      other.title == title &&
      other.color == color;

  @override
  int get hashCode => Object.hash(id, title, color);
}
