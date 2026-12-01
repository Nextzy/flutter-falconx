// Web implementation using the web package
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

String getUserAgent() => web.window.navigator.userAgent;

bool isBrave() => web.window.navigator.has('brave');
