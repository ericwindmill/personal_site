import 'dart:convert';
import 'dart:math';

import 'package:universal_web/js_interop.dart';
import 'package:universal_web/web.dart' as web;

/// The longest roast that `firestore.rules` lets in.
const maxRoastLength = 2000;

const _documents = 'projects/ericwindmill-site/databases/(default)/documents';

/// Saves [text] where only Eric can read it. Returns whether that worked.
///
/// `firestore.rules` allows one roast for every ten seconds, so if somebody took this one it tries a few recent ones.
Future<bool> sendRoast(String text) async {
  final now = DateTime.now().millisecondsSinceEpoch ~/ 10000;
  final random = Random();
  for (final slot in [now, for (var i = 0; i < 3; i++) now - 1 - random.nextInt(20)]) {
    try {
      final response = await web.window
          .fetch(
            'https://firestore.googleapis.com/v1/$_documents:commit'.toJS,
            web.RequestInit(method: 'POST', body: jsonEncode(roastCommit(text, slot)).toJS),
          )
          .toDart;
      if (response.ok) return true;
      if (response.status != 403) return false;
    } catch (_) {
      return false;
    }
  }
  return false;
}

/// The request that adds a roast, stamped with the server's time.
Map<String, Object> roastCommit(String text, int slot) => {
  'writes': [
    {
      'update': {
        'name': '$_documents/roasts/$slot',
        'fields': {
          'text': {'stringValue': text},
        },
      },
      'updateTransforms': [
        {'fieldPath': 'at', 'setToServerValue': 'REQUEST_TIME'},
      ],
    },
  ],
};
