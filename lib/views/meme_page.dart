import 'dart:async';
import 'dart:io';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:memes_app/interstitial_ads.dart';
import 'package:memes_app/views/memeModel.dart';
import 'package:memes_app/views/progress.dart';
import 'package:memes_app/views/settings_page.dart';
import 'package:memes_app/views/share_page.dart';
import 'package:memes_app/views/video_widget.dart';
import '../constants.dart'; // <-- Where your color constants come from
import '../global.dart';
import 'account_page.dart';
import 'add_meme_page.dart';
import 'caption.dart';
import 'comments_page.dart';
import 'inbox_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'meme_screen.dart';

class MemePage extends StatefulWidget {
  const MemePage({super.key});

  @override
  MemePageState createState() => MemePageState();
}

class MemePageState extends State<MemePage> {
  // Firebase & Internet
  late final StreamSubscription<InternetStatus> _subscription;
  late HomePage homePage;

  // Navigation
  int _currentIndex = 0;
  final User? _user = FirebaseAuth.instance.currentUser;
  String _userId = "0";
  late List<Widget> _pages;
  int messageCount = 0; // can be updated from the backend

  // Ad fields
  BannerAd? _bannerAd;
  bool _isTopLoaded = false;
  bool _isBottomLoaded = false;
  bool _topBannerAddedToTree = false;
  bool _bottomBannerAddedToTree = false;
  BannerAd? _topBannerAd;

  // Ad unit IDs
  String androidTopUnit = "ca-app-pub-9837009604374958/2673749503";
  String androidBottomUnit = "ca-app-pub-9837009604374958/1367271221";
  String androidTestUnit = "ca-app-pub-3940256099942544/9214589741";
  late String adUnitId;
  late String topUnit;

