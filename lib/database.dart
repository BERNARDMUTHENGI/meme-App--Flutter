import 'package:firebase_database/firebase_database.dart';
import 'package:memes_app/global.dart';
import 'package:memes_app/views/userModel.dart';
class Database{
  Future<void> uploadUserData(UserModel userModel, CallBackAction callback) async{
    try{
      DatabaseReference userRef = FirebaseDatabase.instance.ref("Users");
      await userRef.child(userModel.uid).set(userModel.toMap());
      callback(true, "Success!");
    }catch(e){
      callback(false,"Error ${e.toString()}");
    }
  }
}