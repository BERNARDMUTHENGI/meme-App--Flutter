import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/progress.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'file_compressor.dart';
import '../constants.dart'; // <-- Import your constants here

class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});

  @override
  _ProfileEditPageState createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController bioController = TextEditingController();
  User? _user;
  String? _bio;
  String? _username;
  File? _profilePic;
  final _picker = ImagePicker();

  @override
  void initState() {
    _user = FirebaseAuth.instance.currentUser;
    _loadProfile();
    super.initState();
  }

  Future<void> changeProfilePicture() async {
    final XFile? selectedImage =
    await _picker.pickImage(source: ImageSource.gallery);
    if (selectedImage != null) {
      setState(() {
        _profilePic = File(selectedImage.path);
        _compressImage();
        Fluttertoast.showToast(
            msg: "Image selected.", toastLength: Toast.LENGTH_SHORT);
      });
    }
  }

  Future<void> _compressImage() async {
    if (_profilePic != null) {
      File image = await Compressor().compressImage(_profilePic!);
      setState(() {
        _profilePic = image;
      });
    }
  }

  Future<void> _saveProfileChanges(
      BuildContext context, String username, String bio) async {
    if (_user != null) {
      String userID = _user!.uid;
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

      try {
        if (_profilePic != null || username.isNotEmpty || bio.isNotEmpty) {
          Progress().showLoadingDialog("Updating...");
          if (_profilePic != null) {
            int timeInMillis = DateTime.now().millisecondsSinceEpoch;
            final storageRef = FirebaseStorage.instance
                .ref("Images/$userID/Avatar/${timeInMillis}_image.jpg");
            await storageRef.putFile(_profilePic!);

            String imageUri = await storageRef.getDownloadURL();
            await userRef.child(_user!.uid).child("imageUri").set(imageUri);
            Fluttertoast.showToast(
                msg: "Picture updated", toastLength: Toast.LENGTH_SHORT);
          }
          if (username.isNotEmpty) {
            await userRef.child(userID).child("username").set(username);
            Fluttertoast.showToast(
                msg: "Username updated.", toastLength: Toast.LENGTH_SHORT);
          }
          if (bio.isNotEmpty) {
            await userRef.child(userID).child("bio").set(bio);
            Fluttertoast.showToast(
                msg: "Bio updated.", toastLength: Toast.LENGTH_SHORT);
          }
          Navigator.of(navigatorKey.currentContext!).pop();
        }
      } on FirebaseException catch (e) {
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(msg: "Error occurred $e",
            toastLength: Toast.LENGTH_SHORT);
      }
    } else {
      Fluttertoast.showToast(
          msg: "Are you logged in?.", toastLength: Toast.LENGTH_SHORT);
    }
  }

  Future<void> _loadProfile() async {
    if (_user != null) {
      String userID = _user!.uid;
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
      userRef.child(userID).onValue.listen((DatabaseEvent event) {
        final data = event.snapshot;
        if (data.exists) {
          if (data.hasChild("bio")) {
            _bio = data.child("bio").value.toString();
            bioController.text = _bio!;
          }
          _username = data.child("username").value.toString();
          usernameController.text = _username!;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use your buttonColor for the AppBar background,
      // and textColor for the title's text:
      appBar: AppBar(
        title: Text(
          "Edit Profile",
          style: appBarTextStyle.copyWith(
            // If you want a bigger or different style:
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: buttonColor,
        iconTheme: const IconThemeData(color: textColor),
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            // Profile Picture Section
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey[300],
                    child: _profilePic != null
                        ? ClipOval(
                      child: Image.file(
                        _profilePic!,
                        fit: BoxFit.cover,
                        width: 100,
                        height: 100,
                      ),
                    )
                        : const Icon(Icons.person, size: 50),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: InkWell(
                      onTap: changeProfilePicture,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: buttonColor,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(8.0),
                        child: const Icon(Icons.edit, color: Colors.white, size: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Username Field
            TextField(
              controller: usernameController,
              decoration: InputDecoration(
                labelText: "Username",
                labelStyle: TextStyle(color: Colors.grey[700]),
                filled: true,
                fillColor: Colors.white,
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
                contentPadding:
                const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              ),
            ),
            const SizedBox(height: 16),

            // Bio Field
            TextField(
              controller: bioController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: "Bio",
                labelStyle: TextStyle(color: Colors.grey[700]),
                filled: true,
                fillColor: Colors.white,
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
                contentPadding:
                const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              ),
              style: const TextStyle(color: Colors.black),
            ),
            const SizedBox(height: 24),

            // Save Button
            ElevatedButton(
              onPressed: () {
                _saveProfileChanges(
                    context, usernameController.text, bioController.text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonColor,
                padding:
                const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 5,
                shadowColor: Colors.black.withOpacity(0.2),
              ),
              child: const Text(
                "Save Changes",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
