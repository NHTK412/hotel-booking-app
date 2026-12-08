class AuthRegister {
  String name;
  String email;
  String phone;
  String password;
  String? otp;

  AuthRegister({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    this.otp,
  });

  AuthRegister copyWith({String? otp}) {
    return AuthRegister(
      name: name,
      email: email,
      phone: phone,
      password: password,
      otp: otp ?? this.otp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      if (otp != null && otp!.isNotEmpty) 'otp': otp,
    };
  }
}
