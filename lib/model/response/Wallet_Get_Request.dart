// To parse this JSON data, do
//
//     final walletGetRequest = walletGetRequestFromJson(jsonString);

import 'dart:convert';

WalletGetRequest walletGetRequestFromJson(String str) =>
    WalletGetRequest.fromJson(json.decode(str));

String walletGetRequestToJson(WalletGetRequest data) =>
    json.encode(data.toJson());

class WalletGetRequest {
  int userId;
  String wallet;

  WalletGetRequest({required this.userId, required this.wallet});

  factory WalletGetRequest.fromJson(Map<String, dynamic> json) =>
      WalletGetRequest(userId: json["user_id"], wallet: json["wallet"]);

  Map<String, dynamic> toJson() => {"user_id": userId, "wallet": wallet};
}
