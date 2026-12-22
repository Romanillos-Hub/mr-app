/// A resource of type `videos`: the attributes the app shows.
class Video {
  const Video({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.videoUrl,
    required this.latitude,
    required this.longitude,
  });

  factory Video.fromResource(Map<String, dynamic> resource) {
    _expectType(resource, 'videos');
    final attributes = resource['attributes'] as Map<String, dynamic>;
    final position = attributes['position'] as Map<String, dynamic>;
    return Video(
      id: resource['id'] as String,
      title: attributes['title'] as String,
      description: attributes['description'] as String,
      imageUrl: attributes['imageUrl'] as String,
      videoUrl: attributes['videoUrl'] as String,
      latitude: (position['latitude'] as num).toDouble(),
      longitude: (position['longitude'] as num).toDouble(),
    );
  }

  final String id;
  final String title;

  /// Plain text with line breaks.
  final String description;
  final String imageUrl;
  final String videoUrl;
  final double latitude;
  final double longitude;
}

/// A resource of type `comments`.
class Comment {
  const Comment({
    required this.id,
    required this.videoId,
    required this.name,
    required this.text,
  });

  factory Comment.fromResource(Map<String, dynamic> resource) {
    _expectType(resource, 'comments');
    final attributes = resource['attributes'] as Map<String, dynamic>;
    final relationships = resource['relationships'] as Map<String, dynamic>;
    final video = relationships['video'] as Map<String, dynamic>;
    return Comment(
      id: resource['id'] as String,
      videoId: (video['data'] as Map<String, dynamic>)['id'] as String,
      name: attributes['name'] as String,
      text: attributes['text'] as String,
    );
  }

  /// The longest a name and a text can be, in Unicode characters.
  static const maxName = 50;
  static const maxText = 1000;

  final String id;
  final String videoId;
  final String name;

  /// Plain text: never to be shown as HTML.
  final String text;
}

void _expectType(Map<String, dynamic> resource, String type) {
  if (resource['type'] != type) {
    throw FormatException('expected a resource of type $type');
  }
}
