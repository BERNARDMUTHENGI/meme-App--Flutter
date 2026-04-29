import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:memes_app/views/chat_screen.dart';
import 'package:memes_app/views/posts_widget.dart'; // Make sure this path is correct
import 'package:memes_app/views/profile_edit.dart';
import 'package:memes_app/views/meme_screen.dart';
import 'package:memes_app/views/follow_unfollow.dart';
import 'package:memes_app/views/progress.dart';



class AccountPage extends StatefulWidget {
  final String? passUserId;
  const AccountPage({super.key, required this.passUserId});

  @override
  _AccountPageState createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage>
    with SingleTickerProviderStateMixin {
  final User? _user = FirebaseAuth.instance.currentUser;

  String _username = "";
  String _imageUri =
      "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486";
  String? _bio;
  String? _uid;
  String? _email;

  final List<Map<String, dynamic>> _followers = [];
  final List<Map<String, dynamic>> _followings = [];
  final List<Map<String, dynamic>> _posts = [];

  bool _isMe = false;
  late TabController _tabController;

  // Color palette
  final Color primaryColor = Colors.blue;
  final Color accentColor = Colors.white;
  final Color backgroundColor = Colors.grey[100]!; // Light grey background

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    if (_user != null) {
      _isMe = _user.uid == widget.passUserId;
    }
    if (widget.passUserId == "0") {
      // The user is not logged in
    } else if (widget.passUserId!.isNotEmpty) {
      _loadProfile(widget.passUserId);
    } else {
      Fluttertoast.showToast(msg: "Error occurred");
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void changeProfilePicture() {
    // Implement profile pic upload (e.g. using ImagePicker).
  }

  Future<void> _loadProfile(String? userId) async {


    if (_user != null && userId != null) {
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
      final myData = await userRef.child(_user.uid).get();
     // final userData = await userRef.child(userId).get();
      userRef.child(userId).onValue.listen((event) async {
        setState(() {
          _followers.clear();
          _followings.clear();
          _posts.clear();
        });
        final userData = event.snapshot;
        if (!mounted) return;

        setState(() {
          _username = userData.child("username").value.toString();
          _uid = userData.key.toString();
          _email = userData.child("email").value.toString();

          if (userData.child("imageUri").value.toString().isNotEmpty) {
            _imageUri = userData.child("imageUri").value.toString();
          }
        });

        if (userData.hasChild("bio")) {
          setState(() {
            _bio = userData.child("bio").value.toString();
          });
        }

        // Load "following"
        if (userData.hasChild("following")) {
          for (var snapshot in userData.child("following").children) {
            String userKey = snapshot.key.toString();
            final followingData = await userRef.child(userKey).get();
            if (followingData.exists) {
              String userName = followingData.child("username").value.toString();
              String userImageUri =
              followingData.child("imageUri").value.toString();
              bool isFollowing = false;
              // if(myData.hasChild("following")){
              //   isFollowing = myData.child("following").hasChild(userId);
              //
              // }
              bool userExists = _followings.any((user)=>user["uid"]==userKey);
              if(!userExists){

                setState(() {
                _followings.add({
                  "username": userName,
                  "imageUri": userImageUri,
                  "uid": userKey,
                  "isFollowing": isFollowing,
                });
              });}


            }
          }
        }



        // Load "followers"
        if (userData.hasChild("followers")) {
          for (var snapshot in userData.child("followers").children) {
            String followerId = snapshot.key.toString();
            final followerData = await userRef.child(followerId).get();
            if (followerData.exists) {
              String userName =
              followerData.child("username").value.toString();
              String userImageUri =
              followerData.child("imageUri").value.toString();

              bool isFollowing = false;
              if(myData.hasChild("following")){
                isFollowing = myData.child("following").hasChild(followerId);

              }
              bool userExists = _followers.any((user)=>user["uid"]==followerId);
              if(!userExists){
                setState(() {
                  _followers.add({
                    "username": userName,
                    "imageUri": userImageUri,
                    "uid": followerId,
                    "isFollowing": isFollowing,
                  });
                });
              }


            }
          }
        }

        // Load "posts"
        if (userData.hasChild("posts")) {
          for (var snapshot in userData.child("posts").children) {
            String postID = snapshot.key.toString();
            DatabaseReference memeRef = FirebaseDatabase.instance.ref("Memes");
            final memeData = await memeRef.child(postID).get();
            if (memeData.exists) {
              String memeID = memeData.child("memeID").value.toString();
              String memeUri = memeData.child("memeUri").value.toString();
              String caption = memeData.child("caption").value.toString();
              String memeUid = memeData.child("userID").value.toString();

              bool postExists = _posts.any((post)=>post["memeID"]==memeID);

              if(!postExists){
                setState(() {
                  _posts.add({
                    "memeID": memeID,
                    "memeUri": memeUri,
                    "caption": caption,
                    "memeUid": memeUid,
                  });
                });
              }


            }
          }
        }
      });
    }
  }

  // Statistic item helper
  Widget _buildStatisticItem(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  // Horizontal row for posts
  Widget _buildPostsTab() {
    if (_posts.isEmpty) {
      return const Center(
        child: Text(
          "No Posts Yet",
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return Container(
      height: 370,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          final String postType =
          (post['memeUri'] != null && post['memeUri'].isNotEmpty)
              ? 'image'
              : 'text';

          return Container(
            width: MediaQuery.of(context).size.width * 0.8,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            child: PostWidget(
              postType: postType,
              content: post['caption'] ?? '',
              imageUri: post['memeUri'] ?? '',
              postId: post['memeID'] ?? '',
              onTap: () {
                final memeID = post['memeID'];
                if (memeID != null && memeID.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MemeScreen(memeID: memeID),
                    ),
                  );
                } else {
                  Fluttertoast.showToast(
                    msg: "Invalid post ID.",
                    toastLength: Toast.LENGTH_SHORT,
                  );
                }
              }, memeUid:  post["memeUid"], user: _user!, delete: ()async {
                try{
                  final ref = FirebaseDatabase.instance.ref();
                  await ref.child("Users/${_user.uid}/posts/${post["memeID"]}").remove();
                  await ref.child("Memes/${post["memeID"]}").remove();
                  Fluttertoast.showToast(msg: "Meme Deleted");

                  setState(() {
                    _posts.remove(post);
                  });


                }
                catch(e){
                  print(e);
                }

            },

            ),
          );
        },
      ),
    );
  }

  // Followers / Following tab
  Widget _buildFollowersFollowingTab({required bool isFollowers}) {
    final users = isFollowers ? _followers : _followings;

    if (users.isEmpty) {
      return Center(
        child: Text(
          isFollowers ? "No Followers Yet" : "Not Following Anyone",
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    // We wrap each item in an InkWell/GestureDetector to open the tapped user’s profile
    return RefreshIndicator(
      onRefresh: () => _loadProfile(widget.passUserId),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return GestureDetector(
            onTap: () {
              // 1) Navigate to that user’s profile
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AccountPage(
                    passUserId: user["uid"], // Go to the tapped user's ID
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.4),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Profile Picture
                    CircleAvatar(
                      radius: 25,
                      backgroundImage: NetworkImage(user['imageUri']),
                      backgroundColor: accentColor,
                    ),
                    const SizedBox(width: 16.0),
                    // Username
                    Expanded(
                      child: Text(
                        user['username'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),


                    // Follow/Unfollow in the followers tab if you want
                    if (isFollowers && _isMe)
                      ElevatedButton(
                        onPressed: () async{


                          DatabaseReference userRef =   FirebaseDatabase.instance.ref("Users");
                          if(!user["isFollowing"]){
                            String date = DateTime
                                .now()
                                .millisecondsSinceEpoch
                                .toString();
                            Map<String,
                                dynamic> updates = {
                              "/${_user!.uid}/following/${user["uid"]}":
                              {
                                "uid":
                                user["uid"],
                                "fromDate":
                                date
                              },
                              "/${user["uid"]}/followers/${_user.uid}":
                              {
                                "uid":
                                _user.uid,
                                "fromDate":
                                date
                              }
                            };
                            await userRef.update(
                                updates);
                            setState(() {
                              user['isFollowing'] = !user['isFollowing'];

                            });
                            Fluttertoast
                                .showToast(
                              msg:
                              "Started following ${user["username"]}",
                            );

                          }
                          else{
                            try{
                              await userRef.child(_user!.uid).child("following").child(user["uid"]).remove();
                              await userRef.child(user["uid"]).child("followers").child(_user.uid).remove();
                              bool userExists = _followings.contains(user);
                              setState(() {
                                if(userExists){
                                  _followings.remove(user);
                                }
                                user['isFollowing'] = !user['isFollowing'];



                              });
                              Fluttertoast
                                  .showToast(
                                msg:
                                "Unfollowed ${user["username"]}",
                              );
                            }
                            catch(e){
                              print(e);
                            }
                          }

                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: user['isFollowing']
                              ? Colors.redAccent
                              : primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        child: Text(
                          user['isFollowing'] ? "Unfollow" : "Follow",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text(
          _isMe ? "My Profile" : "User Profile",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          if (!_isMe)
            IconButton(
              icon: const Icon(Icons.person_add),
              tooltip: "Follow/Unfollow",
              onPressed: () {
                if(_user != null && !_user.isAnonymous){
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FollowUnfollowPage(),
                    ),
                  );
                }else{
                  Progress().showSnackBar("Anonymous user!!!");
                }

              },
            ),
        ],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                children: [
                  // Profile Picture
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: _isMe ? changeProfilePicture : null,
                        child: Tooltip(
                          message:
                          _isMe ? "Change Profile Picture" : "Profile Picture",
                          child: Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [primaryColor, Colors.purple],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(3.0),
                              child: CircleAvatar(
                                radius: 52.0,
                                backgroundImage: NetworkImage(_imageUri),
                                backgroundColor: accentColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      // Username and Bio
                      Text(
                        _username,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      if (_bio != null && _bio!.isNotEmpty)
                        Text(
                          _bio!,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 16.0),

                      // Statistics Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildStatisticItem("Posts", _posts.length),
                          const SizedBox(width: 20),
                          _buildStatisticItem("Followers", _followers.length),
                          const SizedBox(width: 20),
                          _buildStatisticItem("Following", _followings.length),
                        ],
                      ),
                      const SizedBox(height: 16.0),

                      // Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isMe)
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const ProfileEditPage(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 24),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 5,
                                shadowColor: Colors.black45,
                              ),
                              child: const Text(
                                "Edit Profile",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          else
                            ElevatedButton.icon(
                              onPressed: () {
                                if(_user != null && !_user.isAnonymous){
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChatScreen(chat: {
                                        "uid": _uid ?? "",
                                        "username": _username,
                                        "imageUri": _imageUri,
                                        "email": _email ?? "",
                                      }),
                                    ),
                                  );
                                }else{
                                  Progress().showSnackBar("Anonymous user!!!");
                                }

                              },
                              icon: const Icon(Icons.message, color: Colors.white),
                              label: const Text(
                                "Message",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 24),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 5,
                                shadowColor: Colors.black45,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24.0),

                  // TabBar
                  Container(
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(30.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.5),
                          spreadRadius: 3,
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: primaryColor,
                      unselectedLabelColor: Colors.grey,
                      indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(30.0),
                        color: Colors.blue[50],
                      ),
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                      tabs: const [
                        Tab(
                          icon: Icon(Icons.grid_on),
                          text: "Posts",
                        ),
                        Tab(
                          icon: Icon(Icons.group),
                          text: "Followers",
                        ),
                        Tab(
                          icon: Icon(Icons.person),
                          text: "Following",
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12.0),
                ],
              ),
            ),

            // TabBarView with height constraint
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPostsTab(),
                  _buildFollowersFollowingTab(isFollowers: true),
                  _buildFollowersFollowingTab(isFollowers: false),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

}

