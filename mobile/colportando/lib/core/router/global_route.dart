import 'package:colportando/core/router/imports.dart';
import 'package:colportando/core/router/main_navigation_screen.dart';
import 'package:colportando/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:colportando/features/auth/presentation/screens/inspect_invitation_screen.dart';
import 'package:colportando/features/auth/presentation/screens/profile_screen.dart';
import 'package:colportando/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:colportando/features/auth/presentation/screens/signin_screen.dart';
import 'package:colportando/features/auth/presentation/screens/signup_screen.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_gate.dart';
import 'package:colportando/features/campaigns/presentation/screens/add_campaign_screen.dart';
import 'package:colportando/features/campaigns/presentation/screens/campaigns_screen.dart';
import 'package:colportando/features/campaigns/presentation/screens/edit_campign_screen.dart';
import 'package:colportando/features/groups/presentation/screens/detail_groups_screen.dart';
import 'package:colportando/features/groups/presentation/screens/groups_screens2.dart';
import 'package:colportando/features/notifications/presentation/screens/notification_screen.dart';
import 'package:colportando/features/participants/presentation/screens/add_participants_screen.dart';
import 'package:colportando/features/participants/presentation/screens/participants_screen.dart';
import 'package:flutter/material.dart';

class GlobalRoute {
  static const String initial = '/';

  // Auth
  static const String signup = "/signup";
  static const String signin = "/signin";
  static const String resetPassword = "/reset_password";
  static const String forgotPassword = "/forgot_password";
  static const String confirmation = "/confirmation";
  static const String inspectInvitation = "/inspect_invitation";

  static const String notifications = "/notifications";

  // Campañas
  static const String campaign = "/campaign";
  static const String detailCampign = "/detail_campign";
  static const String addCampign = "/add_campign";
  static const String editCampign = "/edit_campign";

  // Participaciones
  static const String participants = "/participants";
  static const String addParticipants = "/add_participants";

  // Grupos
  static const String groups = "/groups";
  static const String detailGroup = "/detail_group";

  // Navegación principal
  static const String mainNavigation = "/main_navigation";

  // Perfil y roles
  static const String profile = "/profile";

  static Map<String, WidgetBuilder> routes = {
    initial: (context) => const AuthGate(),
    signin: (context) => const SigninScreen(),
    forgotPassword: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final fromProfile = args is Map && args['fromProfile'] == true;
      final email = args is Map ? args['email']?.toString() : null;
      return ForgotPasswordScreen(
        fromProfile: fromProfile,
        initialEmail: fromProfile ? email : null,
      );
    },
    resetPassword: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final fromProfile = args is Map && args['fromProfile'] == true;
      final email = args is Map ? args['email']?.toString() : args?.toString();
      return ResetPasswordScreen(email: email, fromProfile: fromProfile);
    },
    inspectInvitation: (context) => const InspectInvitationScreen(),
    signup: (context) => const SignupScreen(),
    mainNavigation: (context) => const MainNavigationScreen(),
    profile: (context) => const ProfileScreen(),
    notifications: (context) => const NotificationScreen(),
    campaign: (context) => const CampaignsScreen(),
    addCampign: (context) => const AddCampaignScreen(),
    editCampign: (context) => const EditCampignScreen(),
    participants: (context) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
      return ParticipantsScreen(campaignId: args?['campaignId']);
    },
    addParticipants: (context) => const AddParticipantsScreen(),
    groups: (context) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
      return GroupsScreens(campaignId: args?['campaignId'] ?? '');
    },
    detailGroup: (context) {
      final args =
          ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
      return DetailGroupsScreen(groupId: args?['groupId'] ?? '');
    },
  };
}
