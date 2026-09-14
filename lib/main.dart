import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'core/viewmodels/theme_viewmodel.dart';
import 'core/viewmodels/currency_viewmodel.dart';
import 'core/utils/currency_converter.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/main_navigation_wrapper.dart';
import 'data/local/hive_adapters.dart';
import 'data/local/hive_encryption.dart';
import 'models/expense.dart';
import 'models/budget.dart';
import 'domain/repositories/i_user_repository.dart';
import 'domain/repositories/i_expense_repository.dart';
import 'domain/repositories/i_budget_repository.dart';
import 'domain/repositories/i_monthly_budget_repository.dart';
import 'domain/repositories/i_notification_repository.dart';
import 'domain/repositories/i_income_repository.dart';
import 'data/repositories/user_repository_impl.dart';
import 'data/repositories/expense_repository_impl.dart';
import 'data/repositories/budget_repository_impl.dart';
import 'data/repositories/monthly_budget_repository_impl.dart';
import 'data/repositories/notification_repository_impl.dart';
import 'data/repositories/income_repository_impl.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';
import 'features/auth/views/onboarding_screen.dart';
import 'features/auth/views/welcome_screen.dart';
import 'features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'features/expenses/viewmodels/expense_viewmodel.dart';
import 'features/budgets/viewmodels/budget_viewmodel.dart';
import 'features/budget/viewmodels/monthly_budget_viewmodel.dart';
import 'features/notifications/viewmodels/notification_viewmodel.dart';
import 'features/income/viewmodels/income_viewmodel.dart';
import 'features/reminders/viewmodels/reminder_viewmodel.dart';
import 'features/auth/views/email_verification_screen.dart';
import 'features/auth/views/account_disabled_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Hive for offline storage
  await Hive.initFlutter();
  registerHiveAdapters();

  // Financial data at rest is encrypted with a key held in the platform
  // keystore (see HiveEncryption). If the keystore is unavailable the boxes
  // still open unencrypted rather than blocking app start.
  final cipher = await HiveEncryption.cipher();

  // Open each box on its own so the static element type is preserved.
  // Using Future.wait over a heterogeneous list would collapse the results
  // to Box<dynamic>, which is what previously prevented the typed
  // Box<Expense> / Box<Budget> providers from being found downstream.
  final expensesBox = await Hive.openBox<Expense>(
    HiveBoxes.expenses,
    encryptionCipher: cipher,
  );
  final budgetsBox = await Hive.openBox<Budget>(
    HiveBoxes.budgets,
    encryptionCipher: cipher,
  );
  final recurringExpensesBox = await Hive.openBox(
    HiveBoxes.recurringExpenses,
    encryptionCipher: cipher,
  );
  final syncQueueBox = await Hive.openBox(
    HiveBoxes.syncQueue,
    encryptionCipher: cipher,
  );

  runApp(
    SpendlyApp(
      expensesBox: expensesBox,
      budgetsBox: budgetsBox,
      recurringExpensesBox: recurringExpensesBox,
      syncQueueBox: syncQueueBox,
    ),
  );
}

class SpendlyApp extends StatelessWidget {
  const SpendlyApp({
    super.key,
    required this.expensesBox,
    required this.budgetsBox,
    required this.recurringExpensesBox,
    required this.syncQueueBox,
  });

  // Strongly typed so the providers below register the concrete
  // Box<Expense> / Box<Budget> types that the repositories depend on.
  final Box<Expense> expensesBox;
  final Box<Budget> budgetsBox;
  final Box<dynamic> recurringExpensesBox;
  final Box<dynamic> syncQueueBox;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Core services
        ChangeNotifierProvider<ThemeViewModel>(
          create: (_) => ThemeViewModel()..loadTheme(),
        ),
        Provider<CurrencyConverter>(create: (_) => CurrencyConverter()),
        // Currency. A single long-lived instance: `update` syncs the signed-in
        // user's saved currency onto the EXISTING view model rather than
        // building a new one, so the selection and any loaded exchange rates
        // survive auth notifications.
        ChangeNotifierProxyProvider<AuthViewModel, CurrencyViewModel>(
          create: (context) =>
              CurrencyViewModel(converter: context.read<CurrencyConverter>()),
          update: (_, auth, currency) {
            return (currency ?? CurrencyViewModel())..syncWithUser(
              savedCurrency: auth.currentUser?.baseCurrencyCode,
              persist: auth.currentUser == null
                  ? null
                  : auth.updateBaseCurrency,
            );
          },
        ),

        // Firebase instances
        Provider<FirebaseAuth>(create: (_) => FirebaseAuth.instance),
        Provider<FirebaseFirestore>(create: (_) => FirebaseFirestore.instance),

        // Hive boxes — registered under their concrete types so the
        // repository ProxyProviders below can resolve them by type.
        Provider<Box<Expense>>.value(value: expensesBox),
        Provider<Box<Budget>>.value(value: budgetsBox),
        Provider<Box<dynamic>>.value(value: recurringExpensesBox),
        Provider<Box<dynamic>>.value(value: syncQueueBox),

