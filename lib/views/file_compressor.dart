import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image/image.dart' as img;
import 'package:memes_app/views/progress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import 'package:memes_app/global.dart';

class Compressor {
  Future<File> compressImage(File image) async {
    // Read the image as bytes asynchronously
    Progress().showLoadingDialog("Uploading");
    final bytes = await image.readAsBytes();

    // Decode the image to get the raw bytes
    img.Image? imageFile = img.decodeImage(Uint8List.fromList(bytes));

    if (imageFile == null) {
      Navigator.of(navigatorKey.currentContext!).pop();
      throw Exception('Unable to decode image');
    }

    // Resize the image (optional)
    img.Image resizedImage = img.copyResize(imageFile, width: 800);  // Resize image

    // Compress the image (80% quality)
    List<int> compressedBytes = img.encodeJpg(resizedImage, quality: 70);

    // Get the temporary directory
    final dir = await getTemporaryDirectory();

    // Create a new file path in the temp directory
    File compressedFile = File('${dir.path}/compressed_image.jpg');

    // Write the compressed bytes to the new file
    await compressedFile.writeAsBytes(compressedBytes);
    Navigator.of(navigatorKey.currentContext!).pop();

    return compressedFile;
  }
  Future<File?> compressVideo(String inputFilePath) async {
    // Compress the video and get the MediaInfo object
    Progress().showLoadingDialog("Uploading...");
    final MediaInfo? info = await VideoCompress.compressVideo(
      inputFilePath,
      quality: VideoQuality.MediumQuality,
      // Choose quality here
      includeAudio: true,
      deleteOrigin: false, // Keep original video file
    );

    // Check if compression was successful
    if (info != null) {
      Navigator.of(navigatorKey.currentContext!).pop();
      return File(info.path!); // Ensure the path is not null
    } else {
      Navigator.of(navigatorKey.currentContext!).pop();
      Fluttertoast.showToast(msg: "Video Compression failed");
      return null;
    }
  }
}