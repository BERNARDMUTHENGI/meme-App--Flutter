import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:memes_app/views/chat_screen.dart';
import 'package:memes_app/views/login.dart';
import '../constants.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  InboxPageState createState() => InboxPageState();
}

class InboxPageState extends State<InboxPage> {
  User? user = FirebaseAuth.instance.currentUser;

  // Lists to hold chat/friend data
  List<Map<String, dynamic>> chatList = [];
  List<Map<String, dynamic>> filteredChatList = [];
  List<Map<String, dynamic>> friends = [];

  // Search controller
  final TextEditingController _searchController = TextEditingController();

  // Single declaration of isSearching
  bool isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadChatList();
  }

  /// Load chat/friend data from Firebase
  Future<void> _loadChatList() async {
    if (user == null) {
      Fluttertoast.showToast(msg: "Login to continue");
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
      return;
    } else {
      try {
        DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

        // Load followers
        final followers =
        await userRef.child(user!.uid).child("followers").get();
        for (DataSnapshot snapshot in followers.children) {
          if (snapshot.exists) {
            String uid = snapshot.key.toString();
            final userData = await userRef.child(uid).get();
            setState(() {
              friends.add({
                "username": userData.child("username").value.toString(),
                "uid": userData.child("uid").value.toString(),
                "email": userData.child("email").value.toString(),
                "imageUri": userData.child("imageUri").value.toString(),
              });
            });
          }
        }

        // Load following
        final following =
        await userRef.child(user!.uid).child("following").get();
        for (DataSnapshot snapshot in following.children) {
          if (snapshot.exists) {
            String uid = snapshot.key.toString();
            bool hasFriend =
            friends.any((friend) => friend["uid"] == uid);
            if (hasFriend) {
              continue;
            }
            final userData = await userRef.child(uid).get();
            setState(() {
              friends.add({
                "username": userData.child("username").value.toString(),
                "uid": userData.child("uid").value.toString(),
                "email": userData.child("email").value.toString(),
                "imageUri": userData.child("imageUri").value.toString(),
              });
            });
          }
        }

        // Listen to chatList changes
        userRef.child(user!.uid).child("chatList").onValue.listen((event) async {
          setState(() {
            chatList.clear();
            filteredChatList.clear();
          });
          if (event.snapshot.children.isNotEmpty) {
            for (DataSnapshot snapshot in event.snapshot.children) {
              if (snapshot.exists) {
                String chatListID = snapshot.key.toString();
                String otherUserID =
                snapshot.child("otherUserID").value.toString();
                DatabaseReference chatsRef =
                FirebaseDatabase.instance.ref("Chats/$chatListID/");

                final userData = await userRef.child(otherUserID).get();
                chatsRef.child("Messages").onValue.listen((event2) async {
                  // If there are no messages, skip
                  if (!event2.snapshot.exists ||
                      event2.snapshot.children.isEmpty) {
                    return;
                  }
                  final lastMessage = event2.snapshot.children.last;
                  String textMessage =
                  lastMessage.child("text").value.toString();
                  String textMessageType =
                  lastMessage.child("type").value.toString();
                  String textMessageDate =
                  lastMessage.child("date").value.toString();

                  String username =
                  userData.child("username").value.toString();
                  String uid = userData.key.toString();
                  String imageUri =
                  userData.child("imageUri").value.toString();
                  String email =
                  userData.child("email").value.toString();

                  bool listExist = chatList.any(
                        (chat) => chat["chatID"] == chatListID,
                  );
                  if (listExist) {
                    chatList.removeWhere(
                            (chat) => chat["chatID"] == chatListID);
                  }
                  chatList.add({
                    "username": username,
                    "uid": uid,
                    "imageUri": imageUri.isNotEmpty
                        ? imageUri
                        : "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486",
                    "email": email,
                    "text": textMessage,
                    "type": textMessageType,
                    "date": textMessageDate,
                    "chatID": chatListID
                  });
                  setState(() {
                    // Sort so newest messages appear at top
                    chatList.sort((a, b) => b['date'].compareTo(a['date']));
                    filteredChatList = List.from(chatList);
                  });
                });
              }
            }
          } else {
            setState(() {
              filteredChatList.clear();
            });
          }
        });
      } on FirebaseException catch (e) {
        Fluttertoast.showToast(msg: "Error occurred!");
        debugPrint("Error: $e");
      } catch (e) {
        debugPrint("Something went wrong. Inbox $e");
      }
    }
  }

  /// Filter chats/friends by query
  void _filterChats(String query) {
    try {
      if (query.isEmpty) {
        setState(() {
          filteredChatList = List.from(chatList);
        });
      } else {
        bool chatHas = chatList.any((chat) =>
            chat["username"].toLowerCase().contains(query.toLowerCase()));
        if (chatHas) {
          setState(() {
            filteredChatList = chatList.where((chat) {
              String username = chat["username"].toString().toLowerCase();
              return username.contains(query.toLowerCase());
            }).toList();
          });
        } else {
          setState(() {
            filteredChatList = friends.where((friend) {
              String username = friend["username"].toString().toLowerCase();
              return username.contains(query.toLowerCase());
            }).toList();
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Something went wrong. Inbox!");
    }
  }

  /// Pull-to-refresh logic
  Future<void> _refreshPage() async {
    setState(() {
      friends.clear();
      chatList.clear();
      filteredChatList.clear();
      _searchController.clear();
      if (isSearching) {
        isSearching = !isSearching;
      }
    });
    _loadChatList();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshPage,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: buttonColor,
          title: Text(
            "Inbox",
            style: appBarTextStyle.copyWith(
              fontSize: 22,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: textColor),
              onPressed: () {
                setState(() {
                  isSearching = !isSearching;
                });
                if (!isSearching) {
                  _searchController.clear();
                  _filterChats("");
                }
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Search row
            if (isSearching)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: _filterChats,
                          style: const TextStyle(fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: 'Search by username...',
                            hintStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey,
                              size: 20,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        Fluttertoast.showToast(msg: "New Chat tapped!");
                        // TODO: Implement "New Chat" logic here
                      },
                      icon: const Icon(Icons.add_comment_rounded, color: buttonColor),
                      tooltip: "Start a new chat",
                    ),
                  ],
                ),
              )
            else
            // If not searching, show the New Chat button alone
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () {
                      Fluttertoast.showToast(msg: "New Chat tapped!");
                      // TODO: Implement "New Chat"
                    },
                    icon: const Icon(Icons.add_comment_rounded, color: buttonColor),
                    tooltip: "Start a new chat",
                  ),
                ),
              ),

            // The chat list or empty state
            Expanded(
              child: filteredChatList.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "No chats or matches found.",
                      style: contentTextStyle.copyWith(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
                itemCount: filteredChatList.length,
                itemBuilder: (context, index) {
                  final chat = filteredChatList[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: NetworkImage(
                            (chat["imageUri"] ?? "").isEmpty
                                ? "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486"
                                : chat["imageUri"],
                          ),
                        ),
                        title: Text(
                          chat["username"] ?? "",
                          style: contentTextStyle.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                        subtitle: Text(
                          chat["text"] ?? "",
                          style: contentTextStyle.copyWith(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: buttonColor,
                          size: 18,
                        ),
                        onTap: () {
                          if (isSearching) {
                            setState(() {
                              isSearching = !isSearching;
                              _searchController.clear();
                            });
                            _filterChats("");
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ChatScreen(chat: chat),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
