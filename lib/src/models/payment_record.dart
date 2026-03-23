class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.type,
    required this.status,
    required this.createdAt,
    this.reference = '',
    this.metadata = const {},
  });

  final String id;
  final String title;
  final double amount;
  final String currency;
  final String type;
  final String status;
  final DateTime createdAt;
  final String reference;
  final Map<String, dynamic> metadata;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: json['id'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'AZN',
      type: json['type'] as String? ?? 'general',
      status: json['status'] as String? ?? 'paid',
      createdAt: DateTime.parse(json['createdAt'] as String),
      reference: json['reference'] as String? ?? '',
      metadata: Map<String, dynamic>.from(json['metadata'] as Map? ?? const {}),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'currency': currency,
    'type': type,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
    'reference': reference,
    'metadata': metadata,
  };
}
