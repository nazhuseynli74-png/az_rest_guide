class Review {
  final String id;
  final String reviewer;
  final String comment;
  final int rating;
  final DateTime createdAt;
  final List<String> imageUrls;
  final int likes;
  final bool verifiedVisit;
  final String verificationLabel;
  final String reservationId;
  final String ownerReply;
  final DateTime? ownerReplyAt;

  Review({
    this.id = '',
    required this.reviewer,
    required this.comment,
    required this.rating,
    required this.createdAt,
    this.imageUrls = const [],
    this.likes = 0,
    this.verifiedVisit = false,
    this.verificationLabel = '',
    this.reservationId = '',
    this.ownerReply = '',
    this.ownerReplyAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id'] as String? ?? '',
        reviewer: json['reviewer'] as String,
        comment: json['comment'] as String,
        rating: json['rating'] as int,
        createdAt: DateTime.parse(json['createdAt'] as String),
        imageUrls: (json['imageUrls'] as List<dynamic>?)
                ?.map((entry) => entry as String)
                .toList() ??
            const [],
        likes: json['likes'] as int? ?? 0,
        verifiedVisit: json['verifiedVisit'] as bool? ?? false,
        verificationLabel: json['verificationLabel'] as String? ?? '',
        reservationId: json['reservationId'] as String? ?? '',
        ownerReply: json['ownerReply'] as String? ?? '',
        ownerReplyAt: (json['ownerReplyAt'] as String?) == null
            ? null
            : DateTime.tryParse(json['ownerReplyAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'reviewer': reviewer,
        'comment': comment,
        'rating': rating,
        'createdAt': createdAt.toIso8601String(),
        'imageUrls': imageUrls,
        'likes': likes,
        'verifiedVisit': verifiedVisit,
        'verificationLabel': verificationLabel,
        'reservationId': reservationId,
        'ownerReply': ownerReply,
        if (ownerReplyAt != null) 'ownerReplyAt': ownerReplyAt!.toIso8601String(),
      };
}
