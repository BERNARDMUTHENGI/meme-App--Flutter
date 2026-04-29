class UserModel{
  final String _username;
  final String _email;
  final String _imageUri;
  String _uid;
  final String _phone;

  UserModel(this._username, this._email, this._imageUri, this._phone, this._uid);
  Map<String, dynamic> toMap() {
    return {
      'username': _username,
      'email': _email,
      'imageUri': _imageUri,
      'phone': _phone,
      'uid': _uid,
    };
  }


  String get username => _username;

  String get email => _email;

  String get imageUri => _imageUri;

  String get uid => _uid;

  set uid(String value) {
    _uid = value;
  }
}