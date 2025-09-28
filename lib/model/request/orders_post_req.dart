// To parse this JSON data, do
//
//     final ordersPostReq = ordersPostReqFromJson(jsonString);

import 'dart:convert';

OrdersPostReq ordersPostReqFromJson(String str) =>
    OrdersPostReq.fromJson(json.decode(str));

String ordersPostReqToJson(OrdersPostReq data) => json.encode(data.toJson());

class OrdersPostReq {
  int userId;
  int lottoId;

  OrdersPostReq({required this.userId, required this.lottoId});

  factory OrdersPostReq.fromJson(Map<String, dynamic> json) =>
      OrdersPostReq(userId: json["user_id"], lottoId: json["lotto_id"]);

  Map<String, dynamic> toJson() => {"user_id": userId, "lotto_id": lottoId};
}
