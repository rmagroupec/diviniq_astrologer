import 'dart:convert';
import 'dart:io';
import 'package:astrologer_app/model/OfferListModel.dart';
import 'package:astrologer_app/service/apiClient.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Liveservice {
  final ApiClient _apiClient = ApiClient();
Future<void> getLiveList() async {
  // Add 'return' before the client call
  final response = await _apiClient.get(
    "astrologer_api/galary_list", 
    
    isAuthRequired: true
  );
  print(response.body);
  // return AstrologerProfileResponse.fromJson(jsonDecode(response.body));
}
Future<OfferListResponse> GetOfferList() async {
  final response = await _apiClient.get(
    "astrologer_api/offer_list",
    isAuthRequired: true,
  );
  print("OfferList: ${response.body}");
  return OfferListResponse.fromJson(jsonDecode(response.body));
}
Future<bool> addGallery(List<File> files) async {
  try {
    final response = await _apiClient.uploadFiles(
      "astrologer_api/add_galary",
      files,
      isAuthRequired: true,
    );
    final body = jsonDecode(response.body);
    print("addGallery: $body");
    return body['status'] == true;
  } catch (e) {
    print("❌ addGallery error: $e");
    return false;
  }
}

}