class LoginResponse {
  LoginResponse({
    this.refresh,
    this.access,
    this.userId,
    this.email,
    this.username,
  });

  final String? refresh;
  final String? access;
  final int? userId;
  final String? email;
  final String? username;

  LoginResponse copyWith({
    String? refresh,
    String? access,
    int? userId,
    String? email,
    String? username,
  }) {
    return LoginResponse(
      refresh: refresh ?? this.refresh,
      access: access ?? this.access,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      username: username ?? this.username,
    );
  }

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      refresh: json["refresh"],
      access: json["access"],
      userId: json["user_id"],
      email: json["email"],
      username: json["username"],
    );
  }

  Map<String, dynamic> toJson() => {
        "refresh": refresh,
        "access": access,
        "user_id": userId,
        "email": email,
        "username": username,
      };
}
