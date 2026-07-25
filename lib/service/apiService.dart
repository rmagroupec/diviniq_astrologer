import 'dart:convert';

import 'package:astrologer_app/features/modal/PujaBookingModel.dart';
import 'package:astrologer_app/model/AstrolgerTransactionsModel.dart';
import 'package:astrologer_app/model/AstrologerGalleryModel.dart';
import 'package:astrologer_app/model/AstrologerGiftModel.dart';
import 'package:astrologer_app/model/AstrologerLiveEventsListModel.dart';
import 'package:astrologer_app/model/AstrologerWalletModel.dart'  as model;
import 'package:astrologer_app/model/AstrologerWalletModel.dart';
import 'package:astrologer_app/model/BankAccountRequestModel.dart';
import 'package:astrologer_app/model/PujaLiveStartResponse.dart';
import 'package:astrologer_app/model/NotificationModel.dart';
import 'package:astrologer_app/model/PriceIncreaseRequestModel.dart';
import 'package:astrologer_app/model/VideoCallHistoryModel.dart';
import 'package:astrologer_app/model/WaitingListResponseModel.dart';
import 'package:astrologer_app/model/WalletTransactionModal.dart';
import 'package:astrologer_app/model/WeeklyRankingModel.dart';
import 'package:astrologer_app/model/astrologerProfileModel.dart';
import 'package:astrologer_app/model/ratingListModel.dart';
import 'package:astrologer_app/service/localStorageService.dart';
import 'package:astrologer_app/service/notificationService.dart';
import 'package:astrologer_app/model/last_call_list_model.dart';
import 'package:http/http.dart' as http;
import 'package:astrologer_app/service/apiClient.dart';
import 'package:astrologer_app/model/LocationModel.dart';

class ApiService {
  final ApiClient _client = ApiClient();

  // Authenticated Call
  Future<bool> deductAmount(String channelId) async {
    final response = await _client.post("deduct-balance", {
      "channel_id": channelId,
    });
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['result'] == true;
    }
    return false;
  }

  // Unauthenticated Call (Example: Login)
  // Change Future<void> to Future<http.Response>
  Future<http.Response> login(String email, String pass) async {
    final token =
        NotificationService().fcmToken ??
        await NotificationService().getStoredToken();

    print(token);
    return await _client.post("astrologer_api/astrologer_login", {
      "email": email,
      "password": pass,
      "deviceToken": token,
      "deviceID": "testID",
      "deviceType": "android",
    }, isAuthRequired: false);
  }

 Future<LocationResponse> getCountryList() async {
  final response = await _client.post(
    'astrologer_api/location_list',
    {'countries_id': '0', 'states_id': '0'},
    isAuthRequired: false,
  );
  return LocationResponse.fromJson(jsonDecode(response.body));
}

// States of a country (states_id=0)
Future<LocationResponse> getStateList(String countriesId) async {
  final response = await _client.post(
    'astrologer_api/location_list',
    {'countries_id': countriesId, 'states_id': '0'},
    isAuthRequired: false,
  );
  return LocationResponse.fromJson(jsonDecode(response.body));
}

