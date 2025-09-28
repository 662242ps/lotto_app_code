// To parse this JSON data, do
//
//     final withdrawPostReq = withdrawPostReqFromJson(jsonString);

import 'dart:convert';

WithdrawPostReq withdrawPostReqFromJson(String str) =>
    WithdrawPostReq.fromJson(json.decode(str));

String withdrawPostReqToJson(WithdrawPostReq data) =>
    json.encode(data.toJson());

class WithdrawPostReq {
  int amount;

  WithdrawPostReq({required this.amount});

  factory WithdrawPostReq.fromJson(Map<String, dynamic> json) =>
      WithdrawPostReq(amount: json["amount"]);

  Map<String, dynamic> toJson() => {"amount": amount};
}
