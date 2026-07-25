// model/PujaLiveStartResponse.dart
class PujaLiveStartResponse {
  final bool status;
  final String message;
  final String channelId;
  final String agoraToken;

  PujaLiveStartResponse({
    required this.status,
    required this.message,
    required this.channelId,
    required this.agoraToken,
  });

  factory PujaLiveStartResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    return PujaLiveStartResponse(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      channelId: data['channel_id']?.toString() ?? '',
      agoraToken: data['agora_token']?.toString() ?? '',
    );
  }
}