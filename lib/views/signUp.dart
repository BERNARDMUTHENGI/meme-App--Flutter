import 'package:flutter/material.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/login.dart';
import 'package:memes_app/views/meme_page.dart';
import 'package:memes_app/views/progress.dart';
import 'package:memes_app/views/verify_email.dart';
import '../constants.dart';
import 'package:memes_app/views/userModel.dart';
import 'package:memes_app/views/alertDialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:email_validator/email_validator.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  SignUpPageState createState() => SignUpPageState();
}

class SignUpPageState extends State<SignUpPage> {
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  _validateData(String username, String email, String password, String repeatPassword) {
    if (username.isNotEmpty && username.length >= 3) {
      if (email.isNotEmpty) {
        if (isValidEmail(email)) {
          if (password.isNotEmpty && repeatPassword.isNotEmpty) {
            if (password == repeatPassword) {
              UserModel userModel = UserModel(username, email, "", "", "");
              _registerAccount(userModel, password);
            } else {
              ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
                const SnackBar(
                  content: Text('Passwords not matching'),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          } else {
            ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
              const SnackBar(
                content: Text('Enter password'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
            const SnackBar(
              content: Text('Invalid email format!'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          const SnackBar(
            content: Text('Enter email'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        const SnackBar(
          content: Text('Username too short'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool isValidEmail(String email) => EmailValidator.validate(email);

  Future<void> _registerAccount(UserModel userModel, String password) async {
    try {
      Progress().showLoadingDialog("Please wait");
      final credentials = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: userModel.email, password: password);
      User? user = credentials.user;
      if (user != null) {
        String uid = user.uid;
        userModel.uid = uid;
        await user.updateDisplayName(userModel.username);
        DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");

        await userRef.child(user.uid).set(userModel.toMap());
        await user.sendEmailVerification();
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          const SnackBar(
            content: Text('Verification link sent, check email.'),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(navigatorKey.currentContext!).pop();
        Navigator.push(
          navigatorKey.currentContext!,
          MaterialPageRoute(
            builder: (context) =>
            user.emailVerified ? const MemePage() : VerifyAccount(user: user),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      Navigator.of(navigatorKey.currentContext!).pop();
      if (e.code == 'weak-password') {
        Alert().showErrorDialog("The password provided is too weak.");
      } else if (e.code == 'email-already-in-use') {
        Alert().showErrorDialog("The account already exists for that email.");
      }
    } catch (e) {
      Navigator.of(navigatorKey.currentContext!).pop();
      Alert().showErrorDialog("An error occurred");
    }
  }

  // Placeholder methods (to be implemented by you later)
  void _signUpWithGoogle() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google Sign-Up clicked')),
    );
  }

  void _signUpWithPhone() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Phone Sign-Up clicked')),
    );
  }

  // void _signUpAnonymously() {
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     const SnackBar(content: Text('Anonymous Sign-Up clicked')),
  //   );
  // }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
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
      padding: const EdgeInsets.symmetric(vertical: 2),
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
          border: InputBorder.none, // container's border is used
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainButtonStyle = ElevatedButton.styleFrom(
      backgroundColor: buttonColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 12),
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold, // All button text bold
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            children: [
              // "Sign Up" text at center, bold, black
              const SizedBox(height: 10),
              const Text(
                "Sign Up",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // Username
              _buildOvalTextField(
                controller: usernameController,
                labelText: "Username",
                iconData: Icons.person,
              ),
              // Email
              _buildOvalTextField(
                controller: emailController,
                labelText: "Email",
                iconData: Icons.email,
              ),
              // Password
              _buildOvalTextField(
                controller: passwordController,
                labelText: "Password",
                iconData: Icons.lock,
                obscureText: !_isPasswordVisible,
                toggleVisibility: () {
                  setState(() => _isPasswordVisible = !_isPasswordVisible);
                },
              ),
              // Confirm Password
              _buildOvalTextField(
                controller: confirmPasswordController,
                labelText: "Confirm Password",
                iconData: Icons.lock,
                obscureText: !_isConfirmPasswordVisible,
                toggleVisibility: () {
                  setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible);
                },
              ),
              const SizedBox(height: 16),

              // Sign Up Button
              ElevatedButton(
                onPressed: () {
                  _validateData(
                    usernameController.text,
                    emailController.text,
                    passwordController.text,
                    confirmPasswordController.text,
                  );
                },
                style: mainButtonStyle,
                child: const Text(
                  "Sign Up",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),

              // OR Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey[400], thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text("OR", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  ),
                  Expanded(child: Divider(color: Colors.grey[400], thickness: 1)),
                ],
              ),
              const SizedBox(height: 16),

              // Sign Up with Google
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _signUpWithGoogle,
                  icon: const Icon(Icons.login, color: Colors.white, size: 16),
                  label: const Text(
                    "Sign Up with Google",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Sign Up with Phone
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _signUpWithPhone,
                  icon: const Icon(Icons.phone, color: Colors.white, size: 16),
                  label: const Text(
                    "Sign Up with Phone",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Sign Up Anonymously
              // SizedBox(
              //   width: double.infinity,
              //   child: ElevatedButton.icon(
              //     onPressed: _signUpAnonymously,
              //     icon: const Icon(Icons.person_outline, color: Colors.white, size: 16),
              //     label: const Text(
              //       "Sign Up Anonymously",
              //       style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
              //     ),
              //     style: ElevatedButton.styleFrom(
              //       backgroundColor: Colors.grey[800],
              //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              //       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              //       textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              //     ),
              //   ),
              // ),
              const SizedBox(height: 16),

              // Already have an account
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Already have an account? ",
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginPage()),
                      );
                    },
                    child: const Text(
                      "Login",
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
