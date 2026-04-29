import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:memes_app/auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/verify_email.dart';
import 'meme_page.dart';
import 'signUp.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:memes_app/views/progress.dart';
import 'package:memes_app/views/alertDialog.dart';
import 'package:fluttertoast/fluttertoast.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> {
  bool _isPasswordVisible = false;
  bool _calledBack = false;
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCredentials = prefs.getString('savedCredentials');
    if (savedCredentials != null) {
      final data = jsonDecode(savedCredentials);
      usernameController.text = data['email'];
      passwordController.text = data['password'];
    }
  }

  Future<void> _saveCredentials(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final credentials = jsonEncode({'email': email, 'password': password});
    await prefs.setString('savedCredentials', credentials);
  }

  Future<void> _clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('savedCredentials');
  }

  Future<void> _loginUser(String username, String password) async {
    if (username.isNotEmpty && password.isNotEmpty) {
      try {
        Progress().showLoadingDialog("Please wait");
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: username,
          password: password,
        );
        User user = credential.user!;
        Navigator.of(navigatorKey.currentContext!).pop();
        Navigator.push(
          navigatorKey.currentContext!,
          MaterialPageRoute(
            builder: (context) =>
            user.email != null ? user.emailVerified ? const MemePage() : VerifyAccount(user: user) : const MemePage(),
          ),
        );
      } on FirebaseAuthException catch (e) {
        Navigator.of(navigatorKey.currentContext!).pop();
        if (e.code == "user-not-found") {
          Alert().showErrorDialog("Account not found");
          Fluttertoast.showToast(
            msg: "Account not found.",
            toastLength: Toast.LENGTH_SHORT,
          );
        } else if (e.code == "wrong-password") {
          Fluttertoast.showToast(
            msg: "Wrong password.",
            toastLength: Toast.LENGTH_SHORT,
          );
          Alert().showErrorDialog("Wrong password");
        } else {
          Alert().showErrorDialog("Can't login now");
        }
      } catch (e) {
        Navigator.of(navigatorKey.currentContext!).pop();
        Fluttertoast.showToast(
          msg: "Unexpected error. $e",
          toastLength: Toast.LENGTH_SHORT,
        );
      }
    } else {
      Fluttertoast.showToast(
        msg: "Please fill in both fields.",
        toastLength: Toast.LENGTH_SHORT,
      );
    }
  }

  void _showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
          child: SingleChildScrollView(
            child: Container(
              width: 300,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Forgot Password",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailController,
                    decoration: InputDecoration(
                      hintText: "Please enter your email",
                      hintStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.grey, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Colors.blue, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                      fillColor: Colors.grey[200],
                      filled: true,
                    ),
                    style: const TextStyle(color: Colors.black),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          final email = emailController.text.trim();
                          if (email.isNotEmpty) {
                            try {
                              await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                              Fluttertoast.showToast(
                                msg: "Password reset instructions sent to $email.",
                                toastLength: Toast.LENGTH_SHORT,
                              );
                            } catch (e) {
                              Fluttertoast.showToast(
                                msg: "Error: Unable to send reset email.",
                                toastLength: Toast.LENGTH_SHORT,
                              );
                            }
                          }
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Send",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Placeholder methods for additional login options
  void _loginWithGoogle() {
    Progress().showLoadingDialog("Waiting for google...");
    auth.signInWithGoogle(_googleCallback);
  }

  void _googleCallback(bool isSuccess, String message){
    Navigator.of(navigatorKey.currentContext!).pop();
    if(isSuccess){
      User? user = FirebaseAuth.instance.currentUser;
      Navigator.push(
        navigatorKey.currentContext!,
        MaterialPageRoute(
          builder: (context) =>
          user!.emailVerified ? const MemePage() : VerifyAccount(user: user),
        ),
      );
    }else{
      Progress().showSnackBar(message);
    }
  }
  void _anonymousCallback(bool isSuccess, String message){
    Navigator.of(navigatorKey.currentContext!).pop();
    if(isSuccess){
      Navigator.push(
        navigatorKey.currentContext!,
        MaterialPageRoute(
          builder: (context) =>
          const MemePage(),
        ),
      );
    }else{
      Progress().showSnackBar(message);
    }
  }
  void _loginWithPhone() {
    Progress().showLoadingDialog("Please wait...");
    auth.signInWithPhone("+254796211581", _phoneCallback);
  }
  void _phoneCallback(bool isSuccess, String message){
    debugPrint("Phone: $message");
    Navigator.of(navigatorKey.currentContext!).pop();
    if(isSuccess){
      setState(() {
        _calledBack = true;
      });
      Navigator.push(
        navigatorKey.currentContext!,
        MaterialPageRoute(
          builder: (context) =>
          const MemePage(),
        ),
      );
    }else{
      if(!_calledBack){
        setState(() {
          _calledBack = true;
        });
        if(message == "auto-verification-failed"){
          Progress().showSnackBar("Manually enter OTP code!");
        }else if(message == "verify-otp"){
          Progress().showSnackBar("Enter OTP to verify");
        }else if(message == "phone-number-verification-failed"){
          Progress().showSnackBar("Phone number verification error!!! Try different number.");
        }else{
          Progress().showSnackBar(message);
        }
      }

    }
  }

  void _loginAnonymously() {
    Progress().showLoadingDialog("Please wait...");
    auth.signInAnonymously(_anonymousCallback);
  }

  /// Helper method to build an oval-shaped TextField with border + shadow
  Widget _buildOvalTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData iconData,
    bool obscureText = false,
    VoidCallback? toggleVisibility,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.grey.shade700, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.black, fontSize: 14),
        obscureText: obscureText,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          labelText: labelText,
          labelStyle: const TextStyle(color: Colors.black, fontSize: 14),
          prefixIcon: Icon(iconData, color: Colors.black87, size: 18),
          suffixIcon: toggleVisibility == null
              ? null
              : IconButton(
            icon: Icon(
              obscureText ? Icons.visibility : Icons.visibility_off,
              color: Colors.black54,
              size: 18,
            ),
            onPressed: toggleVisibility,
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Slightly bigger main action buttons
    final mainButtonStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.blue,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 80, vertical: 16),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );

    // Slightly bigger style for the alternate login buttons
    final altButtonStyle = ElevatedButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Minimal "Login" heading
                const Text(
                  "Login",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),

                // Email Field
                SizedBox(
                  width: 300, // Constrain width so fields are narrower
                  child: _buildOvalTextField(
                    controller: usernameController,
                    labelText: "Email",
                    iconData: Icons.email,
                  ),
                ),

                // Password Field
                SizedBox(
                  width: 300,
                  child: _buildOvalTextField(
                    controller: passwordController,
                    labelText: "Password",
                    iconData: Icons.lock,
                    obscureText: !_isPasswordVisible,
                    toggleVisibility: () {
                      setState(() => _isPasswordVisible = !_isPasswordVisible);
                    },
                  ),
                ),

                // Forgot Password Link (BOLD + CENTERED)
                const SizedBox(height: 4),
                Container(
                  width: 300,
                  alignment: Alignment.center,
                  child: TextButton(
                    onPressed: _showForgotPasswordDialog,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(40, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(
                        color: Colors.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold, // Bolded
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Main Login Button (slightly bigger)
                ElevatedButton(
                  onPressed: () =>
                      _loginUser(usernameController.text, passwordController.text),
                  style: mainButtonStyle,
                  child: const Text(
                    "Login",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),

                // Divider and "OR"
                SizedBox(
                  width: 300,
                  child: Row(
                    children: [
                      Expanded(
                          child: Divider(color: Colors.grey[400], thickness: 1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Text(
                          "OR",
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ),
                      Expanded(
                          child: Divider(color: Colors.grey[400], thickness: 1)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Login with Google (BOLD WHITE)
                SizedBox(
                  width: 300,
                  child: ElevatedButton.icon(
                    onPressed: _loginWithGoogle,
                    icon: const Icon(Icons.login, color: Colors.white, size: 18),
                    label: const Text(
                      "Login with Google",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: altButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Login with Phone (BOLD WHITE)
                SizedBox(
                  width: 300,
                  child: ElevatedButton.icon(
                    onPressed: _loginWithPhone,
                    icon: const Icon(Icons.phone, color: Colors.white, size: 18),
                    label: const Text(
                      "Login with Phone",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: altButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(Colors.black),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Anonymous Login (BOLD WHITE)
                // SizedBox(
                //   width: 300,
                //   child: ElevatedButton.icon(
                //     onPressed: _loginAnonymously,
                //     icon: const Icon(Icons.person_outline, color: Colors.white, size: 18),
                //     label: const Text(
                //       "Login Anonymously",
                //       style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                //     ),
                //     style: altButtonStyle.copyWith(
                //       backgroundColor: MaterialStateProperty.all(Colors.grey[800]),
                //     ),
                //   ),
                // ),
                const SizedBox(height: 12),

                // "Don't have an account?"
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account? ",
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SignUpPage()),
                        );
                      },
                      child: const Text(
                        "Sign Up",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Optional tagline
                const Text(
                  "Happiness is free... share the love with your loved ones\nthrough funny memes",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
