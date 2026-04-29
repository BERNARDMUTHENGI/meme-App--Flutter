import 'dart:io';
import 'package:memes_app/interstitial_ads.dart';
import 'package:social_sharing_plus/social_sharing_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/progress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';
import 'package:permission_handler/permission_handler.dart';

// Make sure to import your constants.dart file:
import '../constants.dart';

class SharePage extends StatefulWidget {
  final Map<String, dynamic> meme;
  const SharePage({super.key, required this.meme});

  @override
  SharePageState createState() => SharePageState();
}

class SharePageState extends State<SharePage> {
  late String memeLink;
  late String memeUri;
  late Map<String, dynamic> meme;

  User? user = FirebaseAuth.instance.currentUser;

  List<Map<String, dynamic>> friends = [];

  static const List<SocialPlatform> _platforms = SocialPlatform.values;

  @override
  void initState() {
    super.initState();
    meme = widget.meme;
    memeLink = widget.meme["memeID"];
    memeUri = widget.meme["memeUri"];
    InterstitialAdManager.showAd();
    if (memeLink.isNotEmpty) {
      _retrieveFriends();
    }
  }

  Future<void> _retrieveFriends() async {
    // friends are followers + followings
    if (user != null) {
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

      // check who user follows
      final followings =
      await userRef.child(user!.uid).child("following").get();
      List<String> friendsID = [];
      for (DataSnapshot snapshot in followings.children) {
        if (snapshot.exists) {
          friendsID.add(snapshot.key.toString());
        }
      }

      // check user followers
      final followers =
      await userRef.child(user!.uid).child("followers").get();
      for (DataSnapshot follower in followers.children) {
        if (follower.exists) {
          String key = follower.key.toString();
          if (!friendsID.contains(key)) {
            friendsID.add(key);
          }
        }
      }

      // retrieve friend data
      if (friendsID.isNotEmpty) {
        for (String id in friendsID) {
          final userData = await userRef.child(id).get();
          String username = userData.child("username").value.toString();
          String uid = userData.key.toString();
          String email = userData.child("email").value.toString();
          String imageUri = userData.child("imageUri").value.toString();

          setState(() {
            friends.add({
              "username": username,
              "uid": uid,
              "email": email,
              "imageIri": imageUri,
            });
          });
        }
      }
    }
  }

  Future<void> _share(
      SocialPlatform platform,
      String caption,
      String mediaUri,
      ) async {
    bool hasMedia = mediaUri.isNotEmpty;
    String memeType = meme["type"];
    Directory tempDir = await getTemporaryDirectory();
    String? localPath;

    if (memeType == "image") {
      localPath = '${tempDir.path}/shared_media.jpg';
    } else if (memeType == "video") {
      localPath = '${tempDir.path}/shared_media.mp4';
    }

    if (hasMedia) {
      Progress().showLoadingDialog("Getting meme...");
      await Dio().download(mediaUri, localPath);
      Navigator.of(navigatorKey.currentContext!).pop();
    }

    await SocialSharingPlus.shareToSocialMedia(
      platform,
      caption,
      media: hasMedia ? localPath : null,
      isOpenBrowser: true,
      onAppNotInstalled: () {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('${platform.name.capitalize} is not installed.'),
          ));
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      // Use your background color and a rounded top
      decoration: const BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(16.0),
      height: MediaQuery.of(context).size.height * 0.75,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              "Share Meme",
              style: contentTextStyle.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),

            // Social Media Icons
            _buildSocialMediaRow(),

            const SizedBox(height: 16),