// Cities of a state
Future<LocationResponse> getCityList(String countriesId, String statesId) async {
  final response = await _client.post(
    'astrologer_api/location_list',
    {'countries_id': countriesId, 'states_id': statesId},
    isAuthRequired: false,
  );
  return LocationResponse.fromJson(jsonDecode(response.body));
}

  Future<AstrologerProfileResponse> get_astrologer_profile() async {
    final response = await _client.post(
      "astrologer_api/get_profile_astrologer",
      {},
      isAuthRequired: true,
    );
    print(response.body);
    return AstrologerProfileResponse.fromJson(jsonDecode(response.body));
  }

  Future<bool> updateAvailableStatus({
    bool? isChat,
    bool? isVoiceCall,
    bool? isVideoCall,
  }) async {
    final body = <String, dynamic>{};

    String toApiValue(bool value) => value ? 'on' : 'off';

    if (isChat != null) {
      body['is_chat'] = toApiValue(isChat);
    }
    if (isVoiceCall != null) {
      body['is_voice_call'] = toApiValue(isVoiceCall);
    }
    if (isVideoCall != null) {
      body['is_video_call'] = toApiValue(isVideoCall);
    }

    final response = await _client.post(
      "astrologer_api/profile_status_update",
      body,
      isAuthRequired: true,
    );
    print(response.body);
    final data = jsonDecode(response.body);
    print(data);
    return data['status'];
  }
  Future<LastCallListModel?> lastCallList() async {
  try {
    final response = await _client.post(
      'astrologer_api/last_call_list',
      {},
      isAuthRequired: true,
    );
    return LastCallListModel.fromJson(jsonDecode(response.body));
  } catch (e) {
    print('lastCallList error: $e');
    return null;
  }
}

  Future<AstrologerGalleryResponse> getGalleryList() async {
    final response = await _client.get(
      "astrologer_api/galary_list",

      isAuthRequired: true,
    );
    print(response.body);
    return AstrologerGalleryResponse.fromJson(jsonDecode(response.body));
  }

  Future<void> addGallery() async {
    final response = await _client.post(
      "astrologer_api/add_galary",
      {},
      isAuthRequired: true,
    );
    print(response.body);
    // return AstrologerProfileResponse.fromJson(jsonDecode(response.body));
  }

  Future<PoojaBookingResponse> getPujaBooking() async {
    final response = await _client.get(
      "astrologer_api/puja_bookings",

      isAuthRequired: true,
    );
    print(response.body);
    return PoojaBookingResponse.fromJson(jsonDecode(response.body));
  }

  Future<TransactionListResponse> getAstrologerTransactions() async {
    final response = await _client.post(
      "astrologer_api/astrologer_transactions",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return TransactionListResponse.fromJson(jsonDecode(response.body));
  }

 Future<RatingListResponse> getReviewList({String filter = 'all'}) async {
  try {
    // Passing the map directly as the second argument block
    final response = await _client.post(
      "astrologer_api/review_list",
      {
        "filter": filter,
      },
      isAuthRequired: true,
    );

    print("Review List Response: ${response.body}");
    return RatingListResponse.fromJson(jsonDecode(response.body));
  } catch (e) {
    print("Get review list network exception: $e");
    rethrow;
  }
}

  Future<ChatCallResponse> PriceIncreaseRequestList() async {
    final response = await _client.post(
      "astrologer_api/chat_call_request_list",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return ChatCallResponse.fromJson(jsonDecode(response.body));
  }

  Future<RatingListResponse> ChangePriceIncreaseRequest(
    Map<String, dynamic> data,
  ) async {
    final response = await _client.post(
      "astrologer_api/chat_call_request_list",
      data,

      isAuthRequired: true,
    );
    print(response.body);
    return RatingListResponse.fromJson(jsonDecode(response.body));
  }

  Future<BankAccResponse> AstroBankAccountList() async {
    
    final response = await _client.post(
      "astrologer_api/bank_acc_request_list",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return BankAccResponse.fromJson(jsonDecode(response.body));
  }

  Future<UserChatListResponse> WaitingUserList() async {
    final response = await _client.post(
      "astrologer_api/waiting_user_list",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return UserChatListResponse.fromJson(jsonDecode(response.body));
  }

  Future<AstrologerLiveListResponse> LiveEventsList() async {
    final response = await _client.post(
      "astrologer_api/astroLoger_live_list",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return AstrologerLiveListResponse.fromJson(jsonDecode(response.body));
  }
   Future<VideoCallHistoryResponse> VideoCallHistoryList(String chat_type) async {
   dynamic data = {"call_type":chat_type};
     print(data);
    final response = await _client.post(
      "astrologer_api/video_call_history",
      data,

      isAuthRequired: true,
    );
    print(response.body);
    return VideoCallHistoryResponse.fromJson(jsonDecode(response.body));
  }
   Future<WalletTransactionResponse> TransactionlHistoryList(dynamic chat_type) async {
 
 
    final response = await _client.post(
      "astrologer_api/astrologer_transactions",
      chat_type,

      isAuthRequired: true,
    );
    print(response.body);
    return WalletTransactionResponse.fromJson(jsonDecode(response.body));
  }
   Future<NotificationResponse> AstrologerNotificatinList() async {
 
 
    final response = await _client.post(
      "astrologer_api/astrologer_notifications",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return NotificationResponse.fromJson(jsonDecode(response.body));
  }

  Future<bool> updateReviewAction({
  required String reviewId,
  required String action, // Acceptable parameters: 'pin' | 'unpin' | 'flag'
}) async {
  try {
    final response = await _client.post(
      "astrologer_api/review_action",
      {
        "review_id": reviewId,
        "actionType": action,
      },
      isAuthRequired: true,
    );

    print("Review Action Response: ${response.body}");
    
    final Map<String, dynamic> responseData = jsonDecode(response.body);
    return responseData['status'] ?? false;
  } catch (e) {
    print("Review interaction exception: $e");
    return false;
  }
}
Future<model.TransactionListResponse1> GetAstrologerWalletTransaction() async {
  try {
    final response = await _client.post(
      "astrologer_api/astrologer_wallet_transaction",
      {},
      isAuthRequired: true,
    );

    print(response.body);

    return model.TransactionListResponse1.fromJson(jsonDecode(response.body));
  } catch (e) {
    print("Wallet transaction error: $e");
    rethrow;
  }

}
 
  Future<AstrologerWalletResponse> GetAstrologerWallet() async {
    final response = await _client.post(
      "astrologer_api/astrologer_wallet",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return AstrologerWalletResponse.fromJson(jsonDecode(response.body));
  }
  Future<WeeklyRankingResponse> GetAstrologerWeeklyEarning() async {
    final response = await _client.post(
      "astrologer_api/weekly_astromall_ranking",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return WeeklyRankingResponse.fromJson(jsonDecode(response.body));
  }

  // apiService.dart
Future<PujaLiveStartResponse> startPujaLive(String pujaBookingId) async {
  final response = await _client.post(
    "astrologer_api/puja_live_start",   // <-- correct endpoint, confirm exact path with backend
    {"puja_booking_id": pujaBookingId},
    isAuthRequired: true,
  );
  return PujaLiveStartResponse.fromJson(jsonDecode(response.body));
}
   Future<http.Response> UpdatePhoneNumberFunc(dynamic data) async {
    final response = await _client.post(
      "astrologer_api/astrologer_update_number",
      data,

      isAuthRequired: true,
    );
    print(response.body);
    return response;
  }
  Future<AstrologerGiftResponse> AstrologerGiftList() async {
    final response = await _client.post(
      "astrologer_api/astrolger_gifts",
      {},

      isAuthRequired: true,
    );
    print(response.body);
    return AstrologerGiftResponse.fromJson(jsonDecode(response.body));
  }

Future<String> TermsAndCondition(dynamic data) async {
    final response = await _client.get(
      "links/termandcondition",
     

      isAuthRequired: true,
    );
    print(response.body);
    return response.body;
  }
  Future<String> Logout() async {
    final response = await _client.post(
      "astrologer_api/astrologer_logout",
     {},

      isAuthRequired: true,
    );
   await  LocalStorageService().logout();
    print(response.body);
    return response.body;
  }
   Future<bool?> toggle(String userId) async {
    try {
   
      final resp = await _client.post(
      'astrologer_api/community_toggle_favourite',
       {'user_id': userId}
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (data['result'] == true) {
        return data['is_favourite'] as bool?;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
