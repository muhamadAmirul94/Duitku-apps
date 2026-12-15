import 'package:material_ui/material_ui.dart';

extension ScaffoldMessengerFeedback on ScaffoldMessengerState {
  /// Shows [message], replacing any snackbar already on screen so messages
  /// never queue up behind stale ones.
  void showMessage(String message) {
    this
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
