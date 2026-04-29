import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:memes_app/views/login.dart';

import '../global.dart';

class VerifyAccount extends StatefulWidget{
  final User user;
  const VerifyAccount({super.key, required this.user});
  @override
  VerifyAccountState createState()=> VerifyAccountState();
}
class VerifyAccountState extends State<VerifyAccount>{
  late User user;
  bool sendingLink = false;
  String error = "";
  @override
  void initState() {
    super.initState();
    user = widget.user;
  }

  Future<void> _sendLink() async{
    try{
      setState(() {
        sendingLink = true;
      });
      await user.sendEmailVerification();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification link send, check email.'),
          duration: Duration(seconds: 2),
        ),
      );
      setState(() {
        sendingLink = false;
      });
    }catch (e){
      setState(() {
        sendingLink = false;

      });
    }

  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Verify Your Account"),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.mail_outline,
                size: 100,
                color: Colors.blue,
              ),
              const SizedBox(height: 16),
              const Text(
                "Account Verification",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Your account '${user.email}' has not been verified. Check your email for the verification link. "
                    "If you didn't receive one, click the button below to resend the link. "
                    "If you've already verified your account, try logging in again.",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _sendLink,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: sendingLink
                    ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Sending..."),
                    SizedBox(width: 10),
                    CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ],
                )
                    : const Text(
                  "Send Verification Link",
                  style: TextStyle(color: Colors.black),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(navigatorKey.currentContext!).pop();
                  Navigator.push(
                    navigatorKey.currentContext!,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.blue,
                ),
                child: const Text(
                  "Back To Login",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


}

