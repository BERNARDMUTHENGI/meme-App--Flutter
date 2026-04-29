import 'dart:io';

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:memes_app/auth.dart';
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
const bool debug = false;
typedef CallBackAction = void Function(bool isSuccess, String message);
Auth auth = Auth();
class Global{
  String generateHash(dynamic data) {
    // Convert the data to a JSON string representation
    String jsonString = json.encode(data);
    // Generate an MD5 hash from the JSON string
    var bytes = utf8.encode(jsonString);
    var digest = md5.convert(bytes);

    return digest.toString(); // Return the hash as a string
  }

  String millisToDate(String date){
    int memeDateMillis = int.tryParse(date) ?? 0;
    DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(memeDateMillis);

    // Format the DateTime to a readable string (e.g., using the intl package)
    String formattedDate = "${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} "
        "${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}";
  return formattedDate;
  }

  Future<CroppedFile?> cropImage(File? pickedFile) async {
    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 100,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Edit Image',
            toolbarColor: Colors.deepOrange,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPresetCustom(),
            ],
          ),
          IOSUiSettings(
            title: 'Cropper',
            aspectRatioPresets: [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPresetCustom(),
            ],
          ),
          WebUiSettings(
            context: navigatorKey.currentContext!,
            presentStyle: WebPresentStyle.dialog,
            size: const CropperSize(
              width: 520,
              height: 520,
            ),
          ),
        ],
      );
      return croppedFile;
    }
    return null;
  }
}
class CropAspectRatioPresetCustom implements CropAspectRatioPresetData {
  @override
  (int, int)? get data => (2, 3);

  @override
  String get name => '2x3 (customized)';
}