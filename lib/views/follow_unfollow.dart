import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// Import your constants file
import '../constants.dart';

class FollowUnfollowPage extends StatefulWidget {
  const FollowUnfollowPage({super.key});

  @override
  _FollowUnfollowPageState createState() => _FollowUnfollowPageState();
}

class _FollowUnfollowPageState extends State<FollowUnfollowPage> {
  final User? _user = FirebaseAuth.instance.currentUser;
  List<Map<String, dynamic>> users = [];

  @override
  void initState() {
    super.initState();
    _retrieveUsers();
  }

  Future<void> onRefresh() async {
    setState(() {
      users.clear();
    });
    _retrieveUsers();
  }

  /// Retrieves first 100 users from Firebase, excluding current user, to follow/unfollow
  Future<void> _retrieveUsers() async {
    if (_user != null) {
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
      final firstHundred = await userRef.limitToFirst(100).get();

      for (DataSnapshot snapshot in firstHundred.children) {
        if (snapshot.exists) {
          // Exclude current user
          if (snapshot.key != _user.uid) {
            bool isFollowing = false;
            if (snapshot.hasChild("followers")) {
              setState(() {
                // Check if the user is in the snapshot's followers
                isFollowing = snapshot.child("followers").hasChild(_user.uid);
              });
            }
            // Build the user map
            Map<String, dynamic> userMap = {
              "userID": snapshot.key,
              "username": snapshot.child("username").value.toString(),
              "email": snapshot.child("email").value.toString(),
              "imageUri": snapshot.child("imageUri").value.toString(),
              "isFollowing": isFollowing,
            };
            setState(() {
              users.add(userMap);
            });
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: Scaffold(
        // Use your backgroundColor from constants
        backgroundColor: backgroundColor,

        // AppBar with blueAccent background and bold white text
        appBar: AppBar(
          title: const Text(
            "Users",
            style: TextStyle(
              color: textColor, // White from constants
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: buttonColor, // BlueAccent for background
          centerTitle: true,
        ),

        // The list of users
        body: ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            return Container(
              // Card-like container with a subtle shadow
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white, // White background for the card
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // CircleAvatar with user image if available; fallback to an icon
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: borderColor, // Grey from constants
                      child: Icon(
                        Icons.person,
                        color: contentTextColor.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(width: 12.0),

                    // Username & email
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            users[index]["username"] ?? "Unknown",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: contentTextColor, // Black text
                            ),
                          ),
                          Text(
                            users[index]["email"] ?? "",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: contentTextColor.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Follow/Unfollow button
                    ElevatedButton(
                      onPressed: () async {
                        DatabaseReference userRef =
                        FirebaseDatabase.instance.ref("Users");
                        try {
                          // If already following -> unfollow
                          if (users[index]["isFollowing"] == true) {
                            await userRef
                                .child(users[index]["userID"])
                                .child("followers")
                                .child(_user!.uid)
                                .remove();
                            await userRef
                                .child(_user.uid)
                                .child("following")
                                .child(users[index]["userID"])
                                .remove();

                            setState(() {
                              users[index]["isFollowing"] = false;
                            });

                            Fluttertoast.showToast(
                              msg:
                              "Stopped following ${users[index]["username"]}",
                            );
                          } else {
                            // Follow user
                            final dateNow = DateTime.now()
                                .millisecondsSinceEpoch
                                .toString();

                            await userRef
                                .child(users[index]["userID"])
                                .child("followers")
                                .child(_user!.uid)
                                .set({
                              "uid": _user.uid,
                              "fromDate": dateNow,
                            });
                            await userRef
                                .child(_user.uid)
                                .child("following")
                                .child(users[index]["userID"])
                                .set({
                              "uid": users[index]["userID"],
                              "fromDate": dateNow,
                            });

                            setState(() {
                              users[index]["isFollowing"] = true;
                            });

                            Fluttertoast.showToast(
                              msg:
                              "Started following ${users[index]["username"]}",
                            );
                          }
                        } catch (e) {
                          // Handle errors gracefully
                          Fluttertoast.showToast(msg: "Error: ${e.toString()}");
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        // If user is following -> grey; else buttonColor
                        backgroundColor: users[index]["isFollowing"] == true
                            ? Colors.grey
                            : buttonColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      child: Text(
                        users[index]["isFollowing"] == true
                            ? "Unfollow"
                            : "Follow",
                        style: const TextStyle(color: textColor), // White text
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
