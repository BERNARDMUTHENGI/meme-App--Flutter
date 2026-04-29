import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/alertDialog.dart';
import 'package:memes_app/views/memeModel.dart';
import 'package:memes_app/views/progress.dart';
import '../constants.dart'; // Your constants file with colors/text styles
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CommentsPage extends StatefulWidget {
  final List<Map<String, dynamic>> initialComments;
  final String memeID;
  final String memeUserID;

  const CommentsPage({
    super.key,
    required this.initialComments,
    required this.memeID,
    required this.memeUserID,
  });

  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  late List<Map<String, dynamic>> initComments;
  List<Map<String, dynamic>> comments = [];
  late String memeID;
  late String memeUserID;
  final TextEditingController _commentController = TextEditingController();
  final Map<String, TextEditingController> _replyControllers = {};
  String? currentReplyCommentID;
  User? user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    initComments = widget.initialComments;
    memeID = widget.memeID;
    memeUserID = widget.memeUserID;
    if (memeID.isNotEmpty) {
      _checkComments();
    }
  }

  Future<void> _checkComments() async {
    DatabaseReference memeRef =
    FirebaseDatabase.instance.ref("Memes/$memeID/comments");
    memeRef.onValue.listen((event) async {
      for (DataSnapshot dataSnapshot in event.snapshot.children) {
        if (dataSnapshot.exists) {
          String key = dataSnapshot.key.toString();
          bool containsTarget = comments.any((comment) => comment['id'] == key);

          String uid = dataSnapshot.child("uid").value.toString();
          String textComment = dataSnapshot.child("text").value.toString();
          String date = dataSnapshot.child("date").value.toString();

          DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
          final data = await userRef.child(uid).get();
          String username = data.child("username").value.toString();
          String imageUri = data.child("imageUri").value.toString();

          List<Map<String, dynamic>> replyList = [];

          if (dataSnapshot.hasChild("comments")) {
            final replies = dataSnapshot.child("comments").children;
            for (DataSnapshot reply in replies) {
              String replyId = reply.key.toString();
              String replyUid = reply.child("uid").value.toString();
              String replyText = reply.child("text").value.toString();
              String replyDate = reply.child("date").value.toString();

              final dataReplyUser = await userRef.child(replyUid).get();
              String replyUsername =
              dataReplyUser.child("username").value.toString();
              String replyImageUri =
              dataReplyUser.child("imageUri").value.toString();

              replyList.add({
                "uid": replyUid,
                "id": replyId,
                "text": replyText,
                "date": replyDate,
                "username": replyUsername,
                "imageUri": replyImageUri.isNotEmpty
                    ? replyImageUri
                    : "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486"
              });
            }
          }

          Map<String, dynamic> commentMap = {
            "uid": uid,
            "id": key,
            "user": username,
            "text": textComment,
            "imageUri": imageUri.isNotEmpty
                ? imageUri
                : "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486",
            "date": date,
            "comments": replyList,
          };

          if (!containsTarget) {
            setState(() {
              comments.add(commentMap);
              _replyControllers[key] = TextEditingController();
            });
          } else {
            for (int i = 0; i < comments.length; i++) {
              if (comments[i]["id"] == key) {
                String initialHash =
                Global().generateHash(comments[i]["comments"]);
                String currentHash = Global().generateHash(replyList);
                if (initialHash != currentHash) {
                  setState(() {
                    comments[i]["comments"] = replyList;
                  });
                }
              }
            }
          }
        }
      }
    });
  }

  Future<void> _submitCommentOrReply() async {
    String text = _commentController.text;
    if (text.isEmpty || user == null) return;

    if (currentReplyCommentID == null) {
      await _addComment(text);
    } else {
      await _replyComment(currentReplyCommentID!, text);
    }

    setState(() {
      _commentController.clear();
      currentReplyCommentID = null;
    });
  }

  Future<void> _addComment(String commentText) async {
    if (user != null && commentText.isNotEmpty) {
      try {
        DatabaseReference memeRef =
        FirebaseDatabase.instance.ref("Memes/$memeID/");
        String? commentID = memeRef.child("comments").push().key;
        Comments comment = Comments(
          commentID!,
          user!.uid,
          DateTime.now().millisecondsSinceEpoch.toString(),
          commentText,
        );
        await memeRef.child("comments").child(commentID).set(comment.toMap());
        Fluttertoast.showToast(msg: "Comment sent");
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: $e");
        Alert().showErrorDialog("Error $e");
      }
    }
  }

  Future<void> _replyComment(String commentID, String replyText) async {
    if (user != null && replyText.isNotEmpty) {
      try {
        DatabaseReference replyRef = FirebaseDatabase.instance
            .ref("Memes/$memeID/comments/$commentID/comments");
        String? replyID = replyRef.push().key;
        Comments reply = Comments(
          replyID!,
          user!.uid,
          DateTime.now().millisecondsSinceEpoch.toString(),
          replyText,
        );
        await replyRef.child(replyID).set(reply.toMap());
        Fluttertoast.showToast(msg: "Reply sent");
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: $e");
        Alert().showErrorDialog("Error $e");
      }
    }
  }

  void _showDeleteDialog(
      BuildContext context, {
        required VoidCallback onDelete,
      }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete", style: contentTextStyle),
        content: const Text(
          "Are you sure you want to delete this item?",
          style: contentTextStyle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel", style: contentTextStyle),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onDelete();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete", style: contentTextStyle),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor, // Use your existing background color
      appBar: AppBar(
        title: const Text("Comments"),
        backgroundColor: buttonColor, // Customize as per your app theme
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row for text field + Send button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    style: contentTextStyle,
                    decoration: InputDecoration(
                      hintText: currentReplyCommentID == null
                          ? "Add a comment..."
                          : "Write a reply...",
                      hintStyle: contentTextStyle.copyWith(
                        color: Colors.grey.shade600,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: const BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: const BorderSide(color: buttonColor),
                      ),
                    ),
                    onSubmitted: (_) => _submitCommentOrReply(),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: (){
                    if(user != null && !user!.isAnonymous){
                      _submitCommentOrReply();
                    }else{
                      Progress().showSnackBar("Anonymous user!!!");
                    }

                  },
                  child: Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: buttonColor,
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Icon(Icons.send, color: textColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Comments list
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: comments.map((comment) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      child: GestureDetector(
                        onLongPress: () {
                          // Only the meme owner or comment owner can delete
                          if ((memeUserID == user!.uid) ||
                              comment["uid"] == user!.uid) {
                            _showDeleteDialog(
                              context,
                              onDelete: () async {
                                DatabaseReference commentsRef = FirebaseDatabase
                                    .instance
                                    .ref("Memes/$memeID/comments");
                                try {
                                  await commentsRef.child(comment["id"]).remove();
                                  setState(() {
                                    comments.remove(comment);
                                  });
                                  Fluttertoast.showToast(msg: "Comment deleted");
                                } on FirebaseException {
                                  Fluttertoast.showToast(
                                      msg: "Cannot serve your request now!");
                                } catch (e) {
                                  Fluttertoast.showToast(
                                      msg: "Something went wrong");
                                }
                              },
                            );
                          }
                        },
                        child: _buildCommentBubble(comment),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  // Helper widget to build the main comment bubble
  Widget _buildCommentBubble(Map<String, dynamic> comment) {
    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        // "Ovalish" bubble feel
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Commenter info
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: NetworkImage(comment["imageUri"]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment['user'] ?? 'Unknown',
                      style: contentTextStyle.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      comment['text'] ?? '',
                      style: contentTextStyle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Reply button
          InkWell(
            onTap: () {
              setState(() {
                currentReplyCommentID = comment['id'];
              });
            },
            child: Text(
              "Reply",
              style: contentTextStyle.copyWith(
                color: buttonColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Render replies in smaller bubbles
          for (var reply in comment['comments'])
            Container(
              margin: const EdgeInsets.only(left: 40.0, top: 8.0),
              child: GestureDetector(
                onLongPress: () {
                  if (memeUserID == user!.uid ||
                      comment["uid"] == user!.uid ||
                      reply['uid'] == user!.uid) {
                    _showDeleteDialog(
                      context,
                      onDelete: () async {
                        DatabaseReference commentsRef = FirebaseDatabase.instance
                            .ref("Memes/$memeID/comments");
                        try {
                          await commentsRef
                              .child(comment["id"])
                              .child("comments")
                              .child(reply['id'])
                              .remove();
                          Fluttertoast.showToast(msg: "Reply deleted");
                        } on FirebaseException {
                          Fluttertoast.showToast(
                              msg: "Can't serve request at the moment");
                        } catch (e) {
                          Fluttertoast.showToast(msg: "Something went wrong");
                        }
                      },
                    );
                  }
                },
                child: _buildReplyBubble(reply),
              ),
            ),
        ],
      ),
    );
  }

  // Helper widget to build the reply bubble
  Widget _buildReplyBubble(Map<String, dynamic> reply) {
    return Container(
      padding: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        // More subtle bubble shape for replies
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage: NetworkImage(reply["imageUri"]),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reply['username'] ?? 'Unknown',
                  style: contentTextStyle.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reply['text'] ?? '',
                  style: contentTextStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}