import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/memeModel.dart';
import 'package:memes_app/views/progress.dart';
import '../constants.dart'; // Make sure to import your constants
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';




class TextMemePage extends StatefulWidget {
  const TextMemePage({super.key});

  @override
  _TextMemePageState createState() => _TextMemePageState();
}

class _TextMemePageState extends State<TextMemePage> {
  User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _controller = TextEditingController();
  String errorMessage = '';
  bool isSubmitEnabled = true; // Tracks if the submit button should be enabled

  // Method to count the words in the text field
  int wordCount(String text) {
    // Split the text by spaces and count non-empty words
    return text.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
  }

  // Method to check if any word exceeds the 28-character limit
  bool hasLongWord(String text) {
    // Split text into words and check the length of each
    return text.trim().split(RegExp(r'\s+')).any((word) => word.length > 28);
  }
  Future<void> _submitMemeText(String meme) async{
    if(user != null){
      try{
        DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
        DatabaseReference memeRef = FirebaseDatabase.instance.ref("Memes");



        Progress().showLoadingDialog("Uploading...");
        String key = memeRef.push().key.toString();
        String date = DateTime.now().millisecondsSinceEpoch.toString();
        MemeModel memeModel = MemeModel(user!.uid, "", date,
            key, meme, 0, "text");
        await memeRef.child(key).update(memeModel.toMap());

        await userRef.child(user!.uid).child("posts").update({
          key:{
            "memeId": key,
            "date": date
          }
        });
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(msg: "Uploaded successfully");

        setState(() {
          _controller.clear();
        });
        //Navigator.push(navigatorKey.currentContext!, MaterialPageRoute(builder: (context)=> const MemePage()));
      }on FirebaseException {
        Navigator.of(navigatorKey.currentContext!).pop();

        Fluttertoast.showToast(msg: "Unable to upload meme. Try again later");
      }catch (e){
        Navigator.of(navigatorKey.currentContext!).pop();

        Fluttertoast.showToast(msg: "We are unable to serve your request at the moment!");
      }



    }else{
      Fluttertoast.showToast(msg: "Login to upload meme");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Meme',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white, // Use buttonColor from constants.dart
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Card(
            elevation: 8.0, // Add elevation for shadow effect
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0), // Rounded corners
            ),
            color: Colors.white, // Use background color from constants.dart
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.5,
              child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center, // Center content vertically
                crossAxisAlignment: CrossAxisAlignment.center, // Center content horizontally
                children: [
                  const Text(
                    'Write your thoughts here:',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  TextField(
                    controller: _controller,
                    maxLines: 5, // Set the number of lines for the text field
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: const BorderSide(
                          color: borderColor, // Use borderColor from constants.dart
                          width: 2.0,
                        ),
                      ),
                      hintText: 'Type your meme text here...',
                      filled: true,
                      fillColor: Colors.white, // Background of the text field
                      errorText: errorMessage.isEmpty ? null : errorMessage,
                    ),
                    style: const TextStyle(color: Colors.black), // Text color inside the field
                    onChanged: (text) {
                      setState(() {
                        int count = wordCount(text);
                        bool longWordExists = hasLongWord(text);

                        // Check if the word count exceeds 70 or if any word is longer than 28 characters
                        if (count > 25) {
                          errorMessage = 'You can only type up to 25 words.';
                          isSubmitEnabled = false;
                        } else if (longWordExists) {
                          errorMessage = 'No word should exceed 28 characters.';
                          isSubmitEnabled = false;
                        } else {
                          errorMessage = ''; // Clear error message
                          isSubmitEnabled = true; // Enable the submit button
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 20.0),
                  ElevatedButton(
                    onPressed: isSubmitEnabled
                        ? () {
                      String text = _controller.text;
                      if (wordCount(text) <= 25 && !hasLongWord(text)) {
                        print("User's text: $text");
                        //Navigator.pushNamed(context, '/meme_page', arguments: text);
                        _submitMemeText(text);
                      }
                    }
                        : null, // Disable the button if the validation fails
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: isSubmitEnabled ? buttonColor : Colors.grey,
                    ),
                    child: const Text('Post Meme',
                      style: TextStyle(fontWeight: FontWeight.bold),

                    ),
                  ),
                ],
              ),
            ),),

          ),
        ),
      ),
    );
  }
}