  @override
  void initState() {
    super.initState();

    if (_user != null) {
      setState(() {
        _userId = _user.uid;
      });
      _checkMessages(); // <-- Firebase logic intact
    }

    // Pages
    homePage = HomePage(memePage: this);
    _pages = [
      homePage,
      const SettingsPage(),
    ];

    List<Widget> additionalPages = [
      const AddMemePage(),
      const InboxPage(),
      AccountPage(passUserId: _userId),
    ];
    if(_user != null && !_user.isAnonymous){
      _pages.addAll(additionalPages);
    }
    // Ad logic
    adUnitId = Platform.isAndroid
        ? !debug
        ? androidBottomUnit
        : androidTestUnit
        : 'ca-app-pub-3940256099942544/2435281174';

    topUnit = Platform.isAndroid
        ? !debug
        ? androidTopUnit
        : androidTestUnit
        : 'ca-app-pub-3940256099942544/2435281174';

    loadAd(false); // <-- same ad loading logic

    _subscription = InternetConnection().onStatusChange.listen((status) {
      switch (status) {
        case InternetStatus.connected:
          break;
        case InternetStatus.disconnected:
          break;
      }
    });

    // Keep banner logic intact
    if (_bannerAd != null && _isBottomLoaded && !_bottomBannerAddedToTree) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _bottomBannerAddedToTree = true;
        });
      });
    }
    if (_topBannerAd != null && _isTopLoaded && !_topBannerAddedToTree) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _topBannerAddedToTree = true;
        });
      });
    }
  }

  // Loads a banner ad (Firebase & Ads logic untouched)
  void loadAd(bool top) async {
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      MediaQuery.sizeOf(navigatorKey.currentContext!).width.truncate(),
    );
    if (size == null) {
      debugPrint('Failed to get adaptive banner size');
      return;
    }

    BannerAd banner = BannerAd(
      adUnitId: top ? topUnit : adUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('$ad loaded.');
          setState(() {
            if (!top) {
              _isBottomLoaded = true;
            } else {
              _isTopLoaded = true;
            }
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
        },
      ),
    )..load();

    setState(() {
      if (!top) {
        _bannerAd = banner;
      } else {
        _topBannerAd = banner;
      }
    });
  }

  // Check messages (Firebase logic intact)
  _checkMessages() {
    try {
      if(_user != null && !_user.isAnonymous){
        DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

        userRef.child(_user.uid).child("chatList").onValue.listen((event) async {
          for (DataSnapshot snapshot in event.snapshot.children) {
            if (snapshot.exists) {
              String chatListID = snapshot.key.toString();
              DatabaseReference chatsRef =
              FirebaseDatabase.instance.ref("Chats/$chatListID/");

              chatsRef.child("Messages").onValue.listen((event2) async {
                messageCount = 0;
                for (DataSnapshot message in event2.snapshot.children) {
                  String sender = message.child("sender").value.toString();
                  bool seen = message.child("seen").value as bool;

                  if (!seen && sender != _userId) {
                    setState(() {
                      messageCount = messageCount + 1;
                    });
                  }
                }
              });
            }
          }
        });
      }

    } on FirebaseException catch (e) {
      Fluttertoast.showToast(msg: "Something went wrong!");
      debugPrint("Error MemePage $e");
    } catch (e) {
      Fluttertoast.showToast(msg: "Cant retrieve messages!");
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  // Dispose
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  // Handle double-back to exit
  DateTime? _lastBackPressed;
  final Duration _backPressThreshold = const Duration(seconds: 2);

  Future<bool> _onWillPop() async {
    final now = DateTime.now();
    final backButtonNotPressedRecently =
        _lastBackPressed == null ||
            now.difference(_lastBackPressed!) > _backPressThreshold;

    if (backButtonNotPressedRecently) {
      _lastBackPressed = now;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Press back again to exit'),
          duration: _backPressThreshold,
        ),
      );
      _onItemTapped(0);
      return false;
    }
    return true;
  }

  // 1–9 UI improvements in the build method, but same structure
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        // (1) Light-gray background
        backgroundColor: backgroundColor,
        body: Stack(
          children: [
            Align(
              alignment: Alignment.center,
              child: IndexedStack(
                index: _currentIndex,
                children: _pages,
              ),
            ),
            // (8) Bottom Banner Ad with small margin, but same logic
            if (_bannerAd != null && _isBottomLoaded && !_bottomBannerAddedToTree)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 4), // <-- Add a bit of space
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
              ),
          ],
        ),
        // (7) Bottom nav aesthetic improvements
        bottomNavigationBar: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          padding: const EdgeInsets.symmetric(vertical: 0),
          decoration: BoxDecoration(
            color: contentTextColor, // Dark for contrast
            borderRadius: BorderRadius.circular(14), // (3) Smoother corners
            boxShadow: [
              BoxShadow(
                color: contentTextColor.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: SizedBox(
            height: 85, // Slightly smaller
            child: BottomNavigationBar(
              backgroundColor: Colors.transparent,
              selectedItemColor: textColor,
              unselectedItemColor: textColor.withOpacity(0.7),
              showUnselectedLabels: true,
              currentIndex: _currentIndex,
              onTap: _onItemTapped,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              items: [
                // Home
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildNavCircle(
                        isActive: _currentIndex == 0,
                        icon: Icons.home,
                      ),
                    ],
                  ),
                  label: "Home",
                ),
                // Settings
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildNavCircle(
                        isActive: _currentIndex == 1,
                        icon: Icons.settings,
                      ),
                    ],
                  ),
                  label: "Settings",
                ),
                // Add Meme
                if(_user != null && !_user.isAnonymous)
                  BottomNavigationBarItem(
                    icon: GestureDetector(
                      onTap: () => _onItemTapped(2),
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: buttonColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: buttonColor.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ],
                          border: Border.all(
                            color: textColor,
                            width: 3,
                          ),
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 30,
                        ),
                      ),
                    ),
                    label: "",
                  ),
                  // Inbox
                if(_user != null && !_user.isAnonymous)
                  BottomNavigationBarItem(
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _buildNavCircle(
                          isActive: _currentIndex == 3,
                          icon: Icons.message,
                        ),
                        if (messageCount > 0)
                          Positioned(
                            right: -6,
                            top: -6,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                messageCount > 9 ? "9+" : messageCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    label: "Inbox",
                  ),
                  // Account
                if(_user != null && !_user.isAnonymous)
                  BottomNavigationBarItem(
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _buildNavCircle(
                          isActive: _currentIndex == 4,
                          icon: Icons.account_circle,
                        ),
                      ],
                    ),
                    label: "Account",
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // A helper to style each nav icon in a circle
  Widget _buildNavCircle({required bool isActive, required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        color: isActive ? textColor.withOpacity(0.1) : Colors.transparent,
        shape: BoxShape.circle,
        boxShadow: isActive
            ? [
          BoxShadow(
            color: textColor.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ]
            : [],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Icon(icon, size: 26),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final MemePageState memePage;
  const HomePage({super.key, required this.memePage});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int total_clicked_meme = 0;
  int meme_count = 0;

  // Internet + Lifecycle
  late final StreamSubscription<InternetStatus> _subscription;
  late final AppLifecycleListener _listener;
  late MemePageState memePageState;

  bool _retrievingMemes = false;
  int currentMemeIndex = 0;

  // Firebase
  final User? _user = FirebaseAuth.instance.currentUser;
  List<String> imagesUrl = [];
  final List<Map<String, dynamic>> _memes = [];
  Map<String, dynamic> myData = {
    "following": [],
    "followers": [],
    "posts": []
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    memePageState = widget.memePage;
    _retrieveMemes(); // <-- All firebase logic intact

    try {
      _subscription = InternetConnection().onStatusChange.listen((status) {
        switch (status) {
          case InternetStatus.connected:
            debugPrint("Internet has been connected");
            break;
          case InternetStatus.disconnected:
            debugPrint("Internet has been disconnected");
            break;
        }
      });

      _listener = AppLifecycleListener(
        onResume: _subscription.resume,
        onHide: _subscription.pause,
        onPause: _subscription.pause,
      );
    } catch (e) {
      debugPrint("Error in initialization. HomePage: $e");
    }
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    try {
      if (state == AppLifecycleState.paused) {
        debugPrint("App is paused.");
      } else if (state == AppLifecycleState.resumed) {
        debugPrint("App has resumed");
        // Precache images again
        for (String url in imagesUrl) {
          await precacheImage(
            NetworkImage(url),
            navigatorKey.currentContext!,
          );
        }
      }
    } catch (e) {
      debugPrint("Error occurred. MemePage LifeAppCycle: $e");
    }
  }

  // Retrieve Memes (Firebase logic untouched)
  Future<void> _retrieveMemes() async {
    setState(() {
      _retrievingMemes = true;
    });

    DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
    DatabaseReference memesRef = FirebaseDatabase.instance.ref("Memes");

    final userSnapshot = await userRef.child(_user!.uid).get();

    final following = userSnapshot.child("following").children;
    final followers = userSnapshot.child("followers").children;
    final posts = userSnapshot.child("posts").children;

    List<String> newFollowing = [];
    for (DataSnapshot snapshot in following) {
      if (snapshot.exists && !myData["following"].contains(snapshot.key)) {
        newFollowing.add(snapshot.key.toString());
      }
    }
    if (newFollowing.isNotEmpty) {
      setState(() {
        myData["following"] = newFollowing;
      });
    }

    List<String> newFollowers = [];
    for (DataSnapshot snapshot in followers) {
      if (snapshot.exists && !myData["followers"].contains(snapshot.key)) {
        newFollowers.add(snapshot.key.toString());
      }
    }
    if (newFollowers.isNotEmpty) {
      setState(() {
        myData["followers"] = newFollowers;
      });
    }

    List<Map<String, dynamic>> newPosts = [];
    for (DataSnapshot snapshot in posts) {
      if (snapshot.exists) {
        bool postExists =
        myData["posts"].any((post) => post["id"] == snapshot.key.toString());
        if (postExists) continue;
        newPosts.add({
          "id": snapshot.key.toString(),
          "date": snapshot.child("date").value.toString(),
        });
      }
    }
    if (newPosts.isNotEmpty) {
      setState(() {
        myData["posts"] = newPosts;
      });
    }

    List<String> friends = [
      ...myData["followers"],
      ...myData["following"],
    ];
    friends.add(_user.uid);

    List<String> friendPosts = [];
    if (friends.isNotEmpty) {
      for (String id in friends) {
        try {
          final friendPost =
          await userRef.child(id).child("posts").limitToLast(5).get();
          if (friendPost.exists) {
            List<String> friendKeys =
            (friendPost.value as Map).keys.cast<String>().toList();
            friendPosts.addAll(friendKeys);
          }
        } catch (e) {
          debugPrint("Error occurred. MemePage $e");
        }
      }
    }

    if (friendPosts.isNotEmpty) {
      for (String postId in friendPosts) {
        _getMemes(memesRef, userRef, postId);
      }
    } else {
      // get last 100 posts if no friend posts
      _getNewMemes();
    }
  }
  void displayAd(){
    if (meme_count >= 12){
      InterstitialAdManager.showAd();
      setState(() {
        meme_count = 0;
      });
    }
    meme_count++;
  }

  Future<void> _getNewMemes() async {
    DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
    DatabaseReference memesRef = FirebaseDatabase.instance.ref("Memes");
    final memesSnap = await memesRef.limitToFirst(100).get();

    if (memesSnap.children.isEmpty) {
      setState(() {
        _retrievingMemes = false;
      });
      return;
    }

    for (DataSnapshot snapshot in memesSnap.children) {
      if (snapshot.exists) {
        String key = snapshot.key.toString();
        if (!_memes.any((meme) => meme["memeID"] == key)) {
          _getMemes(memesRef, userRef, key);
        }
      }
    }
  }

  Future<void> _getMemes(
      DatabaseReference memeRef,
      DatabaseReference userRef,
      String postId,
      ) async {
    memeRef.child(postId).onValue.listen((event) async {
      DataSnapshot snapshot = event.snapshot;
      if (snapshot.exists) {
        String memeID = snapshot.child("memeID").value.toString();
        String totalShare = snapshot.child("totalShare").value.toString();
        String videoUserid = snapshot.child("userID").value.toString();
        String memeDateString = snapshot.child("date").value.toString();
        int memeDateMillis = int.tryParse(memeDateString) ?? 0;

        // Convert date
        String formattedDate = Global().millisToDate(memeDateString);

        // Get user info
        final videoUser = await userRef.child(videoUserid).get();
        String username = videoUser.child("username").value.toString();
        String userImageUri = videoUser.child("imageUri").value.toString().isNotEmpty
            ? videoUser.child("imageUri").value.toString()
            : "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486";

        bool memeExists = _memes.any((m) => m["memeID"] == memeID);

        // Comments
        List<Map<String, dynamic>> comments = [];
        if (snapshot.hasChild("comments")) {
          final dataComments = snapshot.child("comments").children;
          for (DataSnapshot comment in dataComments) {
            if (comment.exists) {
              Map<String, dynamic> commentMap = {
                "ID": comment.child("ID").value.toString(),
                "uid": comment.child("uid").value.toString(),
                "date": comment.child("date").value.toString(),
                "text": comment.child("text").value.toString(),
                "comments": []
              };
              if (comment.hasChild("comments")) {
                for (DataSnapshot reply
                in comment.child("comments").children) {
                  if (reply.exists) {
                    Map<String, dynamic> commentReply = {
                      "ID": reply.child("ID").value.toString(),
                      "uid": reply.child("uid").value.toString(),
                      "date": reply.child("date").value.toString(),
                      "text": reply.child("text").value.toString(),
                    };
                    setState(() {
                      commentMap["comments"].add(commentReply);
                    });
                  }
                }
              }
              setState(() {
                comments.add(commentMap);
              });
            }
          }
        }

        // Likes
        List<String> likes = [];
        if (snapshot.hasChild("likes")) {
          final dataLikes = snapshot.child("likes").children;
          for (DataSnapshot like in dataLikes) {
            if (like.exists) {
              setState(() {
                likes.add(like.key.toString());
              });
            }
          }
        }
        bool? liked = likes.contains(_user!.uid);
        bool amFollowing = myData["following"].contains(videoUserid);
        bool isMe = _user.uid == videoUserid;

        // Meme details
        String memeUri = snapshot.child("memeUri").value.toString();
        String caption = snapshot.child("caption").value.toString();
        String type = snapshot.child("type").value.toString();

        // Precache if image
        if (type == "image") {
          imagesUrl.add(memeUri);
          await precacheImage(
            NetworkImage(memeUri),
            navigatorKey.currentContext!,
          );
        }

        Map<String, dynamic> newMeme = {
          "userID": videoUserid,
          "memeUri": memeUri,
          "date": formattedDate,
          "memeID": memeID,
          "caption": caption,
          "totalShare": totalShare,
          "type": type,
          "username": username,
          "imageUri": userImageUri,
          "likes": likes,
          "comments": comments,
          "liked": liked,
          "amFollowing": amFollowing,
          "isMe": isMe
        };

        if (memeExists) {
          for (int i = 0; i < _memes.length; i++) {
            if (_memes[i]["memeID"] == memeID) {
              // Compare old vs new comments
              String oldCommentsHash =
              Global().generateHash(_memes[i]["comments"]);
              String newCommentsHash = Global().generateHash(comments);

              setState(() {
                if (oldCommentsHash != newCommentsHash) {
                  _memes[i]["comments"] = comments;
                }
                _memes[i]["likes"] = likes;
                _memes[i]["totalShare"] = totalShare;
              });
              break;
            }
          }
        } else {
          DateTime memeDate =
          DateTime.fromMillisecondsSinceEpoch(memeDateMillis);
          DateTime now = DateTime.now();
          Duration difference = now.difference(memeDate);

          // Place new meme at top if it's <30mins old & from me or someone I follow
          if (difference.inMinutes <= 30 &&
              !difference.isNegative &&
              (videoUserid == _user.uid ||
                  myData["followers"].contains(videoUserid) ||
                  myData["following"].contains(videoUserid))) {
            setState(() {
              _memes.insert(0, newMeme);
            });
          } else {
            setState(() {
              _memes.add(newMeme);
            });
          }
        }
        setState(() {
          _retrievingMemes = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _listener.dispose();
    _subscription.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshMemes() async {
    setState(() {
      _memes.clear();
      imagesUrl.clear();
    });
    _retrieveMemes();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshMemes,
      child: Scaffold(
        backgroundColor: backgroundColor, // Match MemePage background
        body: Stack(
          children: [
            Align(
              alignment: Alignment.center,
              child: _memes.isEmpty
                  ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_retrievingMemes) ...[
                      const Icon(Icons.info, color: buttonColor, size: 30),
                      const SizedBox(height: 10),
                      const Text(
                        "Nothing to show!",
                        style: TextStyle(
                          color: buttonColor,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ] else ...[
                      const CircularProgressIndicator(color: buttonColor),
                      const SizedBox(height: 10),
                      const Text(
                        "Loading...",
                        style: TextStyle(
                          color: contentTextColor,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              )
                  : PageView.builder(
                scrollDirection: Axis.vertical,
                itemCount: _memes.length,
                onPageChanged: (index) {
                  displayAd();
                  setState(() {
                    currentMemeIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  final meme = _memes[index];
                  return Padding(
                    padding: const EdgeInsets.only(
                      left: 8.0,
                      right: 8.0,
                      top: 28.0,
                      bottom: 4,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // The main card
                        SingleChildScrollView(
                         child: Center(
                            child: Card(
                              // (3) Smoother corners
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              color: textColor, // White card
                              elevation: 8.0,
                              child: Container(
                                height:
                                MediaQuery.of(context).size.height * 0.65,
                                width:
                                MediaQuery.of(context).size.width * 0.9,
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // (9) User Info
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16.0,
                                        horizontal: 16.0,
                                      ),
                                      child: Column(
                                        children: [
                                          Center(
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                GestureDetector(
                                                  onTap: () {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            AccountPage(
                                                              passUserId:
                                                              meme["userID"],
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                  child: CircleAvatar(
                                                    radius: 25,
                                                    backgroundColor:
                                                    borderColor,
                                                    backgroundImage:
                                                    NetworkImage(
                                                      meme["imageUri"],
                                                    ),
                                                  ),
                                                ),
                                                if (!myData["following"]
                                                    .contains(
                                                    meme["userID"]) &&
                                                    !meme["isMe"])
                                                  Positioned(
                                                    bottom: 0,
                                                    right: 0,
                                                    child: CircleAvatar(
                                                      radius: 10,
                                                      backgroundColor:
                                                      textColor,
                                                      child: Center(
                                                        child: IconButton(
                                                          icon: const Icon(
                                                            Icons.add,
                                                            color:
                                                            buttonColor,
                                                            size: 14,
                                                          ),
                                                          onPressed:
                                                              () async {
                                                            if(_user != null && !_user.isAnonymous){
                                                              DatabaseReference
                                                              userRef =
                                                              FirebaseDatabase
                                                                  .instance
                                                                  .ref(
                                                                  "Users");
                                                              String date = DateTime
                                                                  .now()
                                                                  .millisecondsSinceEpoch
                                                                  .toString();
                                                              Map<String,
                                                                  dynamic> updates = {
                                                                "/${_user.uid}/following/${meme["userID"]}":
                                                                {
                                                                  "uid":
                                                                  meme["userID"],
                                                                  "fromDate":
                                                                  date
                                                                },
                                                                "/${meme["userID"]}/followers/${_user.uid}":
                                                                {
                                                                  "uid":
                                                                  _user.uid,
                                                                  "fromDate":
                                                                  date
                                                                }
                                                              };
                                                              await userRef
                                                                  .update(
                                                                  updates);
                                                              setState(() {
                                                                myData["following"]
                                                                    .add(meme[
                                                                "userID"]);
                                                                meme["amFollowing"] =
                                                                true;
                                                              });
                                                              Fluttertoast
                                                                  .showToast(
                                                                msg:
                                                                "Started following ${meme["username"]}",
                                                              );
                                                            }else{
                                                              Progress().showSnackBar("Anonymous user!!!");
                                                            }

                                                          },
                                                          padding:
                                                          EdgeInsets
                                                              .zero,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          // Username & Date
                                          Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                            children: [
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (context) =>
                                                          AccountPage(
                                                            passUserId:
                                                            meme["userID"],
                                                          ),
                                                    ),
                                                  );
                                                },
                                                child: Text(
                                                  meme["username"] ?? "",
                                                  style:
                                                  contentTextStyle.copyWith(
                                                    fontWeight:
                                                    FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                meme["date"] ?? "",
                                                style:
                                                contentTextStyle.copyWith(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Meme content
                                    Expanded(
                                      child: Padding(
                                        padding:
                                        const EdgeInsets.only(top: 8.0),
                                        child: _buildMemeContent(meme),
                                      ),
                                    ),
                                    // Action icons
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Container(
                                        padding: const EdgeInsets.all(8.0),
                                        decoration: BoxDecoration(
                                          color: textColor,
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black12,
                                              blurRadius: 8,
                                              offset: Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                          children: [
                                            // Like
                                            GestureDetector(
                                              onTap: () {
                                                if (_user != null && !_user.isAnonymous) {
                                                  String userId = _user.uid;
                                                  DatabaseReference memeRef =
                                                  FirebaseDatabase
                                                      .instance
                                                      .ref(
                                                    "Memes/${meme["memeID"]}/likes/$userId",
                                                  );
                                                  if (meme["likes"]
                                                      .contains(userId)) {
                                                    memeRef
                                                        .remove()
                                                        .then((onValue) {
                                                      setState(() {
                                                        meme["liked"] =
                                                        false;
                                                      });
                                                    });
                                                  } else {
                                                    int date = DateTime.now()
                                                        .millisecondsSinceEpoch;
                                                    memeRef
                                                        .set(
                                                      Likes(
                                                        userId,
                                                        date.toString(),
                                                      ).toMap(),
                                                    )
                                                        .then((onValue) {
                                                      setState(() {
                                                        meme["liked"] =
                                                        true;
                                                      });
                                                    });
                                                  }
                                                }else{
                                                  Progress().showSnackBar("Anonymous account!!!");
                                                }
                                              },
                                              child: Container(
                                                padding: const EdgeInsets
                                                    .symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: textColor,
                                                  borderRadius:
                                                  BorderRadius.circular(
                                                      12),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                      color: Colors.black12,
                                                      blurRadius: 6,
                                                      offset: Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                  MainAxisSize.min,
                                                  children: [
                                                    meme["liked"] == true
                                                        ? const Icon(
                                                      Icons.favorite,
                                                      color:
                                                      Colors.red,
                                                    )
                                                        : const Icon(
                                                      Icons
                                                          .favorite_border_outlined,
                                                      color:
                                                      contentTextColor,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      meme["likes"]
                                                          .length
                                                          .toString(),
                                                      style:
                                                      contentTextStyle
                                                          .copyWith(
                                                        color:
                                                        contentTextColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            // Comment
                                            GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => CommentsPage(
                                                      initialComments: const [],
                                                      memeID: meme["memeID"],
                                                      memeUserID: meme["userID"],
                                                    ),
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: textColor,
                                                  borderRadius: BorderRadius.circular(12),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                      color: Colors.black12,
                                                      blurRadius: 6,
                                                      offset: Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.comment,
                                                      color: contentTextColor,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      meme["comments"].length.toString(),
                                                      style: contentTextStyle.copyWith(
                                                        color: contentTextColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            // Share
                                            GestureDetector(
                                              onTap: () {
                                                if(_user != null && !_user.isAnonymous){
                                                  showModalBottomSheet(
                                                    context: context,
                                                    shape:
                                                    const RoundedRectangleBorder(
                                                      borderRadius:
                                                      BorderRadius.vertical(
                                                        top: Radius.circular(20),
                                                      ),
                                                    ),
                                                    isScrollControlled: true,
                                                    builder:
                                                        (BuildContext context) {
                                                      return SharePage(
                                                        meme: meme,
                                                      );
                                                    },
                                                  );
                                                }else{
                                                  Progress().showSnackBar("Anonymous user!!!");
                                                }

                                              },
                                              child: Container(
                                                padding: const EdgeInsets
                                                    .symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: textColor,
                                                  borderRadius:
                                                  BorderRadius.circular(
                                                      12),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                      color: Colors.black12,
                                                      blurRadius: 6,
                                                      offset:
                                                      Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                  MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.share,
                                                      color:
                                                      contentTextColor,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      meme["totalShare"]
                                                          .toString(),
                                                      style:
                                                      contentTextStyle
                                                          .copyWith(
                                                        color:
                                                        contentTextColor,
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
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // "Show more" if we are on the last meme
                        if (currentMemeIndex == _memes.length - 1)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _retrievingMemes = true;
                                    });
                                    _getNewMemes();
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: buttonColor,
                                  ),
                                  child: const Text(
                                    "Show more",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (_retrievingMemes)
                                  const SizedBox(width: 15),
                              ],
                            ),
                          ),
                      ],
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


  Widget _buildMemeContent(Map<String, dynamic> meme) {
    String type = meme["type"];
    String caption = meme["caption"] ?? "";

    if (type == "image") {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () {
                if (total_clicked_meme >= 5 ){

                  InterstitialAdManager.showAd();
                  setState(() {
                    total_clicked_meme = 0;
                  });
                }
                setState(() {
                  total_clicked_meme++;
                });
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MemeScreen(
                      memeID: meme["memeID"],
                    ),
                  ),
                );
              },
              child: Image.network(
                meme["memeUri"],
                fit: BoxFit.contain,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) {
                    return child;
                  } else {
                    return Center(
                      child: CircularProgressIndicator(
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                            (progress.expectedTotalBytes ?? 1)
                            : null,
                        color: buttonColor,
                      ),
                    );
                  }
                },
                errorBuilder: (ctx, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 50),
                        Text(
                          "No internet",
                          style: contentTextStyle.copyWith(
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Positioned(
              bottom: 16.0,
              left: 16.0,
              right: 16.0,
              child: ExpandableCaption(
                caption: caption,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (type == "video") {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            VideoWidget(videoPath: meme["memeUri"]),
            Positioned(
              bottom: 16.0,
              left: 16.0,
              right: 16.0,
              child: ExpandableCaption(
                caption: caption,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (type == "text") {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (ctx) => MemeScreen(memeID: meme["memeID"]),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: textColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withOpacity(0.5),
                    spreadRadius: 2,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Scrollbar(
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: contentTextColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      return const SizedBox.shrink();
    }
  }
}
