class ReservationRequest {
  final String restaurantId;
  final String restaurantName;
  final String city;
  final DateTime scheduledAt;
  final int guests;
  final String contact;
  final String? guestName;
  final String? note;
  final bool depositPaid;
  final double depositAmount;

  ReservationRequest({
    required this.restaurantId,
    required this.restaurantName,
    required this.city,
    required this.scheduledAt,
    required this.guests,
    required this.contact,
    this.guestName,
    this.note,
    this.depositPaid = false,
    this.depositAmount = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'city': city,
      'scheduledAt': scheduledAt.toIso8601String(),
      'guests': guests,
      'contact': contact,
      'depositPaid': depositPaid,
      'depositAmount': depositAmount,
      if (guestName != null && guestName!.isNotEmpty) 'guestName': guestName,
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }
}
