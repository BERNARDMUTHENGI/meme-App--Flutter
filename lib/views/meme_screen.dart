
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:memes_app/global.dart';

class MemeScreen extends StatefulWidget{
  String memeID;


  MemeScreen({super.key, required this.memeID});
  @override
  MemeScreenState createState()=> MemeScreenState();
}
class MemeScreenState extends State<MemeScreen> {
  late String memeID;
  final User? _user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic> meme = {};
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    memeID = widget.memeID;
    if(memeID.isNotEmpty){
      _loadMeme();
    }
  }
  Future<void> _loadMeme() async{
    DatabaseReference memeRef = FirebaseDatabase.instance.ref("Memes/$memeID");
    DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
    //Progress().showLoadingDialog("Please wait");
    try{
      Fluttertoast.showToast(msg: "Please wait...");

      final snapshot = await memeRef.get();
      if (snapshot.exists) {
        String memeID = snapshot.child("memeID").value.toString();
        String totalShare = snapshot.child("totalShare").value.toString();
        String videoUserid = snapshot.child("userID").value.toString();
        String memeDateString = snapshot.child("date").value.toString();

        String formattedDate = Global().millisToDate(memeDateString);

        final videoUser = await userRef.child(videoUserid).get();
        String username = videoUser.child("username").value.toString();
        String? userImageUri = videoUser.child("imageUri").value.toString().isNotEmpty ?videoUser.child("imageUri").value.toString() : "https://ik.imagekit.io/anthonyalando/Soft_Connect/user.png?updatedAt=1682239876486";
        //check if meme has been added

        List<Map<String, dynamic>> comments = [];
        if(snapshot.hasChild("comments")){
          final dataComments = snapshot.child("comments").children;
          for(DataSnapshot comment in dataComments){
            if(comment.exists){
              //comment available
              Map<String, dynamic> commentMap = {
                "ID": comment.child("ID").value.toString(),
                "uid": comment.child("uid").value.toString(),
                "date": comment.child("date").value.toString(),
                "text": comment.child("text").value.toString(),
                "comments":[]
              };
              if(comment.hasChild("comments")){
                //comment has replies
                for(DataSnapshot reply in comment.child("comments").children){
                  if(reply.exists){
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
              comments.add(commentMap);
            }
          }
        }
        List<String> likes = [];
        if(snapshot.hasChild("likes")){
          //meme has been liked
          final dataLikes = snapshot.child("likes").children;
          for(DataSnapshot like in dataLikes){
            if(like.exists){
              setState(() {
                likes.add(like.key.toString());
              });
            }
          }
        }

        bool? liked = likes.contains(_user!.uid);

        String memeUri = snapshot.child("memeUri").value.toString();
        String caption =snapshot.child("caption").value.toString();
        String type = snapshot.child("type").value.toString();

        setState(() {
          meme = {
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
            "liked":liked,
          };
        });


      }
      //Navigator.of(navigatorKey.currentContext!).pop();
    }on FirebaseException {
      //Navigator.of(navigatorKey.currentContext!).pop();

      Fluttertoast.showToast(msg: 'Cant serve request now');
    }catch (e){
      //Navigator.of(navigatorKey.currentContext!).pop();

      Fluttertoast.showToast(msg: "Something went wrong");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:const Text('Meme It', style: TextStyle(fontWeight: FontWeight.bold),),
        backgroundColor: const Color(0xFFF8F8F8),
        centerTitle: true,
      ),
        body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: SingleChildScrollView(
            child: Center( // Centers the card vertically and horizontally
              child: Card(
                elevation: 8.0, // Set elevation for the shadow effect
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.0), // Rounded corners
                ),
                child: Container(
                  color: Colors.white,
                  height: MediaQuery.of(context).size.height * 0.75, // 3/4 of screen height
                  width: MediaQuery.of(context).size.width * 0.9, // Card width should be 90% of the screen width
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (meme["type"] == "image")
                      // Display meme image if the type is 'image'
                        Column(
                          children: [
                            Image.network(
                              meme["memeUri"],
                              height: MediaQuery.of(context).size.height * 0.5, // 1/2 screen height for image
                              width: MediaQuery.of(context).size.width * 0.8, // 80% width
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(height: 10), // Add space between image and caption
                            Text(
                              meme["caption"],
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        )
                      else if (meme["type"] == "text")
                      // Display caption if the type is 'text'
                        Text(
                          meme["caption"],
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

    );
  }
}


