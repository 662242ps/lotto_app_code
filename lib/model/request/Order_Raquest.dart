// To parse this JSON data, do
//
//     final OrderRaquest = OrderRaquestFromJson(jsonString);

import 'dart:convert';

OrderRaquest OrderRaquestFromJson(String str) =>
    OrderRaquest.fromJson(json.decode(str));

String OrderRaquestToJson(OrderRaquest data) => json.encode(data.toJson());

class OrderRaquest {
  int orderId;

  OrderRaquest({required this.orderId});

  factory OrderRaquest.fromJson(Map<String, dynamic> json) =>
      OrderRaquest(orderId: json["order_id"]);

  Map<String, dynamic> toJson() => {"order_id": orderId};
}
