import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:memes_app/global.dart';

class PostWidget extends StatelessWidget {
  final String postType; // 'text' or 'image'
  final String content;
  final String imageUri;
  final String postId;
  final VoidCallback onTap;
  final String memeUid;
  final User user;
  final VoidCallback delete;


  const PostWidget({
    required this.postType,
    required this.content,
    required this.imageUri,
    required this.postId,
    required this.onTap,
    required this.memeUid,
    required this.user,
    required this.delete,
    super.key,
  });

  Future<void> showDeleteDialog()async{
    if(memeUid == user.uid){
      showDialog(
        context: navigatorKey.currentContext!,
        builder: (ctx) => AlertDialog(
          title: const Text("Delete Post"),
          content: const Text("Are you sure you want to delete this Post?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                delete();
              },
              child: const Text("Delete"),
            ),
          ],
        ),
      );

    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: showDeleteDialog,
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        elevation: 5,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: SingleChildScrollView(
            child: postType == 'text'
                ? _buildTextPost()
                : _buildImagePost(),
          ),
        ),
      ),
    );
  }

  // Center text posts
  Widget _buildTextPost() {
    return Center(
      child: Text(
        content,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 16,
          color: Colors.black87,
        ),
      ),
    );
  }

  // For image posts
  Widget _buildImagePost() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center, // Centers content vertically
        crossAxisAlignment: CrossAxisAlignment.center, // Centers content horizontally
        children: [
          // Display the image
          Container(
            width: double.infinity,
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              image: DecorationImage(
                image: NetworkImage(imageUri),
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Center the caption below the image
          Text(
            content,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
