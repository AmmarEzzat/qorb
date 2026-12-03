import 'package:shafy/core/server/date_parsing.dart';

/// Outcome of evaluating whether a doctor / organization may use the app home.
enum AccessGate {
  /// Soft-deleted account; show deletion reason and allow re-register.
  deleted,

  /// Waiting for admin review / documents / contact.
  pendingReview,

  /// Explicitly rejected by admin.
  rejected,

  /// Suspended or deactivated.
  suspended,

  /// Subscription ended by admin or by end date.
  expired,

  /// Approved + active subscription — allow home.
  allowed,
}

class AccessDecision {
  final AccessGate gate;
  final String applicationStatus;
  final bool isApproved;
  final bool isActive;
  final bool? subscriptionActive;
  final DateTime? subscriptionEndDate;
  final String rejectionReason;
  final String? deletionReason;

  const AccessDecision({
    required this.gate,
    required this.applicationStatus,
    required this.isApproved,
    required this.isActive,
    required this.subscriptionActive,
    required this.subscriptionEndDate,
    required this.rejectionReason,
    this.deletionReason,
  });

  bool get isExpired => gate == AccessGate.expired;
  bool get canAccessHome => gate == AccessGate.allowed;
}

/// Pure access rules for doctors and medical organizations.
///
/// Important semantics:
/// - `subscriptionActive == false` means ended (dashboard or natural expire sync).
/// - Missing `subscriptionActive` on a *legacy approved* account is grandfathered
///   so existing live accounts are not locked out.
/// - New registrations must write `subscriptionActive: false` so they never look
///   "renewed" until the dashboard activates a plan.
abstract final class AccessEvaluator {
  static AccessDecision evaluate({
    required Map<String, dynamic>? data,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final map = data ?? const <String, dynamic>{};

    final isDeleted = map['isDeleted'] == true;
    final deletionReason = (map['deletionReason'] ?? '').toString();
    if (isDeleted) {
      return AccessDecision(
        gate: AccessGate.deleted,
        applicationStatus: 'deleted',
        isApproved: false,
        isActive: false,
        subscriptionActive: false,
        subscriptionEndDate: DateParsing.parse(map['subscriptionEndDate']),
        rejectionReason: '',
        deletionReason: deletionReason.isNotEmpty
            ? deletionReason
            : 'تم حذف هذا الحساب من قبل الإدارة.',
      );
    }

    final isApproved = map['isApproved'] == true;
    final isActive = map['isActive'] != false;
    final subscriptionActive = map['subscriptionActive'] is bool
        ? map['subscriptionActive'] as bool
        : null;
    final applicationStatus =
        (map['applicationStatus'] ?? 'pending').toString().trim();
    final rejectionReason = (map['rejectionReason'] ?? '').toString();
    final subEnd = DateParsing.parse(map['subscriptionEndDate']);

    // إذا كان تاريخ انتهاء الاشتراك في المستقبل (أي تم تجديده من الداشبورد)، يُسمح بالدخول فوراً
    final hasFutureEndDate = subEnd != null && subEnd.isAfter(clock);
    if (hasFutureEndDate && isActive) {
      return AccessDecision(
        gate: AccessGate.allowed,
        applicationStatus: 'approved',
        isApproved: true,
        isActive: true,
        subscriptionActive: true,
        subscriptionEndDate: subEnd,
        rejectionReason: '',
      );
    }

    final statusLower = applicationStatus.toLowerCase();
    final expiredByStatus = statusLower == 'expired';
    // New pending accounts write subscriptionActive:false — that is NOT expiry.
    // Expiry-by-flag only after the account was approved (dashboard ended plan).
    final expiredByFlag = subscriptionActive == false;
    final expiredByDate =
        subEnd != null && !subEnd.isAfter(clock); // endDate <= now

    final isExpired = expiredByStatus || expiredByFlag || expiredByDate;

    if (isExpired) {
      return AccessDecision(
        gate: AccessGate.expired,
        applicationStatus: 'expired',
        isApproved: isApproved,
        isActive: isActive,
        subscriptionActive: subscriptionActive,
        subscriptionEndDate: subEnd,
        rejectionReason: rejectionReason,
      );
    }

    if (statusLower == 'rejected') {
      return AccessDecision(
        gate: AccessGate.rejected,
        applicationStatus: applicationStatus,
        isApproved: isApproved,
        isActive: isActive,
        subscriptionActive: subscriptionActive,
        subscriptionEndDate: subEnd,
        rejectionReason: rejectionReason,
      );
    }

    if (!isActive || statusLower == 'suspended') {
      return AccessDecision(
        gate: AccessGate.suspended,
        applicationStatus:
            statusLower == 'suspended' ? applicationStatus : 'suspended',
        isApproved: isApproved,
        isActive: isActive,
        subscriptionActive: subscriptionActive,
        subscriptionEndDate: subEnd,
        rejectionReason: rejectionReason,
      );
    }

    final waitingStatuses = {
      'pending',
      'contacted',
      'negotiating',
      'awaitingdocuments',
    };
    if (!isApproved || waitingStatuses.contains(statusLower)) {
      return AccessDecision(
        gate: AccessGate.pendingReview,
        applicationStatus:
            applicationStatus.isEmpty ? 'pending' : applicationStatus,
        isApproved: isApproved,
        isActive: isActive,
        subscriptionActive: subscriptionActive,
        subscriptionEndDate: subEnd,
        rejectionReason: rejectionReason,
      );
    }

    // Approved path: require an explicit active subscription for new accounts.
    // Legacy approved accounts may still have null subscriptionActive.
    final hasActiveSubscription = subscriptionActive == true ||
        (subscriptionActive == null &&
            (statusLower == 'approved' || statusLower.isEmpty));

    if (!hasActiveSubscription) {
      return AccessDecision(
        gate: AccessGate.pendingReview,
        applicationStatus:
            applicationStatus.isEmpty ? 'pending' : applicationStatus,
        isApproved: isApproved,
        isActive: isActive,
        subscriptionActive: subscriptionActive,
        subscriptionEndDate: subEnd,
        rejectionReason: rejectionReason,
      );
    }

    return AccessDecision(
      gate: AccessGate.allowed,
      applicationStatus:
          applicationStatus.isEmpty ? 'approved' : applicationStatus,
      isApproved: isApproved,
      isActive: isActive,
      subscriptionActive: subscriptionActive,
      subscriptionEndDate: subEnd,
      rejectionReason: rejectionReason,
    );
  }

  /// Combines organization document + admin user document (org wins on dates).
  static AccessDecision evaluateOrganization({
    required Map<String, dynamic>? orgData,
    Map<String, dynamic>? adminUserData,
    DateTime? now,
  }) {
    final org = Map<String, dynamic>.from(orgData ?? const {});
    final user = adminUserData ?? const <String, dynamic>{};

    // Soft-delete on either side blocks access.
    if (org['isDeleted'] == true || user['isDeleted'] == true) {
      return evaluate(data: {
        ...user,
        ...org,
        'isDeleted': true,
        'deletionReason': org['deletionReason'] ?? user['deletionReason'],
      }, now: now);
    }

    final merged = <String, dynamic>{
      'isApproved': org['isApproved'] == true || user['isApproved'] == true,
      'isActive': org['isActive'] != false && user['isActive'] != false,
      'subscriptionActive': _mergeSubscriptionActive(org, user),
      'applicationStatus':
          org['applicationStatus'] ?? user['applicationStatus'] ?? 'pending',
      'rejectionReason': org['rejectionReason'] ?? user['rejectionReason'] ?? '',
      'subscriptionEndDate':
          org['subscriptionEndDate'] ?? user['subscriptionEndDate'],
      'isDeleted': false,
    };

    // Normalize bools written above for evaluator (isApproved already bool).
    return evaluate(data: {
      ...merged,
      'isApproved': merged['isApproved'] == true,
      'isActive': merged['isActive'] == true,
    }, now: now);
  }

  static bool? _mergeSubscriptionActive(
    Map<String, dynamic> org,
    Map<String, dynamic> user,
  ) {
    final orgVal = org['subscriptionActive'];
    final userVal = user['subscriptionActive'];
    if (orgVal == false || userVal == false) return false;
    if (orgVal == true || userVal == true) return true;
    return null;
  }
}
