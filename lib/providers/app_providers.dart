import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/listing_service.dart';
import '../services/notification_service.dart';
import '../services/request_service.dart';
import '../services/user_service.dart';
import 'auth_provider.dart';
import 'listings_provider.dart';
import 'misc_providers.dart';
import 'requests_provider.dart';
import 'theme_provider.dart';

class AppProviders extends StatelessWidget {
  const AppProviders({super.key});

  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        ChangeNotifierProvider(
          create: (_) => ListingsProvider(ListingService()),
        ),
        ChangeNotifierProvider(
          create: (_) => RequestsProvider(RequestService(), chatService),
        ),
        ChangeNotifierProvider(create: (_) => ChatProvider(chatService)),
        ChangeNotifierProvider(create: (_) => ProfileProvider(UserService())),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const NotificationHost(child: DalilApp()),
    );
  }
}
