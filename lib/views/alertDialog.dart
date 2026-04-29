import 'package:flutter/material.dart';
import 'package:memes_app/global.dart';

class Alert{
  showErrorDialog(String message){
    showDialog(context: navigatorKey.currentContext!,
        builder: (BuildContext context){
          return AlertDialog(
            title: const Text("Error"),
            content: Text(message),
            actions: [
              TextButton(onPressed: (){
                Navigator.of(context).pop();
              }, child: const Text("Ok"))
            ],
          );

        });
  }
}