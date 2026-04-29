import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/alertDialog.dart';
import 'package:memes_app/views/login.dart';
import 'package:memes_app/views/memeModel.dart';
import 'package:memes_app/views/progress.dart';
import 'package:memes_app/views/text_meme.dart';
import 'package:memes_app/interstitial_ads.dart';
import 'dart:io';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:memes_app/views/file_compressor.dart';

import '../constants.dart';


class AddMemePage extends StatefulWidget {
  const AddMemePage({super.key});

  @override
  _AddMemePageState createState() => _AddMemePageState();
}

class _AddMemePageState extends State<AddMemePage> {
  File? _media; // Can be either image or video
  VideoPlayerController? _videoController;
  TextEditingController captionController = TextEditingController();
  final _picker = ImagePicker();
  String? _mediaType;
  User? _user;
  String? _path;

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
  }

  Future<void> _compressImage() async {
    if (_media != null) {
      File image = await Compressor().compressImage(_media!);
      CroppedFile? croppedFile = await Global().cropImage(image);
      if (croppedFile != null) {
        setState(() {
          _media = File(croppedFile.path);
        });
      }
    }
  }

  Future<void> _compressVideo() async {
    if (_path != null) {
      File? video = await Compressor().compressVideo(_path!);
      if (video != null) {
        setState(() {
          _media = video;
          _videoController = VideoPlayerController.file(_media!);
        });
        await _videoController!.initialize();
        setState(() {
          _videoController!.play();
        });
      }
    }
  }

  Future<void> _openMediaPicker() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,  // Explicit white background
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 10,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Meme Type',
                  style: contentTextStyle.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(color: buttonColor),
                ListTile(
                  leading: const Icon(Icons.text_fields, color: buttonColor),
                  title: const Text(
                    'Text Only',
                    style: contentTextStyle, // Dark text
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const TextMemePage()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image, color: buttonColor),
                  title: const Text(
                    'Image/Text',
                    style: contentTextStyle, // Dark text
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? selectedImage =
                    await _picker.pickImage(source: ImageSource.gallery);
                    if (selectedImage != null) {
                      setState(() {
                        _media = File(selectedImage.path);
                        _compressImage();
                        _mediaType = "image";
                      });
                    }
                  },
                ),
                // For future expansion (video)
                /*
                ListTile(
                  leading: Icon(Icons.videocam, color: buttonColor),
                  title: Text('Video', style: contentTextStyle),
                  onTap: () async {
                    Navigator.pop(context);
                    final XFile? selectedVideo =
                        await _picker.pickVideo(source: ImageSource.gallery);
                    if (selectedVideo != null) {
                      setState(() {
                        _media = File(selectedVideo.path);
                        _path = selectedVideo.path;
                        _mediaType = "video";
                      });
                      await _compressVideo();
                    }
                  },
                ),
                */
              ],
            ),
          ),
        );
      },
    );
  }

  _uploadMeme(String? caption) async {
    int timeInMillis = DateTime.now().millisecondsSinceEpoch;
    if (_user != null) {
      if (_media != null) {
        Progress().showLoadingDialog("Submitting meme");
        try {
          final storageRef = FirebaseStorage.instance.ref();
          Reference? memeRef;
          if (_mediaType == "image") {
            memeRef = storageRef
                .child("Memes/Images/image_${_user!.uid}_$timeInMillis");
          } else if (_mediaType == "video") {
            memeRef = storageRef
                .child("Memes/Videos/video_${_user!.uid}_$timeInMillis");
          }

          if (memeRef != null) {
            await memeRef.putFile(_media!);

            String memeUri = await memeRef.getDownloadURL();

            DatabaseReference memeDbRef =
            FirebaseDatabase.instance.ref("Memes");
            DatabaseReference userRef =
            FirebaseDatabase.instance.ref("Users");

            String? memeId = memeDbRef.push().key;

            if (memeId != null) {
              MemeModel memeModel = MemeModel(_user!.uid, memeUri,
                  timeInMillis.toString(), memeId, "$caption", 0, _mediaType!);

              await memeDbRef.child(memeId).set(memeModel.toMap());

              await userRef.child(_user!.uid).child("posts").update({
                memeId: {"memeId": memeId, "date": timeInMillis.toString()}
              });

              Navigator.of(navigatorKey.currentContext!).pop();

              Fluttertoast.showToast(
                  msg: "Meme uploaded.", toastLength: Toast.LENGTH_SHORT);
              InterstitialAdManager.showAd();
              setState(() {
                captionController.clear();
                _media = null;
                _mediaType = null;
                _videoController?.dispose();
                _videoController = null;
              });
            } else {
              Alert().showErrorDialog("Failed to generate Meme ID");
            }
          } else {
            Alert().showErrorDialog("Media type not determined");
          }
        } on FirebaseException catch (e) {
          Navigator.of(navigatorKey.currentContext!).pop();
          Alert().showErrorDialog("Database Error: $e");
        } catch (e) {
          Navigator.of(navigatorKey.currentContext!).pop();
          Alert().showErrorDialog("Something went wrong");
        }
      } else {
        Fluttertoast.showToast(
            msg: "Please select media to upload.",
            toastLength: Toast.LENGTH_SHORT);
      }
    } else {
      Fluttertoast.showToast(
          msg: "Login to continue.", toastLength: Toast.LENGTH_SHORT);
      Navigator.of(context).pop();
      showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Alert"),
              content: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.login, color: buttonColor),
                      title: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (BuildContext context) =>
                                  const LoginPage()));
                        },
                        child: const Text(
                          "Login Now",
                          style: TextStyle(color: buttonColor),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.cancel, color: Colors.redAccent),
                      title: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor, // Light grey background from constants
      appBar: AppBar(
        title: const Text(
          'Add Meme',
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        backgroundColor: buttonColor, // Blue appbar from constants
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: textColor),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(), // Dismiss keyboard
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Media Preview Section
                Container(
                  width: double.infinity,
                  height: 250,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade400,
                        blurRadius: 4,
                        offset: const Offset(2, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: _media != null
                        ? _media!.path.endsWith('.mp4')
                        ? _videoController != null &&
                        _videoController!.value.isInitialized
                        ? AspectRatio(
                      aspectRatio:
                      _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    )
                        : const Center(child: CircularProgressIndicator())
                        : Image.file(
                      _media!,
                      fit: BoxFit.cover,
                    )
                        : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.image,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "No Media Selected",
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // Add Meme Button
                ElevatedButton.icon(
                  onPressed: _openMediaPicker,
                  icon: const Icon(Icons.add_a_photo, size: 28),
                  label: const Text(
                    'Add Meme',
                    style: TextStyle(fontSize: 18, color: textColor),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: textColor,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 5,
                  ),
                ),
                const SizedBox(height: 30),

                // Caption TextField
                TextField(
                  controller: captionController,
                  maxLines: null,
                  style: contentTextStyle, // Use dark text for typed input
                  decoration: InputDecoration(
                    hintText: "Add Caption",
                    hintStyle: contentTextStyle.copyWith(
                      color: Colors.grey[600],
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.text_fields, color: buttonColor),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: buttonColor, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: borderColor, width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 20),
                  ),
                ),
                const SizedBox(height: 20),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _uploadMeme(captionController.text);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: textColor,
                      padding:
                      const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                    child: const Text(
                      'Submit',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
