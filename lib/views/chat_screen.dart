import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:memes_app/views/meme_screen.dart';
import '../constants.dart'; // <-- Use your color/text constants

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> chat;
  const ChatScreen({super.key, required this.chat});

  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();

  // Chat details from parent
  late Map<String, dynamic> receivedChat;

  // Firebase variables
  final User? _user = FirebaseAuth.instance.currentUser;

  String? _username;
  String? _imageUri;
  String? _email;
  String? _uid;
  String? _chatID;

  String? _myUserName;
  String? _myEmail;
  String? _myUid;
  String? _myImageUri;

  // Local list of messages
  final List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    receivedChat = widget.chat;

    if (receivedChat.isNotEmpty && _user != null) {
      String? receivedChatID = receivedChat["chatID"];

      setState(() {
        _uid = receivedChat["uid"];
        _username = receivedChat["username"];
        _email = receivedChat["email"];
        _imageUri = receivedChat["imageUri"];
        if (receivedChatID != null && receivedChatID.isNotEmpty) {
          _chatID = receivedChatID;
        }
      });

      _loadUserChats();
    }
  }

  /// Load user details + chat
  Future<void> _loadUserChats() async {
    try {
      DatabaseReference userRef =
      FirebaseDatabase.instance.ref("Users").child(_uid!);
      DatabaseReference userMe =
      FirebaseDatabase.instance.ref("Users").child(_user!.uid);

      final myData = await userMe.get();
      String myName = myData.child("username").value.toString();
      String myUid = myData.key.toString();
      String myEmail = myData.child("email").value.toString();
      String myImageUri = myData.child("imageUri").value.toString();

      setState(() {
        _myEmail = myEmail;
        _myUid = myUid;
        _myImageUri = myImageUri;
        _myUserName = myName;
      });

      // If no existing chat ID, check if user has any previous chats
      if (_chatID == null) {
        final userChats = await userRef.child("chatList").get();
        for (DataSnapshot data in userChats.children) {
          if (data.exists) {
            String otherUserID = data.child("otherUserID").value.toString();
            if (otherUserID == _user.uid) {
              setState(() {
                _chatID = data.key.toString();
              });
              break;
            }
          }
        }
      }

      // If we have a chat ID, add listener for new messages
      if (_chatID != null) {
        _addListener(myUid);
      }
    } on FirebaseException catch (e) {
      debugPrint("Error $e");
      Fluttertoast.showToast(msg: "Database Error: $e");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error occurred");
    }
  }

  /// Listen to new messages on _chatID
  Future<void> _addListener(String myUid) async {
    DatabaseReference chatsRef =
    FirebaseDatabase.instance.ref("Chats").child(_chatID!);

    chatsRef.child("Messages").onValue.listen((event) async {
      for (DataSnapshot data in event.snapshot.children) {
        if (data.exists) {
          String key = data.key.toString();
          String textMessage = data.child("text").value.toString();
          String messageType = data.child("type").value.toString();
          String sender = data.child("sender").value.toString();
          String recipient = data.child("recipient").value.toString();
          String date = data.child("date").value.toString();
          bool seen = data.child("seen").value as bool;
          String messageUrl = data.child("URL").value.toString();
          bool isSender = sender == _myUid;

          // Mark as seen if it’s for me
          if (recipient == myUid && !seen) {
            await chatsRef.child("Messages").child(key).child("seen").set(true);
          }

          // Check if message is already in local list
          bool isExist = _messages.any((m) => m["id"] == key);
          if (!isExist) {
            setState(() {
              _messages.add({
                "id": key,
                "text": textMessage,
                "type": messageType,
                "sender": sender,
                "recipient": recipient,
                "date": date,
                "seen": seen,
                "URL": messageUrl,
                "isSender": isSender,
                "username": isSender ? _myUserName : _username,
              });
            });
          }
        }
      }
    });
  }

  /// Send a text message
  Future<void> _sendMessage() async {
    try {
      DatabaseReference chatsRef = FirebaseDatabase.instance.ref("Chats");
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

      if (_controller.text.isNotEmpty) {
        String? oldChatID = _chatID;

        // If no chat ID, create one
        if (_chatID == null) {
          String key = chatsRef.push().key.toString();
          setState(() => _chatID = key);
          _addListener(_user!.uid);
        }

        // If the chat was newly created, update user chat lists
        if (oldChatID == null) {
          Map<String, dynamic> updates = {
            "/$_uid/chatList/$_chatID": {
              "ID": _chatID,
              "otherUserID": _myUid
            },
            "/$_myUid/chatList/$_chatID": {
              "ID": _chatID,
              "otherUserID": _uid
            },
          };
          await userRef.update(updates);
        }

        // Push new message
        String? key = chatsRef.child(_chatID!).child("Messages").push().key;
        String dateSend = DateTime.now().millisecondsSinceEpoch.toString();

        Map<String, dynamic> chatUpdate = {
          "/$_chatID/userOne": _myUid,
          "/$_chatID/userTwo": _uid,
          "/$_chatID/Messages/$key": {
            "type": "text",
            "date": dateSend,
            "sender": _myUid,
            "recipient": _uid,
            "seen": false,
            "URL": "",
            "text": _controller.text
          }
        };

        await chatsRef.update(chatUpdate);
        _controller.clear();
      } else {
        Fluttertoast.showToast(msg: "Enter message to send");
      }
    } on FirebaseException catch (_) {
      Fluttertoast.showToast(msg: "Something went wrong");
    } catch (_) {
      Fluttertoast.showToast(msg: "Error occurred");
    }
  }

  /// Confirm deletion of a message
  Future<void> _showDeleteDialog(BuildContext context,
      {required VoidCallback onDelete}) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Message"),
        content: const Text("Are you sure you want to delete this message?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onDelete();
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Make the entire background grey from constants
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER (USER INFO)
            Container(
              margin: const EdgeInsets.all(2),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white, // White header
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  // Stronger shadow for a more modern look
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: NetworkImage(_imageUri ?? ""),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _username ?? "",
                      style: contentTextStyle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Back button
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    tooltip: "Go back",
                  ),
                ],
              ),
            ),

            // CHAT MESSAGES
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  final isSender = message["isSender"] as bool;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Align(
                      alignment:
                      isSender ? Alignment.centerRight : Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () {
                          // If the message is a meme, open MemeScreen
                          if (message["type"] == "meme") {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    MemeScreen(memeID: message["URL"]),
                              ),
                            );
                          }
                        },
                        onLongPress: () {
                          // Show delete dialog
                          _showDeleteDialog(
                            context,
                            onDelete: () async {
                              DatabaseReference chatRef = FirebaseDatabase
                                  .instance
                                  .ref("Chats/$_chatID");
                              DatabaseReference userRef = FirebaseDatabase
                                  .instance
                                  .ref("Users");
                              try {
                                await chatRef
                                    .child("Messages")
                                    .child(message["id"])
                                    .remove();
                                setState(() {
                                  _messages.remove(message);
                                });

                                // If no messages remain, remove chat
                                if (_messages.isEmpty) {
                                  await chatRef.remove();
                                  await userRef
                                      .child(_myUid!)
                                      .child("chatList")
                                      .child(_chatID!)
                                      .remove();
                                  await userRef
                                      .child(_uid!)
                                      .child("chatList")
                                      .child(_chatID!)
                                      .remove();
                                  Navigator.pop(context);
                                }
                                Fluttertoast.showToast(msg: "Deleted");
                              } on FirebaseException catch (_) {
                                Fluttertoast.showToast(
                                    msg: "Can't serve request now");
                              } catch (_) {
                                Fluttertoast.showToast(
                                    msg: "Something went wrong");
                              }
                            },
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Opponent’s avatar for received messages
                            if (!isSender) ...[
                              CircleAvatar(
                                radius: 15,
                                backgroundImage:
                                NetworkImage(_imageUri ?? ""),
                              ),
                              const SizedBox(width: 8),
                            ],
                            // The bubble
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 14),
                                decoration: BoxDecoration(
                                  // Distinguish sender vs receiver color
                                  color: isSender
                                      ? buttonColor // Blue bubble
                                      : Colors.white, // White bubble
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: isSender
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    // Username
                                    Text(
                                      message["username"] ?? "",
                                      style: contentTextStyle.copyWith(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        // White text if bubble is blue, black if bubble is white
                                        color: isSender
                                            ? textColor
                                            : contentTextColor,
                                      ),
                                    ),
                                    // Actual message
                                    Text(
                                      message["text"] ?? "",
                                      style: contentTextStyle.copyWith(
                                        fontSize: 16,
                                        color: isSender
                                            ? textColor
                                            : contentTextColor,
                                      ),
                                    ),
                                    // Meme prompt
                                    if (message["type"] == "meme")
                                      const Text(
                                        "Click to view meme",
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.blue,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // MESSAGE INPUT
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(2),
              child: Row(
                children: [
                  // Text Field
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: "Type your message here...",
                        hintStyle: contentTextStyle.copyWith(
                          color: Colors.grey,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                        // Grey borders
                        enabledBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: borderColor),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: borderColor, width: 2),
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Send Button (blue accent circle)
                  Container(
                    decoration: const BoxDecoration(
                      color: buttonColor,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send),
                      color: textColor, // White icon
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
