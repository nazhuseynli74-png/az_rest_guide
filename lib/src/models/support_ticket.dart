class SupportTicketMessage {
  const SupportTicketMessage({
    required this.id,
    required this.author,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String message;
  final DateTime createdAt;

  factory SupportTicketMessage.fromJson(Map<String, dynamic> json) {
    return SupportTicketMessage(
      id: json['id'] as String? ?? '',
      author: json['author'] as String? ?? 'user',
      message: json['message'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'author': author,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
  };
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.orderId,
    required this.restaurantId,
    required this.orderTitle,
    required this.type,
    required this.message,
    required this.status,
    required this.createdAt,
    this.userId = '',
    this.conversation = const [],
    this.lastUpdatedAt,
  });

  final String id;
  final String orderId;
  final String restaurantId;
  final String orderTitle;
  final String type;
  final String message;
  final String status;
  final DateTime createdAt;
  final String userId;
  final List<SupportTicketMessage> conversation;
  final DateTime? lastUpdatedAt;

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      restaurantId: json['restaurantId'] as String? ?? '',
      orderTitle: json['orderTitle'] as String? ?? '',
      type: json['type'] as String? ?? 'help',
      message: json['message'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      createdAt: DateTime.parse(json['createdAt'] as String),
      userId: json['userId'] as String? ?? '',
      conversation: (json['conversation'] as List<dynamic>? ?? const [])
          .map((entry) => SupportTicketMessage.fromJson(entry as Map<String, dynamic>))
          .toList(),
      lastUpdatedAt: json['lastUpdatedAt'] == null
          ? null
          : DateTime.parse(json['lastUpdatedAt'] as String),
    );
  }

  SupportTicket copyWith({
    String? id,
    String? orderId,
    String? restaurantId,
    String? orderTitle,
    String? type,
    String? message,
    String? status,
    DateTime? createdAt,
    String? userId,
    List<SupportTicketMessage>? conversation,
    DateTime? lastUpdatedAt,
  }) {
    return SupportTicket(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      restaurantId: restaurantId ?? this.restaurantId,
      orderTitle: orderTitle ?? this.orderTitle,
      type: type ?? this.type,
      message: message ?? this.message,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      conversation: conversation ?? this.conversation,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'orderId': orderId,
    'restaurantId': restaurantId,
    'orderTitle': orderTitle,
    'type': type,
    'message': message,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
    'userId': userId,
    'conversation': conversation.map((entry) => entry.toJson()).toList(),
    'lastUpdatedAt': lastUpdatedAt?.toIso8601String(),
  };
}
