import 'core/widgets/dalil_tour.dart';
import 'core/widgets/theme_reveal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/constants/app_routes.dart';
import 'services/notification_service.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'providers/theme_provider.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/onboarding_screen.dart';
import 'features/auth/screens/signup_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/chat/screens/chat_room_screen.dart';
import 'features/chat/screens/chats_screen.dart';
import 'features/home/screens/categories_screen.dart';
import 'features/home/screens/category_listings_screen.dart';
import 'features/home/screens/search_screen.dart';
import 'features/home/screens/shell_screen.dart';
import 'features/listings/screens/add_listing_screen.dart';
import 'features/listings/screens/listing_details_screen.dart';
import 'features/listings/screens/my_listings_screen.dart';
import 'features/profile/screens/edit_profile_screen.dart';
import 'features/profile/screens/notifications_screen.dart';
import 'features/profile/screens/rate_user_screen.dart';
import 'features/profile/screens/user_profile_screen.dart';
import 'features/requests/screens/request_details_screen.dart';
import 'features/requests/screens/send_swap_request_screen.dart';
import 'features/requests/screens/swap_request_sent_screen.dart';

class DalilApp extends StatelessWidget {
  const DalilApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    return ThemeReveal(
      child: MaterialApp(
        title: AppStrings.appName,
        navigatorKey: dalilNavigatorKey,
        navigatorObservers: [dalilTourObserver],
        debugShowCheckedModeBanner: false,
        themeAnimationDuration: Duration.zero,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,

        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        initialRoute: AppRoutes.splash,
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case AppRoutes.splash:
              return _page(const SplashScreen(), settings);
            case AppRoutes.onboarding:
              return _page(const OnboardingScreen(), settings);
            case AppRoutes.login:
              return _page(const LoginScreen(), settings);
            case AppRoutes.signUp:
              return _page(const SignUpScreen(), settings);
            case AppRoutes.forgotPassword:
              return _page(const ForgotPasswordScreen(), settings);
            case AppRoutes.resetEmailSent:
              return _page(const ResetEmailSentScreen(), settings);
            case AppRoutes.home:
              return _page(const ShellScreen(), settings);
            case AppRoutes.categories:
              return _page(const CategoriesScreen(), settings);
            case AppRoutes.categoryListings:
              return _page(const CategoryListingsScreen(), settings);
            case AppRoutes.search:
              return _page(const SearchScreen(), settings);
            case AppRoutes.listingDetails:
              return _page(const ListingDetailsScreen(), settings);
            case AppRoutes.addListing:
              return _page(const AddListingScreen(), settings);
            case AppRoutes.myListings:
              return _page(const MyListingsScreen(), settings);
            case AppRoutes.sendSwapRequest:
              return _page(const SendSwapRequestScreen(), settings);
            case AppRoutes.requestDetails:
              return _page(const RequestDetailsScreen(), settings);
            case AppRoutes.swapRequestSent:
              return _page(const SwapRequestSentScreen(), settings);
            case AppRoutes.chats:
              return _page(const ChatsScreen(), settings);
            case AppRoutes.chatRoom:
              return _page(const ChatRoomScreen(), settings);
            case AppRoutes.editProfile:
              return _page(const EditProfileScreen(), settings);
            case AppRoutes.userProfile:
              return _page(const UserProfileScreen(), settings);
            case AppRoutes.rateUser:
              return _page(const RateUserScreen(), settings);
            case AppRoutes.notifications:
              return _page(const NotificationsScreen(), settings);
            case AppRoutes.notFound:
              return _page(const NotFoundScreen(), settings);
            default:
              return _page(const NotFoundScreen(), settings);
          }
        },
      ),
    );
  }

  static MaterialPageRoute _page(Widget screen, RouteSettings settings) {
    return MaterialPageRoute(builder: (_) => screen, settings: settings);
  }
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 72, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(AppStrings.noResultsTitle, style: text.titleMedium),
              const SizedBox(height: 8),
              Text(
                AppStrings.noResultsBody,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.home,
                  (_) => false,
                ),
                child: const Text(AppStrings.browseCategories),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