            // Copy Link
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: memeLink));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Link copied to clipboard!")),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link, color: Colors.black),
                    const SizedBox(width: 10),
                    Text(
                      "Copy Link",
                      style: contentTextStyle.copyWith(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),

            // A horizontal line
            const Divider(),

            // Share with friends
            Text(
              "Share with Friends",
              style: contentTextStyle.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.3,
              child: friends.isEmpty
                  ? const Center(
                child: Text(
                  "No friends found",
                  style: contentTextStyle,
                ),
              )
                  : ListView.builder(
                itemCount: friends.length,
                itemBuilder: (context, index) {
                  Map<String, dynamic> friend = friends[index];
                  return _buildFriendTile(friend);
                },
              ),
            ),

            const Divider(),

            // Download Meme (if image/video)
            if (meme["type"] == "image" || meme["type"] == "video")
              InkWell(
                onTap: _downloadMeme,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.download, color: Colors.black),
                      const SizedBox(width: 10),
                      Text(
                        "Download Meme",
                        style: contentTextStyle.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }


  // Builds the social media row for Facebook, Twitter, WhatsApp
  Widget _buildSocialMediaRow() {
    // Filter out only the platforms we want
    final selectedPlatforms = _platforms.where((platform) =>
    platform.name == "twitter" ||
        platform.name == "facebook" ||
        platform.name == "whatsapp");

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: selectedPlatforms.map((platform) {
        // Return a nicely styled button for each platform
        Color iconColor;
        IconData iconData;

        switch (platform.name) {
          case "twitter":
            iconColor = Colors.lightBlue;
            iconData = FontAwesomeIcons.twitter;
            break;
          case "facebook":
            iconColor = Colors.blue;
            iconData = FontAwesomeIcons.facebook;
            break;
          case "whatsapp":
            iconColor = Colors.green;
            iconData = FontAwesomeIcons.whatsapp;
            break;
          default:
            iconColor = Colors.black;
            iconData = Icons.share;
        }

        return InkWell(
          onTap: () => _share(platform, meme["caption"], memeUri),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade300,
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(iconData, color: iconColor, size: 28),
          ),
        );
      }).toList(),
    );
  }

  // Build a list tile for each friend in the "Share with Friends" section
  Widget _buildFriendTile(Map<String, dynamic> friend) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: ListTile(
        leading: const Icon(Icons.person, color: Colors.black),
        title: Text(
          friend["username"],
          style: contentTextStyle,
        ),
        trailing: InkWell(
          onTap: () => _directShareToFriend(friend),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: buttonColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.send, color: textColor),
          ),
        ),
      ),
    );
  }

  // Directly share a meme with a friend
  Future<void> _directShareToFriend(Map<String, dynamic> friend) async {
    if (user != null) {
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
      DatabaseReference chatsRef = FirebaseDatabase.instance.ref("Chats");
      DatabaseReference memesRef = FirebaseDatabase.instance.ref("Memes");

      Progress().showLoadingDialog("Sharing");

      try {
        // Check if a chat already exists between you and the friend
        final myChatList =
        await userRef.child(user!.uid).child("chatList").get();
        String? chatID;

        for (DataSnapshot chat in myChatList.children) {
          if (chat.exists) {
            String otherUserId =
            chat.child("otherUserID").value.toString();
            if (friend["uid"] == otherUserId) {
              chatID = chat.key.toString();
              break;
            }
          }
        }

        String? temp = chatID;
        chatID ??= chatsRef.push().key.toString();

        // If no existing chat, create a new one
        if (temp == null) {
          Map<String, dynamic> updates = {
            "/${friend["uid"]}/chatList/$chatID": {
              "ID": chatID,
              "otherUserID": user!.uid
            },
            "/${user!.uid}/chatList/$chatID": {
              "ID": chatID,
              "otherUserID": friend["uid"]
            }
          };
          await userRef.update(updates);
        }

        // Add a new message for the meme
        String? key = chatsRef.child(chatID).child("Messages").push().key;
        String dateSend = DateTime.now().millisecondsSinceEpoch.toString();
        Map<String, dynamic> chatUpdate = {
          "/$chatID/userOne": user!.uid,
          "/$chatID/userTwo": friend["uid"],
          "/$chatID/Messages/$key": {
            "type": "meme",
            "date": dateSend,
            "sender": user!.uid,
            "recipient": friend["uid"],
            "seen": false,
            "URL": memeLink,
            "text": "Shared a meme"
          }
        };

        await chatsRef.update(chatUpdate);

        // Update total share count
        final memeData = await memesRef.child(memeLink).get();
        int currentShares = memeData.child("totalShare").value as int;
        await memesRef.child(memeLink).child("totalShare").set(currentShares + 1);

        Fluttertoast.showToast(msg: "Meme shared");
        Navigator.of(navigatorKey.currentContext!).pop();
      } on FirebaseException catch (e) {
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(msg: "Can't share now: $e");
      } catch (e) {
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(msg: "Something went wrong: $e");
      }
    }
  }

  // Download the meme to local storage
  Future<void> _downloadMeme() async {
    DateTime date = DateTime.now();
    try {
      if (await Permission.manageExternalStorage.request().isGranted ||
          await Permission.storage.request().isGranted) {
        double progress = 0.0;

        // Show dialog with progress indicator
        showDialog(
          context: navigatorKey.currentContext!,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return StatefulBuilder(
              builder: (context, setStateSB) {
                return Dialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          value: progress / 100,
                        ),
                        const SizedBox(width: 20),
                        Text(
                          "Downloading... ${progress.toStringAsFixed(0)}%",
                          style: contentTextStyle,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );

        // Directory to save file
        Directory directory = await getApplicationDocumentsDirectory();
        String filePath =
            "${directory.path}/downloaded_meme_${date.millisecondsSinceEpoch}.${meme["type"] == "image" ? "jpg" : "mp4"}";

        // Dio download
        Dio dio = Dio();
        await dio.download(
          memeUri,
          filePath,
          onReceiveProgress: (received, total) {
            if (total != -1) {
              progress = (received / total) * 100;
              navigatorKey.currentState?.setState(() {});
            }
          },
        );

        // Close the dialog
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(msg: "Meme downloaded to $filePath");
      } else {
        Fluttertoast.showToast(msg: "Storage permission not granted");
      }
    } catch (e) {
      Navigator.of(navigatorKey.currentContext!).pop();
      Fluttertoast.showToast(msg: "Download failed: $e");
    }
  }
}

extension StringExtension on String {
  String get capitalize => "${this[0].toUpperCase()}${substring(1)}";
}
