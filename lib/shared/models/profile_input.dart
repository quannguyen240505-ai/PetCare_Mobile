class ProfileInput {
  const ProfileInput(this.fullName, this.phoneNumber, this.address);
  final String fullName;
  final String phoneNumber;
  final String? address;

  Map<String, Object?> toJson() => {
    'fullName': fullName,
    'phoneNumber': phoneNumber,
    'address': address,
  };
}

class NewAccountInput {
  const NewAccountInput(this.profile, this.username, this.email, this.password);
  final ProfileInput profile;
  final String username;
  final String email;
  final String password;

  Map<String, Object?> toJson() => {
    ...profile.toJson(),
    'username': username,
    'email': email,
    'password': password,
  };
}
