// To parse this JSON data, do
//
//     final rewardRequest = rewardRequestFromJson(jsonString);

import 'dart:convert';

RewardRequest rewardRequestFromJson(String str) =>
    RewardRequest.fromJson(json.decode(str));

String rewardRequestToJson(RewardRequest data) => json.encode(data.toJson());

class RewardRequest {
  int id;
  String statusType;

  RewardRequest({required this.id, required this.statusType});

  factory RewardRequest.fromJson(Map<String, dynamic> json) =>
      RewardRequest(id: json["id"], statusType: json["statusType"]);

  Map<String, dynamic> toJson() => {"id": id, "statusType": statusType};
}
