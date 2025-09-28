// To parse this JSON data, do
//
//     final mylottoPostRes = mylottoPostResFromJson(jsonString);

import 'dart:convert';

MylottotResponse MylottotResponseFromJson(String str) =>
    MylottotResponse.fromJson(json.decode(str));

String MylottotResponseToJson(MylottotResponse data) =>
    json.encode(data.toJson());

class MylottotResponse {
  String? message;
  int? total;
  List<Order>? orders;

  MylottotResponse({this.message, this.total, this.orders});

  factory MylottotResponse.fromJson(Map<String, dynamic> json) =>
      MylottotResponse(
        message: json["message"],
        total: json["total"] != null
            ? int.tryParse(json["total"].toString())
            : null,
        orders: json["orders"] != null
            ? List<Order>.from(json["orders"].map((x) => Order.fromJson(x)))
            : null,
      );

  Map<String, dynamic> toJson() => {
    "message": message,
    "total": total,
    "orders": orders != null
        ? List<dynamic>.from(orders!.map((x) => x.toJson()))
        : [],
  };
}

class Order {
  int? orderId;
  String? date;
  String? orderStatus;
  int? lottoId;
  String? number;
  String? price;
  String? lottoStatus;
  int? rewardId;
  String? rewardDate;

  Order({
    this.orderId,
    this.date,
    this.orderStatus,
    this.lottoId,
    this.number,
    this.price,
    this.lottoStatus,
    this.rewardId,
    this.rewardDate,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    orderId: json["order_id"] != null
        ? int.tryParse(json["order_id"].toString())
        : null,
    date: json["date"]?.toString(),
    orderStatus: json["order_status"]?.toString(),
    lottoId: json["lotto_id"] != null
        ? int.tryParse(json["lotto_id"].toString())
        : null,
    number: json["number"]?.toString(),
    price: json["price"]?.toString(),
    lottoStatus: json["lotto_status"]?.toString(),
    rewardId: json["reward_id"] != null
        ? int.tryParse(json["reward_id"].toString())
        : null,
    rewardDate: json["reward_date"]?.toString(),
  );

  Map<String, dynamic> toJson() => {
    "order_id": orderId,
    "date": date,
    "order_status": orderStatus,
    "lotto_id": lottoId,
    "number": number,
    "price": price,
    "lotto_status": lottoStatus,
    "reward_id": rewardId,
    "reward_date": rewardDate,
  };
}