        // Repositories
        ProxyProvider<FirebaseFirestore, IUserRepository>(
          update: (_, firestore, __) => UserRepositoryImpl(
            firestore: firestore,
          ),
        ),
        ProxyProvider2<FirebaseFirestore, Box<Expense>, IExpenseRepository>(
          update: (_, firestore, expensesHiveBox, __) => ExpenseRepositoryImpl(
            firestore: firestore,
            hiveBox: expensesHiveBox,
            userId: FirebaseAuth.instance.currentUser?.uid ?? '',
          ),
        ),
        ProxyProvider2<FirebaseFirestore, Box<Budget>, IBudgetRepository>(
          update: (_, firestore, budgetsHiveBox, __) => BudgetRepositoryImpl(
            firestore: firestore,
            hiveBox: budgetsHiveBox,
            userId: FirebaseAuth.instance.currentUser?.uid ?? '',
          ),
        ),
        ProxyProvider<FirebaseFirestore, IIncomeRepository>(
          update: (_, firestore, __) => IncomeRepositoryImpl(
            firestore: firestore,
          ),
        ),

        // Auth ViewModel — the single source of truth for the active uid.
        ChangeNotifierProvider<AuthViewModel>(
          create: (context) => AuthViewModel(
            auth: FirebaseAuth.instance,
            userRepository: context.read<IUserRepository>(),
          ),
        ),

        // Dashboard ViewModel. Updates whenever auth or the selected currency
        // changes. CurrencyViewModel is passed in so amounts in the display
        // currency are recalculated live as the user switches currencies.
        ChangeNotifierProxyProvider2<
          AuthViewModel,
          CurrencyViewModel,
          DashboardViewModel
        >(
          create: (ctx) => DashboardViewModel(
            expenseRepository: ctx.read<IExpenseRepository>(),
            budgetRepository: ctx.read<IBudgetRepository>(),
            userId: '',
            convert: (amount, _) => amount, // identity — no auth yet
          ),
          update: (ctx, auth, currency, __) => DashboardViewModel(
            expenseRepository: ctx.read<IExpenseRepository>(),
            budgetRepository: ctx.read<IBudgetRepository>(),
            userId: auth.currentUser?.uid ?? '',
            // CurrencyViewModel.convert() already falls back to the raw
            // amount when rates have not loaded yet, rather than null/0.
            convert: (amount, fromCurrency) =>
                currency.convert(amount, from: fromCurrency),
          ),
        ),

        // Expense ViewModel
        ChangeNotifierProxyProvider<AuthViewModel, ExpenseViewModel>(
          create: (ctx) => ExpenseViewModel(
            expenseRepository: ctx.read<IExpenseRepository>(),
            userId: '',
          ),
          update: (ctx, auth, __) => ExpenseViewModel(
            expenseRepository: ctx.read<IExpenseRepository>(),
            userId: auth.currentUser?.uid ?? '',
          ),
        ),

        // Budget ViewModel
        ChangeNotifierProxyProvider3<
          AuthViewModel,
          IBudgetRepository,
          IExpenseRepository,
          BudgetViewModel
        >(
          create: (ctx) => BudgetViewModel(
            budgetRepository: ctx.read<IBudgetRepository>(),
            expenseRepository: ctx.read<IExpenseRepository>(),
            userId: '',
          ),
          update: (ctx, auth, budgetRepo, expenseRepo, __) => BudgetViewModel(
            budgetRepository: budgetRepo,
            expenseRepository: expenseRepo,
            userId: auth.currentUser?.uid ?? '',
          ),
        ),

        // Monthly Budget Repository
        ProxyProvider<FirebaseFirestore, IMonthlyBudgetRepository>(
          update: (_, firestore, __) =>
              MonthlyBudgetRepositoryImpl(firestore: firestore),
        ),

        // Monthly Budget ViewModel. A single long-lived instance: `update`
        // pushes the latest uid, currency and expenses onto the EXISTING view
        // model rather than rebuilding it, so its Firestore subscription (and
        // any in-flight save) survives auth/currency/expense notifications.
        ChangeNotifierProxyProvider3<
          AuthViewModel,
          CurrencyViewModel,
          ExpenseViewModel,
          MonthlyBudgetViewModel
        >(
          create: (ctx) => MonthlyBudgetViewModel(
            repository: ctx.read<IMonthlyBudgetRepository>(),
          ),
          update: (ctx, auth, currency, expenseVm, previous) {
            final vm =
                previous ??
                MonthlyBudgetViewModel(
                  repository: ctx.read<IMonthlyBudgetRepository>(),
                );
            vm.sync(
              userId: auth.currentUser?.uid ?? '',
              baseCurrency: auth.currentUser?.baseCurrencyCode ?? 'USD',
              // CurrencyViewModel.convert() falls back to the raw amount when
              // rates have not loaded yet, rather than null/0.
              convert: (amount, from) => currency.convert(amount, from: from),
              expenses: expenseVm.expenses,
            );
            return vm;
          },
        ),

