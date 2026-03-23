class ReservationRecord {
  const ReservationRecord({
    required this.id,
    required this.restaurantId,
    required this.restaurantName,
    required this.city,
    required this.scheduledAt,
    required this.guests,
    required this.contact,
    required this.createdAt,
    this.guestName = '',
    this.note = '',
    this.status = 'confirmed',
    this.depositPaid = false,
    this.depositAmount = 0,
    this.qrCodeToken = '',
    this.checkedInAt,
  });

  final String id;
  final String restaurantId;
  final String restaurantName;
  final String city;
  final DateTime scheduledAt;
  final int guests;
  final String contact;
  final String guestName;
  final String note;
  final String status;
  final DateTime createdAt;
  final bool depositPaid;
  final double depositAmount;
  final String qrCodeToken;
  final DateTime? checkedInAt;

  factory ReservationRecord.fromJson(Map<String, dynamic> json) {
    return ReservationRecord(
      id: json['id'] as String,
      restaurantId: json['restaurantId'] as String,
      restaurantName: json['restaurantName'] as String? ?? '',
      city: json['city'] as String? ?? '',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      guests: json['guests'] as int,
      contact: json['contact'] as String,
      guestName: json['guestName'] as String? ?? '',
      note: json['note'] as String? ?? '',
      status: json['status'] as String? ?? 'confirmed',
      createdAt: DateTime.parse(json['createdAt'] as String),
      depositPaid: json['depositPaid'] as bool? ?? false,
      depositAmount: (json['depositAmount'] as num?)?.toDouble() ?? 0,
      qrCodeToken: json['qrCodeToken'] as String? ?? '',
      checkedInAt: (json['checkedInAt'] as String?) == null
          ? null
          : DateTime.tryParse(json['checkedInAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'restaurantId': restaurantId,
    'restaurantName': restaurantName,
    'city': city,
    'scheduledAt': scheduledAt.toIso8601String(),
    'guests': guests,
    'contact': contact,
    'guestName': guestName,
    'note': note,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
    'depositPaid': depositPaid,
    'depositAmount': depositAmount,
    'qrCodeToken': qrCodeToken,
    if (checkedInAt != null) 'checkedInAt': checkedInAt!.toIso8601String(),
  };

  ReservationRecord copyWith({
    String? id,
    String? restaurantId,
    String? restaurantName,
    String? city,
    DateTime? scheduledAt,
    int? guests,
    String? contact,
    String? guestName,
    String? note,
    String? status,
    DateTime? createdAt,
    bool? depositPaid,
    double? depositAmount,
    String? qrCodeToken,
    Object? checkedInAt = _unset,
  }) {
    return ReservationRecord(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      city: city ?? this.city,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      guests: guests ?? this.guests,
      contact: contact ?? this.contact,
      guestName: guestName ?? this.guestName,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      depositPaid: depositPaid ?? this.depositPaid,
      depositAmount: depositAmount ?? this.depositAmount,
      qrCodeToken: qrCodeToken ?? this.qrCodeToken,
      checkedInAt: identical(checkedInAt, _unset)
          ? this.checkedInAt
          : checkedInAt as DateTime?,
    );
  }
}

const Object _unset = Object();
