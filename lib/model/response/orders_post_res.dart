// To parse this JSON data, do
//
//     final ordersPostRes = ordersPostResFromJson(jsonString);

import 'dart:convert';

OrdersPostRes ordersPostResFromJson(String str) =>
    OrdersPostRes.fromJson(json.decode(str));

String ordersPostResToJson(OrdersPostRes data) => json.encode(data.toJson());

class OrdersPostRes {
  int? userId;
  int? lottoId;
  String? message; // ✅ เผื่อ API ส่งข้อความกลับมาแทนตัวเลข

  OrdersPostRes({this.userId, this.lottoId, this.message});

  factory OrdersPostRes.fromJson(Map<String, dynamic> json) => OrdersPostRes(
    userId: json["user_id"] != null
        ? int.tryParse(json["user_id"].toString())
        : null,
    lottoId: json["lotto_id"] != null
        ? int.tryParse(json["lotto_id"].toString())
        : null,
    message: json["message"], // ✅ เผื่อ API ส่ง { "message": "success" }
  );

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "lotto_id": lottoId,
    "message": message,
  };
}
