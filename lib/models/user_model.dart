class UserModel {
  final String id;
  final String name;
  final String? username;
  final String email;
  final String? avatarPath;
  final String? phone;
  final String? gender;
  final String? birthDate;
  final String? province;
  final String? city;
  final String? district;
  final String? subDistrict;
  final String? passwordHash;
  final String? noKk;
  final String? nik;

  const UserModel({
    required this.id,
    required this.name,
    this.username,
    required this.email,
    this.avatarPath,
    this.phone,
    this.gender,
    this.birthDate,
    this.province,
    this.city,
    this.district,
    this.subDistrict,
    this.passwordHash,
    this.noKk,
    this.nik,
  });

  /// Nama/username untuk teks sapaan di header Beranda (`"Hai, <greetingName>"`)
  String get greetingName {
    // 1. Prioritaskan username jika ada
    if (username != null && username!.trim().isNotEmpty) {
      return username!.trim();
    }
    // 2. Jika tidak ada username khusus, gunakan nama pengguna
    if (name.trim().isNotEmpty && name.trim().toLowerCase() != 'tamu') {
      return name.trim();
    }
    // 3. Jika nama kosong/tamu, gunakan bagian sebelum @ pada email
    if (email.trim().isNotEmpty) {
      return email.trim().split('@').first;
    }
    // 4. Fallback default
    return 'Pengguna';
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? username,
    String? email,
    String? avatarPath,
    String? phone,
    String? gender,
    String? birthDate,
    String? province,
    String? city,
    String? district,
    String? subDistrict,
    String? passwordHash,
    String? noKk,
    String? nik,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarPath: avatarPath ?? this.avatarPath,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      subDistrict: subDistrict ?? this.subDistrict,
      passwordHash: passwordHash ?? this.passwordHash,
      noKk: noKk ?? this.noKk,
      nik: nik ?? this.nik,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      if (username != null) 'username': username,
      'email': email,
      'avatarPath': avatarPath,
      'avatar_url': avatarPath,
      'photoUrl': avatarPath,
      'photo_url': avatarPath,
      'phone': phone,
      'gender': gender,
      'birthDate': birthDate,
      'province': province,
      'city': city,
      'district': district,
      'subDistrict': subDistrict,
      'passwordHash': passwordHash,
      if (noKk != null) 'no_kk': noKk,
      if (nik != null) 'nik': nik,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final rawUsername = (map['username'] ?? map['user_name'])?.toString();
    final rawName = (map['name'] ??
            map['nama'] ??
            map['fullName'] ??
            map['full_name'] ??
            map['displayName'] ??
            rawUsername ??
            '')
        .toString();

    return UserModel(
      id: map['id']?.toString() ?? '',
      name: rawName,
      username: rawUsername,
      email: map['email']?.toString() ?? '',
      avatarPath: (map['avatarPath'] ?? map['avatar_url'] ?? map['avatar'] ?? map['photoUrl'] ?? map['photo_url'] ?? map['foto'] ?? map['foto_url'])?.toString(),
      phone: (map['phone'] ?? map['nomor_telepon'] ?? map['no_hp'])?.toString(),
      gender: (map['gender'] ?? map['jenis_kelamin'] ?? map['jk'])?.toString(),
      birthDate: (map['birthDate'] ?? map['tanggal_lahir'] ?? map['tgl_lahir'])?.toString(),
      province: (map['province'] ?? map['provinsi'])?.toString(),
      city: (map['city'] ?? map['kota'] ?? map['kabupaten'])?.toString(),
      district: (map['district'] ?? map['kecamatan'])?.toString(),
      subDistrict: (map['subDistrict'] ?? map['kelurahan'] ?? map['desa'] ?? map['kelurahan_desa'])?.toString(),
      passwordHash: (map['passwordHash'] ?? map['password'])?.toString(),
      noKk: (map['no_kk'] ?? map['noKk'] ?? map['nomor_kk'] ?? map['nomorKk'] ?? map['kk'])?.toString(),
      nik: (map['nik'] ?? map['nik_ortu'] ?? map['nik_orangtua'] ?? map['nik_ibu'] ?? map['nomor_nik'] ?? map['nik_user'])?.toString(),
    );
  }
}
