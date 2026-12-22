/// Baris tabel `profiles` dari server (sumber kebenaran peran & status akun).
class RemoteProfile {
  const RemoteProfile({
    required this.id,
    required this.role,
    required this.status,
    required this.fullName,
    required this.email,
    this.whatsapp,
    this.address,
    this.defaultLat,
    this.defaultLon,
    this.restrictionReason,
  });

  factory RemoteProfile.fromRow(Map<String, dynamic> row) {
    double? d(Object? v) => v == null ? null : (v as num).toDouble();
    return RemoteProfile(
      id: row['id'] as String,
      role: (row['role'] as String?) ?? 'customer',
      status: (row['status'] as String?) ?? 'active',
      fullName: (row['full_name'] as String?) ?? '',
      email: (row['email'] as String?) ?? '',
      whatsapp: row['whatsapp'] as String?,
      address: row['address'] as String?,
      defaultLat: d(row['default_lat']),
      defaultLon: d(row['default_lon']),
      restrictionReason: row['restriction_reason'] as String?,
    );
  }

  final String id;

  /// 'customer' | 'mitra' | 'admin' — dari server.
  final String role;

  /// 'active' | 'restricted'
  final String status;
  final String fullName;
  final String email;
  final String? whatsapp;
  final String? address;
  final double? defaultLat;
  final double? defaultLon;
  final String? restrictionReason;

  bool get isRestricted => status == 'restricted';
}
