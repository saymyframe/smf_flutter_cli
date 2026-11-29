import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/router/navigation.dart';

/// Shows the sign-in from the screen that creates an account or from the
/// one that resets a password, whose page is that of [context]: the action
/// of each that leads to the sign-in calls it.
///
/// When the page right below is the sign-in, as when the sign-in opened the
/// screen, or `go()` showed the screen with the chain of its routes, it
/// closes the page, and the user is back on that sign-in as they left it.
/// Otherwise the screen shows over another page, as when code of the app
/// pushed its route there, or a link showed it over the screen that the app
/// starts on in an app that everyone may use: the sign-in then takes the
/// place of the page, so back from it leads to the page below. The router
/// names each page after its route, which is how it knows the sign-in.
void showSignIn(BuildContext context) {
  final navigator = Navigator.of(context);
  final page = ModalRoute.of(context)?.settings;
  final pages = navigator.widget.pages;
  final index = pages.indexWhere((shown) => identical(shown, page));
  final signIn = context.nav.signIn.signIn();
  if (index > 0 && pages[index - 1].name == signIn.location.routeName) {
    unawaited(navigator.maybePop());
  } else {
    signIn.replace();
  }
}
