// To parse this JSON data, do
//
//     final resetRequest = resetRequestFromJson(jsonString);

import 'dart:convert';

ResetRequest resetRequestFromJson(String str) =>
    ResetRequest.fromJson(json.decode(str));

String resetRequestToJson(ResetRequest data) => json.encode(data.toJson());

class ResetRequest {
  int id;

  ResetRequest({required this.id});

  factory ResetRequest.fromJson(Map<String, dynamic> json) =>
      ResetRequest(id: json["id"]);

  Map<String, dynamic> toJson() => {"id": id};
}
