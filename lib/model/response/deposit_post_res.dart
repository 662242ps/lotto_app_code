// To parse this JSON data, do
//
//     final depositPostRes = depositPostResFromJson(jsonString);

import 'dart:convert';

DepositPostRes depositPostResFromJson(String str) =>
    DepositPostRes.fromJson(json.decode(str));

String depositPostResToJson(DepositPostRes data) => json.encode(data.toJson());

class DepositPostRes {
  String message;
  User user;

  DepositPostRes({required this.message, required this.user});

  factory DepositPostRes.fromJson(Map<String, dynamic> json) => DepositPostRes(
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
