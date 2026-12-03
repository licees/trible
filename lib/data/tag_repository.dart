import '../models/tag.dart';

/// Data source contract for the tag dashboard.
///
/// This file only describes WHAT the app can do. It contains no database code.
/// `TagStore` and the pages depend on this interface, so they never know where
/// the data comes from.
///
/// FETCH: [watchTags] streams live positions that the positioning pipeline
/// writes to `tags/{MAC}/location` (tags broadcast continuously).
/// SEND: the app writes the tag `name` and the `alert` flag
/// (buzzer and LED always run together as one alert).
abstract interface class TagRepository {
  /// Emits the list of tags the user added, every time the backend changes.
  Stream<List<Tag>> watchTags();

  /// Adds a tag by MAC. The MAC must already exist in the database (the
  /// pipeline has heard it). Throws [TagNotFoundException] otherwise.
  /// Saves [name] under that MAC.
  Future<Tag> addTag({required String name, required String mac});

  Future<void> renameTag(String id, String name);

  /// Removes the tag from the app. The pipeline's location data stays, so the
  /// tag can be added again.
  Future<void> deleteTag(String id);

  /// Buzzer and LED switch together. The backend turns it off after 5 minutes.
  Future<void> setAlert(String id, bool on);
}

/// Thrown when the MAC has no reading in the database yet.
class TagNotFoundException implements Exception {
  const TagNotFoundException(this.mac);

  final String mac;

  @override
  String toString() => 'No reading in the database for $mac';
}
