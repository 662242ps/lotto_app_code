// To parse this JSON data, do
//
//     final rewardRasponse = rewardRasponseFromJson(jsonString);

import 'dart:convert';

RewardRasponse rewardRasponseFromJson(String str) =>
    RewardRasponse.fromJson(json.decode(str));

String rewardRasponseToJson(RewardRasponse data) => json.encode(data.toJson());

class RewardRasponse {
  String message;
  int rewardId;
  DateTime date;
  List<Reward> rewards;

  RewardRasponse({
    required this.message,
    required this.rewardId,
    required this.date,
    required this.rewards,
  });

  factory RewardRasponse.fromJson(Map<String, dynamic> json) => RewardRasponse(
    message: json["message"],
    rewardId: json["reward_id"],
    date: DateTime.parse(json["date"]),
    rewards: List<Reward>.from(json["rewards"].map((x) => Reward.fromJson(x))),
  );

  Map<String, dynamic> toJson() => {
    "message": message,
    "reward_id": rewardId,
    "date": date.toIso8601String(),
    "rewards": List<dynamic>.from(rewards.map((x) => x.toJson())),
  };
}

class Reward {
  String name;
  int tier;
  int amount;
  dynamic winning;

  Reward({
    required this.name,
    required this.tier,
    required this.amount,
    required this.winning,
  });

  factory Reward.fromJson(Map<String, dynamic> json) => Reward(
    name: json["name"],
    tier: json["tier"],
    amount: json["amount"],
    winning: json["winning"],
  );

  Map<String, dynamic> toJson() => {
    "name": name,
    "tier": tier,
    "amount": amount,
    "winning": winning,
  };
}
