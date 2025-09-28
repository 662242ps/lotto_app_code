import 'dart:convert';

WithdrawPostRes withdrawPostResFromJson(String str) =>
    WithdrawPostRes.fromJson(json.decode(str));

String withdrawPostResToJson(WithdrawPostRes data) =>
    json.encode(data.toJson());

class WithdrawPostRes {
  String message;
  User user;

  WithdrawPostRes({required this.message, required this.user});

  factory WithdrawPostRes.fromJson(Map<String, dynamic> json) =>
      WithdrawPostRes(
        message: json["message"],
        user: User.fromJson(json["user"]),
      );

  Map<String, dynamic> toJson() => {"message": message, "user": user.toJson()};
}

class User {
  int userId;
  String name;
  String wallet;

  User({required this.userId, required this.name, required this.wallet});

  factory User.fromJson(Map<String, dynamic> json) =>
      User(userId: json["user_id"], name: json["name"], wallet: json["wallet"]);

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "name": name,
    "wallet": wallet,
  };
}
