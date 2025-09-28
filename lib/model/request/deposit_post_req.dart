// To parse this JSON data, do
//
//     final depositPostReq = depositPostReqFromJson(jsonString);

import 'dart:convert';

DepositPostReq depositPostReqFromJson(String str) =>
    DepositPostReq.fromJson(json.decode(str));

String depositPostReqToJson(DepositPostReq data) => json.encode(data.toJson());

class DepositPostReq {
  int amount;

  DepositPostReq({required this.amount});

  factory DepositPostReq.fromJson(Map<String, dynamic> json) =>
      DepositPostReq(amount: json["amount"]);

  Map<String, dynamic> toJson() => {"amount": amount};
}
