final class const EventType({
  required final int id,
  required final String title,
  required final int color,
}) {
  /// The type that always exists and takes over the events of a deleted type.
  static const defaultId = 1;

  /// Color of a default event type and a type that comes without one.
  static const defaultColor = 0xFF7C6FE0;

  @override
  bool operator ==(Object other) =>
      other is EventType &&
      other.id == id &&
      other.title == title &&
      other.color == color;

  @override
  int get hashCode => Object.hash(id, title, color);
}
