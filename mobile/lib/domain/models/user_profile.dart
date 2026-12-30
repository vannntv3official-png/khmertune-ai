class CreditTransaction {
  const CreditTransaction({
    required this.id,
    required this.amount,
    required this.reason,
    this.songId,
    required this.createdAt,
  });

  final String id;
  final int amount;
  final String reason;
  final String? songId;
  final DateTime createdAt;

  factory CreditTransaction.fromJson(Map<String, dynamic> json) {
    return CreditTransaction(
      id: (json['id'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      reason: (json['reason'] ?? '').toString(),
      songId: json['song_id'] as String?,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.userId,
    this.email,
    required this.displayName,
    required this.credits,
    required this.isDemoUser,
    required this.transactions,
  });

  final String userId;
  final String? email;
  final String displayName;
  final int credits;
  final bool isDemoUser;
  final List<CreditTransaction> transactions;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawTx = (json['transactions'] as List<dynamic>?) ?? const [];
    return UserProfile(
      userId: (json['user_id'] ?? '').toString(),
      email: json['email'] as String?,
      displayName: (json['display_name'] ?? 'Guest User').toString(),
      credits: (json['credits'] as num?)?.toInt() ?? 0,
      isDemoUser: json['is_demo_user'] as bool? ?? true,
      transactions: rawTx
          .whereType<Map<String, dynamic>>()
          .map(CreditTransaction.fromJson)
          .toList(),
    );
  }
}

class CreditPackage {
  const CreditPackage({
    required this.id,
    required this.credits,
    required this.priceUsd,
  });

  final String id;
  final int credits;
  final double priceUsd;

  factory CreditPackage.fromJson(Map<String, dynamic> json) {
    return CreditPackage(
      id: (json['id'] ?? '').toString(),
      credits: (json['credits'] as num?)?.toInt() ?? 0,
      priceUsd: (json['price_usd'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