        // Notification Repository
        ProxyProvider<FirebaseFirestore, INotificationRepository>(
          update: (_, firestore, __) =>
              NotificationRepositoryImpl(firestore: firestore),
        ),

        // Notification ViewModel
        ChangeNotifierProxyProvider<AuthViewModel, NotificationViewModel>(
          create: (ctx) => NotificationViewModel(
            repository: ctx.read<INotificationRepository>(),
            firestore: ctx.read<FirebaseFirestore>(),
            userId: '',
          ),
          update: (ctx, auth, previous) {
            final vm =
                previous ??
                NotificationViewModel(
                  repository: ctx.read<INotificationRepository>(),
                  firestore: ctx.read<FirebaseFirestore>(),
                  userId: auth.currentUser?.uid ?? '',
                );
            vm.updateUserId(auth.currentUser?.uid ?? '');
            return vm;
          },
        ),

        // Income ViewModel
        ChangeNotifierProxyProvider<AuthViewModel, IncomeViewModel>(
          create: (ctx) => IncomeViewModel(
            repository: ctx.read<IIncomeRepository>(),
          )..sync(userId: ''),
          update: (ctx, auth, previous) {
            final vm =
                previous ??
                IncomeViewModel(
                  repository: ctx.read<IIncomeRepository>(),
                );
            vm.sync(userId: auth.currentUser?.uid ?? '');
            return vm;
          },
        ),

        // Reminder ViewModel
        ChangeNotifierProxyProvider<AuthViewModel, ReminderViewModel>(
          create: (ctx) => ReminderViewModel(
            firestore: ctx.read<FirebaseFirestore>(),
            userId: '',
          ),
          update: (ctx, auth, previous) {
            final vm =
                previous ??
                ReminderViewModel(
                  firestore: ctx.read<FirebaseFirestore>(),
                  userId: auth.currentUser?.uid ?? '',
                );
            vm.sync(userId: auth.currentUser?.uid ?? '');
            return vm;
          },
        ),
      ],
      child: Builder(
        builder: (context) {
          final themeViewModel = context.watch<ThemeViewModel>();

          return MaterialApp(
            title: 'Spendly',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeViewModel.isDarkMode
                ? ThemeMode.dark
                : ThemeMode.light,
            home: const AuthGuard(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}

/// Route guard that shows sign-in, onboarding, or main app based on auth state.
class AuthGuard extends StatefulWidget {
  const AuthGuard({super.key});

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  bool _dataInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Trigger data loading once when auth state becomes authenticated.
    // This ensures viewmodels load data on web reload where auth is restored
    // before the widget tree fully builds.
    final authViewModel = context.watch<AuthViewModel>();
    if (authViewModel.status == AuthStatus.authenticated && !_dataInitialized) {
      _dataInitialized = true;
      // Use addPostFrameCallback to ensure providers are fully initialized
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initializeViewData();
      });
    } else if (authViewModel.status != AuthStatus.authenticated) {
      _dataInitialized = false;
    }
  }

  void _initializeViewData() {
    if (!mounted) return;
    final authViewModel = context.read<AuthViewModel>();
    if (authViewModel.status != AuthStatus.authenticated) return;

    // Ensure viewmodels start listening to their data streams.
    // On web reload, these ViewModels are created with a valid userId from the
    // restored Firebase session, but may not have started streaming yet.
    try {
      context.read<DashboardViewModel>().ensureDataLoaded();
      context.read<ExpenseViewModel>().ensureListening();
      context.read<IncomeViewModel>().ensureListening();

      // Trigger reminder notification check after auth is confirmed.
      // Fire-and-forget: the bell updates via its stream once notifications
      // are written.
      unawaited(
        context
            .read<ReminderViewModel>()
            .checkAndCreateReminderNotifications(),
      );
    } catch (e) {
      // ViewModels may not be available during initial build; they'll
      // initialize on their own when their ProxyProvider update fires.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, _) {
        switch (authViewModel.status) {
          case AuthStatus.authenticated:
            // Check if the user has disabled their account. Disabled accounts
            // block access until explicitly reactivated.
            if (authViewModel.isAccountDisabled) {
              return const AccountDisabledScreen();
            }

            // Check if onboarding is complete
            if (authViewModel.currentUser?.onboardingCompleted == false) {
              return const OnboardingScreen();
            }
            // Check email verification for new accounts (created after 2026-09-03)
            final createdAt = authViewModel.currentUser?.createdAt;
            final cutoff = DateTime(2026, 9, 3); // Today's date
            final isNewAccount = createdAt != null && createdAt.isAfter(cutoff);

            if (isNewAccount && !authViewModel.isEmailVerified) {
              return const EmailVerificationScreen();
            }
            return const MainNavigationWrapper();

          case AuthStatus.unauthenticated:
            return const WelcomeScreen();

          case AuthStatus.uninitialized:
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: Theme.of(context).primaryColor,
                ),
              ),
            );
        }
      },
    );
  }
}
