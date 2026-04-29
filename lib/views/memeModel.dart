class MemeModel{
  final String _userID;
  final String _memeUri;
  final String _date;
  String _memeID;
  final String _caption;
  final int _totalShare;
  final String _type;

  MemeModel(this._userID, this._memeUri, this._date, this._memeID, this._caption,
      this._totalShare, this._type);

  Map<String, dynamic> toMap(){
    return{
      "userID": _userID,
      "memeUri": _memeUri,
      "date": _date,
      "memeID": _memeID,
      "caption": _caption,
      "totalShare": _totalShare,
      "type": _type
    };
  }

  String get date => _date;

  set memeID(String value) {
    _memeID = value;
  }
}

class Comments{
  final String _id;
  final String _uid;
  final String _date;
  final String _text;

  Comments(this._id, this._uid, this._date, this._text);
  Map<String, dynamic> toMap(){
    return {
      "ID": _id,
      "uid": _uid,
      "date": _date,
      "text": _text
    };
  }
}
class Likes{
  final String _uid;
  final String _date;

  Likes(this._uid, this._date);
  Map<String, dynamic> toMap(){
    return {
      "uid": _uid,
      "_date": _date
    };
  }
}