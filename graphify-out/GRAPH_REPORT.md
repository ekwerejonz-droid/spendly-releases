# Graph Report - expense_tracker  (2026-09-13)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 1988 nodes · 3039 edges · 100 communities (87 shown, 9 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 23,325 input · 7,214 output

## Community Hubs (Navigation)
- Animation System
- Expense Prediction
- Animation Controller
- Authentication System
- Empty State UI
- Support Contact
- Currency Converter
- Investment Calculator
- Income Screen
- Budget Breakdown
- Spending Personality
- App Configuration
- View Models
- Formatting Utilities
- Export Feature
- Reminder Model
- Expense View Model
- App Colors
- Reminders Screen
- Onboarding Animation
- Monthly Budget
- Autopilot Card
- Core Infrastructure
- Monthly Budget View Model
- Export Service
- Profile & Settings
- Notification View Model
- Expense History
- Screen Navigation
- Dashboard Screen
- Onboarding Components
- Recurring Expenses
- AI Analysis
- Reminder View Model
- Daily Reminder Banner
- iOS App Delegate
- App User Model
- Dashboard Summary
- Sign In Screen
- Budget View Model
- Dashboard View Model
- Recurring Expense Model
- Notification Bell
- Insights Screen
- Animated App Bar
- Categories & Moods
- Notification Panel
- Income View Model
- Connectivity Service
- Announcement Model
- Expense Repository
- User Repository
- Onboarding Slides
- Hive Adapters
- Feedback Screen
- Mood Insights
- Expense Model
- Monthly Budget Repository
- Sign Up Screen
- Add Edit Expense
- Personality Card
- Auth View Model
- Budget Model
- Budget Repository
- Budget Suggestion
- Notification Repository
- App Theme
- Password Reset
- Income Expense Chart
- App Root
- Email Verification
- Legal Documents
- Onboarding Heroes
- Web Export
- Income Repository
- Input Validation
- Expense Repository Interface
- Budget Repository Interface
- Legal Screens
- Notification Repository Interface
- Budget Progress
- Currency Picker
- Currency Helpers
- App Logger
- Category Presentation
- Income Repository Interface
- Custom Painters
- Plugin Registration
- Android Main Activity
- Testing Utilities
- App Updater Stub
- Export Download
- App Updater Stub Web
- Onboarding Screen
- Onboarding Brand Hero
- Example Annotation

## God Nodes (most connected - your core abstractions)
1. `_` - 141 edges
2. `_` - 110 edges
3. `CurrencyViewModel` - 59 edges
4. `AuthViewModel` - 57 edges
5. `_` - 52 edges
6. `ExpenseViewModel` - 31 edges
7. `_` - 30 edges
8. `MonthlyBudgetViewModel` - 22 edges
9. `IncomeViewModel` - 21 edges
10. `_` - 19 edges

## Surprising Connections (you probably didn't know these)
- `_` --references--> `CurrencyInfo`  [EXTRACTED]
  lib/features/auth/views/onboarding_screen.dart → lib/core/constants/currencies.dart
- `_calculateConversion` --references--> `CurrencyViewModel`  [EXTRACTED]
  lib/features/currency/widgets/fx_converter_sheet.dart → lib/core/viewmodels/currency_viewmodel.dart
- `initState` --references--> `CurrencyViewModel`  [EXTRACTED]
  lib/features/currency/widgets/fx_converter_sheet.dart → lib/core/viewmodels/currency_viewmodel.dart
- `build` --references--> `CurrencyViewModel`  [EXTRACTED]
  lib/features/expenses/widgets/expense_item.dart → lib/core/viewmodels/currency_viewmodel.dart
- `build` --references--> `CurrencyViewModel`  [EXTRACTED]
  lib/features/insights/widgets/mood_insights_card.dart → lib/core/viewmodels/currency_viewmodel.dart

## Import Cycles
- None detected.

## Communities (100 total, 9 thin omitted)

### Community 0 - "Animation System"
Cohesion: 0.02
Nodes (85): Alignment, _, amber, animation, _barHeights, begin, bgBottom, bgTop (+77 more)

### Community 1 - "Expense Prediction"
Cohesion: 0.03
Nodes (70): amount, analyzePastPatterns, _applySanityChecks, averageSpend, averageTransactionCount, _buildPattern, calculatePredictabilityScore, _categoryName (+62 more)

### Community 2 - "Animation Controller"
Cohesion: 0.03
Nodes (62): Duration, _, _advanceIfIdle, animation, autoAdvance, _autoAdvanceTimer, bgBottom, bgTop (+54 more)

### Community 3 - "Authentication System"
Cohesion: 0.04
Nodes (47): AppUser? get, AuthStatus get, data/local/hive_adapters.dart, FirebaseAuth, AccountDeletionFailure, AccountDeletionRequiresReauth, AccountDeletionResult, AccountDeletionSuccess (+39 more)

### Community 4 - "Empty State UI"
Cohesion: 0.04
Nodes (44): double?, IconData, action, build, EmptyState, icon, message, title (+36 more)

### Community 5 - "Support Contact"
Cohesion: 0.04
Nodes (43): bool get, body, _encodeMailtoQuery, launchSupportEmail, _showErrorSnackBar, subject, to, uri (+35 more)

### Community 6 - "Currency Converter"
Cohesion: 0.05
Nodes (42): app_logger.dart, ../config/app_config.dart, dart:convert, dart:io, ImagePicker, clearRates, convert, _exchangeRates (+34 more)

### Community 7 - "Investment Calculator"
Cohesion: 0.05
Nodes (44): ../../../core/utils/time_machine_calculator.dart, dart:math, double get, _, annualReturnRate, calculateFutureValue, calculatePortfolioValue, description (+36 more)

### Community 8 - "Income Screen"
Cohesion: 0.05
Nodes (43): _AnimatedAddIncomeButton, __AnimatedAddIncomeButtonState, _controller, createState, displayCurrency, dispose, entry, _glowOpacity (+35 more)

### Community 9 - "Budget Breakdown"
Cohesion: 0.05
Nodes (41): amount, BudgetBreakdownScreen, _BudgetBreakdownScreenState, _CategoryBar, categoryLabel, _CategoryPie, color, createState (+33 more)

### Community 10 - "Spending Personality"
Cohesion: 0.05
Nodes (41): date_helpers.dart, _, all, analyze, archetype, billManager, budgetGuardian, byId (+33 more)

### Community 11 - "App Configuration"
Cohesion: 0.05
Nodes (38): AppConfig, defaultCurrency, exchangeRateApiBaseUrl, useFirebase, aed, aud, brl, cad (+30 more)

### Community 12 - "View Models"
Cohesion: 0.11
Nodes (36): ChangeNotifier, CurrencyViewModel, build, _skipToSignIn, build, ForecastScreen, AutopilotCard, build (+28 more)

### Community 13 - "Formatting Utilities"
Cohesion: 0.06
Nodes (33): BuildContext, DailyPrediction, _amountFormatter, AppFormatters, _dateFormatter, _dateTimeFormatter, formatCurrency, formatDate (+25 more)

### Community 14 - "Export Feature"
Cohesion: 0.06
Nodes (34): features/budget/viewmodels/monthly_budget_viewmodel.dart, features/income/viewmodels/income_viewmodel.dart, authViewModel, _budgetForSelectedMonth, build, _buildExportButton, _buildFormatCard, _buildMonthSelector (+26 more)

### Community 15 - "Reminder Model"
Cohesion: 0.06
Nodes (33): int get, amount, copyWith, createdAt, currency, dueDate, fromFirestore, fromMap (+25 more)

### Community 16 - "Expense View Model"
Cohesion: 0.06
Nodes (33): ExpenseCategoryId get, _amount, _category, clearError, clearForm, _currencyCode, _date, delete (+25 more)

### Community 17 - "App Colors"
Cohesion: 0.06
Nodes (31): AppColors, background, categoryBills, categoryDebt, categoryEducation, categoryEntertainment, categoryFood, categoryGiving (+23 more)

### Community 18 - "Reminders Screen"
Cohesion: 0.06
Nodes (31): brandColor, _buildEmptyState, _buildServiceIcon, _controller, createState, dispose, _editingReminder, emoji (+23 more)

### Community 19 - "Onboarding Animation"
Cohesion: 0.09
Nodes (31): AnimatedSignOutButton, _AnimatedSignOutButtonState, _StepWrapper, _StepWrapperState, _NebulaBlobState, _SecurityHero, _SecurityHeroState, _Slide2Purpose (+23 more)

### Community 20 - "Monthly Budget"
Cohesion: 0.08
Nodes (29): ../../../core/constants/currency_helpers.dart, ../../../core/utils/budget_suggester.dart, ../../income/viewmodels/income_viewmodel.dart, int?, MonthlyBudgetViewModel, _loadBudget, _acceptedSuggestion, build (+21 more)

### Community 21 - "Autopilot Card"
Cohesion: 0.08
Nodes (27): ../../auth/viewmodels/auth_viewmodel.dart, ../../../core/constants/categories.dart, ../../../core/utils/expense_predictor.dart, ../../../core/utils/formatters.dart, core/viewmodels/currency_viewmodel.dart, features/expenses/viewmodels/expense_viewmodel.dart, _AIBadge, _autopilotBgEnd (+19 more)

### Community 22 - "Core Infrastructure"
Cohesion: 0.07
Nodes (29): core/theme/app_theme.dart, core/utils/currency_converter.dart, core/widgets/main_navigation_wrapper.dart, data/local/hive_encryption.dart, data/repositories/budget_repository_impl.dart, data/repositories/expense_repository_impl.dart, data/repositories/income_repository_impl.dart, data/repositories/monthly_budget_repository_impl.dart (+21 more)

### Community 23 - "Monthly Budget View Model"
Cohesion: 0.07
Nodes (27): _baseCurrency, _budget, budgetFor, _budgetSub, clearError, _convert, _currentMonth, _currentYear (+19 more)

### Community 24 - "Export Service"
Cohesion: 0.07
Nodes (26): export_download.dart, _amber, _blue, ExportService, exportToCSV, exportToPDF, _fileSlug, _getPdfSafeSymbol (+18 more)

### Community 25 - "Profile & Settings"
Cohesion: 0.08
Nodes (25): ../../../core/utils/app_updater.dart, core/viewmodels/theme_viewmodel.dart, ../../../core/widgets/currency_picker.dart, features/budgets/viewmodels/budget_viewmodel.dart, ../../feedback/views/feedback_screen.dart, ../../insights/views/insights_screen.dart, _canDelete, _canSubmit (+17 more)

### Community 26 - "Notification View Model"
Cohesion: 0.08
Nodes (24): _announcements, _announcementsSubscription, dispose, _error, _firestore, _isLoading, isRead, markAllAsRead (+16 more)

### Community 27 - "Expense History"
Cohesion: 0.09
Nodes (23): ../../export/widgets/export_sheet.dart, build, _controller, createState, dispose, expense, ExpenseHistoryScreen, _ExpenseHistoryScreenState (+15 more)

### Community 28 - "Screen Navigation"
Cohesion: 0.09
Nodes (22): animated_app_bar_icons.dart, features/auth/viewmodels/auth_viewmodel.dart, ../../features/currency/widgets/fx_converter_sheet.dart, ../../features/dashboard/views/dashboard_screen.dart, ../../features/expenses/views/add_edit_expense_screen.dart, ../../features/expenses/views/expense_history_screen.dart, ../../features/income/views/income_screen.dart, ../../features/insights/views/insights_screen.dart (+14 more)

### Community 29 - "Dashboard Screen"
Cohesion: 0.09
Nodes (22): ../../autopilot/widgets/autopilot_card.dart, ../../budget/viewmodels/monthly_budget_viewmodel.dart, ../../budget/widgets/budget_progress_card.dart, ../../expenses/widgets/expense_item.dart, _buildSectionHeader, createState, _DashboardSkeleton, dispose (+14 more)

### Community 30 - "Onboarding Components"
Cohesion: 0.09
Nodes (23): _ActionArea, _Coin, _CurrencyTile, _FeatureRow, _GradientButton, _HeroGlow, _NebulaBlob, _OrbitGlyph (+15 more)

### Community 31 - "Recurring Expenses"
Cohesion: 0.10
Nodes (20): Box, ../../domain/repositories/i_recurring_expense_repository.dart, addRecurringExpense, deleteRecurringExpense, _firestore, _getLocalRecurringExpenses, getRecurringExpenses, _hiveBox (+12 more)

### Community 32 - "AI Analysis"
Cohesion: 0.10
Nodes (22): ../../../core/utils/date_helpers.dart, _, _addBiggestExpense, _addBudgetStatus, _addBusiestDay, _addMonthOverMonth, _addSpendingVelocity, _addTopCategories (+14 more)

### Community 33 - "Reminder View Model"
Cohesion: 0.10
Nodes (20): dart:collection, activeReminders, addReminder, _buildTitle, checkAndCreateReminderNotifications, _collection, deleteReminder, dispose (+12 more)

### Community 34 - "Daily Reminder Banner"
Cohesion: 0.10
Nodes (20): _appearDelay, _appearTimer, build, _buildBanner, _controller, createState, _curve, didUpdateWidget (+12 more)

### Community 35 - "iOS App Delegate"
Cohesion: 0.12
Nodes (14): Any, Bool, Flutter, FlutterAppDelegate, FlutterImplicitEngineBridge, FlutterImplicitEngineDelegate, FlutterSceneDelegate, AppDelegate (+6 more)

### Community 36 - "App User Model"
Cohesion: 0.10
Nodes (19): accountDisabled, AppUser, baseCurrencyCode, copyWith, createdAt, dataRetentionDeadline, disabledAt, email (+11 more)

### Community 37 - "Dashboard Summary"
Cohesion: 0.11
Nodes (18): AnimationController, ../../../core/widgets/summary_card.dart, build, _controller, createState, currencySymbol, DashboardSummary, dispose (+10 more)

### Community 38 - "Sign In Screen"
Cohesion: 0.11
Nodes (18): createState, dispose, _drawArrowHead, _drawCoins, _drawShield, _emailController, _formKey, _obscurePassword (+10 more)

### Community 39 - "Budget View Model"
Cohesion: 0.11
Nodes (18): BudgetAmountConverter, _budgetRepository, _budgets, clearError, _error, _expenseRepository, _expenses, getBudgetProgress (+10 more)

### Community 40 - "Dashboard View Model"
Cohesion: 0.11
Nodes (18): AmountConverter, _budgetRepository, _budgets, _budgetSubscription, _convert, dispose, ensureDataLoaded, _error (+10 more)

### Community 41 - "Recurring Expense Model"
Cohesion: 0.11
Nodes (18): amount, categoryId, computeNextDueDate, copyWith, currencyCode, description, fromKey, fromKeyOrDefault (+10 more)

### Community 42 - "Notification Bell"
Cohesion: 0.11
Nodes (17): Animation, build, createState, didUpdateWidget, dispose, glow, _hasUnread, initState (+9 more)

### Community 43 - "Insights Screen"
Cohesion: 0.12
Nodes (17): ../../budgets/viewmodels/budget_viewmodel.dart, createState, _dismissedAlerts, _EmptyInsights, insight, _InsightCard, InsightsScreen, _InsightsScreenState (+9 more)

### Community 44 - "Animated App Bar"
Cohesion: 0.12
Nodes (17): class, AnimatedCalculatorButton, _AnimatedCalculatorButtonState, AnimatedNotificationButton, _AnimatedNotificationButtonState, build, _controller, createState (+9 more)

### Community 45 - "Categories & Moods"
Cohesion: 0.12
Nodes (16): Color get, IconData get, allCategories, color, icon, label, allMoods, emoji (+8 more)

### Community 46 - "Notification Panel"
Cohesion: 0.11
Nodes (16): ../../../core/theme/app_colors.dart, ../../../core/utils/announcement_icons.dart, ../../../core/widgets/empty_state.dart, build, SpendingChart, announcement, _AnnouncementCard, build (+8 more)

### Community 47 - "Income View Model"
Cohesion: 0.11
Nodes (17): addIncome, deleteIncome, dispose, ensureListening, _entries, _error, _isLoading, _listen (+9 more)

### Community 48 - "Connectivity Service"
Cohesion: 0.12
Nodes (16): Connectivity, dart:async, _checkConnectivity, _connectivity, ConnectivityService, _controller, dispose, _init (+8 more)

### Community 49 - "Announcement Model"
Cohesion: 0.12
Nodes (16): DateTime get, Announcement, body, createdAt, date, fromFirestore, fromMap, hashCode (+8 more)

### Community 50 - "Expense Repository"
Cohesion: 0.12
Nodes (16): domain/repositories/i_expense_repository.dart, addExpense, deleteExpense, ExpenseRepositoryImpl, _firestore, getExpenses, getExpensesByCategory, getExpensesByMonth (+8 more)

### Community 51 - "User Repository"
Cohesion: 0.12
Nodes (15): domain/repositories/i_user_repository.dart, _deleteSubcollection, deleteUserData, _firestore, getUser, saveUser, updateUser, UserRepositoryImpl (+7 more)

### Community 52 - "Onboarding Slides"
Cohesion: 0.12
Nodes (17): AnimatedSignOutButton, _AnimatedBackground, _ChartHero, _ChartHeroState, _FeatureGrid, _FeatureGridState, _NebulaBlob, _ParticleField (+9 more)

### Community 53 - "Hive Adapters"
Cohesion: 0.14
Nodes (17): _, BudgetAdapter, budgets, ExpenseAdapter, expenses, HiveBoxes, read, RecurringExpenseAdapter (+9 more)

### Community 54 - "Feedback Screen"
Cohesion: 0.12
Nodes (16): build, _buildChip, createState, dispose, _emailController, FeedbackScreen, _FeedbackScreenState, _formspreeMessageMaxLength (+8 more)

### Community 55 - "Mood Insights"
Cohesion: 0.12
Nodes (16): avgAmount, build, currencyViewModel, expenseCount, expenses, _ExtraInsight, _generateInsights, _hasEnoughData (+8 more)

### Community 56 - "Expense Model"
Cohesion: 0.12
Nodes (16): amount, categoryId, copyWith, currencyCode, date, description, fromMap, id (+8 more)

### Community 57 - "Monthly Budget Repository"
Cohesion: 0.12
Nodes (14): ../../core/utils/app_logger.dart, domain/repositories/i_monthly_budget_repository.dart, _collection, deleteMonthBudget, _firestore, getMonthBudget, MonthlyBudgetRepositoryImpl, setMonthBudget (+6 more)

### Community 58 - "Sign Up Screen"
Cohesion: 0.14
Nodes (14): build, _confirmPasswordController, createState, dispose, _emailController, _firstNameController, _formKey, _lastNameController (+6 more)

### Community 59 - "Add Edit Expense"
Cohesion: 0.14
Nodes (14): AddEditExpenseScreen, _AddEditExpenseScreenState, _amountController, build, createState, _descriptionController, dispose, _formKey (+6 more)

### Community 60 - "Personality Card"
Cohesion: 0.14
Nodes (13): ../../../core/utils/personality_analyzer.dart, SpendingPersonalityArchetype, archetype, build, _BulletPoint, color, expenses, monthlyBudget (+5 more)

### Community 61 - "Auth View Model"
Cohesion: 0.18
Nodes (13): ../../../core/utils/support_contact.dart, _confirmSignOut, AuthViewModel, AccountDisabledScreen, build, _reactivate, build, _signInWithGoogle (+5 more)

### Community 62 - "Budget Model"
Cohesion: 0.14
Nodes (12): DateTime, expense_category.dart, DateTimeHelpers, nextMonth, previousMonth, categoryId, copyWith, fromMap (+4 more)

### Community 63 - "Budget Repository"
Cohesion: 0.14
Nodes (13): domain/repositories/i_budget_repository.dart, BudgetRepositoryImpl, deleteBudget, _firestore, getBudget, getBudgets, _getLocalBudgets, _hiveBox (+5 more)

### Community 64 - "Budget Suggestion"
Cohesion: 0.14
Nodes (13): analyzePastSpending, averageMonthlySpend, basedOnMonths, BudgetSuggester, BudgetSuggestion, _convert, _monthOffset, _monthTotal (+5 more)

### Community 65 - "Notification Repository"
Cohesion: 0.15
Nodes (12): CollectionReference, domain/repositories/i_notification_repository.dart, _announcements, _firestore, markAllAsRead, markAsRead, NotificationRepositoryImpl, _readAnnouncements (+4 more)

### Community 66 - "App Theme"
Cohesion: 0.17
Nodes (10): app_colors.dart, AppTheme, darkTheme, lightTheme, announcementIcon, announcementIconColor, announcementIconData, package:flutter/material.dart (+2 more)

### Community 67 - "Password Reset"
Cohesion: 0.18
Nodes (11): ../../../core/utils/validators.dart, FormState, build, createState, dispose, _emailController, _formKey, _hasSentReset (+3 more)

### Community 68 - "Income Expense Chart"
Cohesion: 0.18
Nodes (10): ../../expenses/viewmodels/expense_viewmodel.dart, amount, _Bar, build, color, displayCurrency, label, maxAmount (+2 more)

### Community 69 - "App Root"
Cohesion: 0.33
Nodes (11): FirebaseFirestore, CurrencyConverter, ThemeViewModel, IBudgetRepository, IExpenseRepository, IIncomeRepository, IMonthlyBudgetRepository, INotificationRepository (+3 more)

### Community 70 - "Email Verification"
Cohesion: 0.22
Nodes (9): build, _cooldownSeconds, createState, _decrementCooldown, EmailVerificationScreen, _EmailVerificationScreenState, _isResendCooldown, _startCooldown (+1 more)

### Community 71 - "Legal Documents"
Cohesion: 0.20
Nodes (9): body, build, heading, intro, lastUpdated, LegalDocumentScreen, LegalSection, sections (+1 more)

### Community 72 - "Onboarding Heroes"
Cohesion: 0.22
Nodes (9): _AnimatedBackground, _AnimatedBackgroundState, _BudgetHero, _BudgetHeroState, _CurrencyHero, _CurrencyHeroState, _WelcomeHero, _WelcomeHeroState (+1 more)

### Community 73 - "Web Export"
Cohesion: 0.22
Nodes (7): dart:html, dart:typed_data, reloadForUpdate, anchor, blob, deliverFile, url

### Community 74 - "Income Repository"
Cohesion: 0.22
Nodes (8): domain/repositories/i_income_repository.dart, addIncome, deleteIncome, _firestore, IncomeRepositoryImpl, updateIncome, watchIncome, package:cloud_firestore/cloud_firestore.dart

### Community 75 - "Input Validation"
Cohesion: 0.22
Nodes (8): validateAmount, validateBudget, validateConfirmPassword, validateDescription, validateEmail, validateName, validatePassword, Validators

### Community 76 - "Expense Repository Interface"
Cohesion: 0.22
Nodes (8): addExpense, deleteExpense, getExpenses, getExpensesByCategory, getExpensesByMonth, updateExpense, watchExpenses, models/expense.dart

### Community 77 - "Budget Repository Interface"
Cohesion: 0.25
Nodes (7): deleteBudget, getBudget, getBudgets, setBudget, watchBudgets, models/budget.dart, ../../models/expense_category.dart

### Community 78 - "Legal Screens"
Cohesion: 0.29
Nodes (5): legal_document_screen.dart, build, PrivacyPolicyScreen, build, TermsOfServiceScreen

### Community 79 - "Notification Repository Interface"
Cohesion: 0.29
Nodes (6): markAllAsRead, markAsRead, seedAnnouncements, watchAnnouncements, watchReadIds, ../../models/announcement.dart

### Community 80 - "Budget Progress"
Cohesion: 0.33
Nodes (5): Color, budget, BudgetProgress, build, spent

### Community 81 - "Currency Picker"
Cohesion: 0.33
Nodes (5): ../../core/constants/currencies.dart, build, _CurrencyPickerSheet, currentCurrency, showCurrencyPicker

### Community 82 - "Currency Helpers"
Cohesion: 0.40
Nodes (6): currencies.dart, _, CurrencyHelpers, infoFor, isSupported, symbolFor

### Community 83 - "App Logger"
Cohesion: 0.40
Nodes (6): dart:developer, _, AppLogger, debug, error, package:flutter/foundation.dart

### Community 84 - "Category Presentation"
Cohesion: 0.40
Nodes (5): ExpenseCategoryPresentation, ExpenseCategoryId, ExpenseCategoryIdX, fromKey, key

### Community 85 - "Income Repository Interface"
Cohesion: 0.33
Nodes (5): addIncome, deleteIncome, updateIncome, watchIncome, ../../models/income_entry.dart

### Community 86 - "Custom Painters"
Cohesion: 0.40
Nodes (5): CustomPainter, _ArcPainter, _ParticlePainter, _SpendlyEmblemPainter, _ParticlePainter

## Knowledge Gaps
- **1317 isolated node(s):** `amber`, `animation`, `_barHeights`, `begin`, `bgBottom` (+1312 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1454 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **9 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `_` connect `Animation System` to `Expense Prediction`, `Animation Controller`, `Empty State UI`, `Currency Converter`, `Investment Calculator`, `App Configuration`, `View Models`, `App Colors`, `Onboarding Animation`, `Monthly Budget`, `Autopilot Card`, `Core Infrastructure`, `Dashboard Screen`, `Onboarding Components`, `App User Model`, `Dashboard Summary`, `Notification Bell`, `Animated App Bar`, `Onboarding Slides`, `Feedback Screen`, `Add Edit Expense`, `Auth View Model`, `App Theme`, `Email Verification`, `Onboarding Heroes`, `Budget Progress`, `Currency Picker`, `Custom Painters`, `Onboarding Screen`?**
  _High betweenness centrality (0.144) - this node is a cross-community bridge._
- **Why does `_` connect `Animation Controller` to `Expense Prediction`, `Investment Calculator`, `View Models`, `App Colors`, `Onboarding Animation`, `Onboarding Components`, `Daily Reminder Banner`, `App User Model`, `Dashboard Summary`, `Sign In Screen`, `Notification Bell`, `Categories & Moods`, `Notification Panel`, `Connectivity Service`, `Onboarding Slides`, `Feedback Screen`, `App Theme`, `Budget Progress`, `Custom Painters`, `Onboarding Brand Hero`?**
  _High betweenness centrality (0.099) - this node is a cross-community bridge._
- **Why does `_` connect `Spending Personality` to `App Theme`, `Currency Converter`, `Investment Calculator`, `Expense Repository Interface`, `Budget Repository Interface`, `Categories & Moods`, `Screen Navigation`, `Budget Progress`, `Autopilot Card`, `Personality Card`?**
  _High betweenness centrality (0.063) - this node is a cross-community bridge._
- **What connects `amber`, `animation`, `_barHeights` to the rest of the system?**
  _1317 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Animation System` be split into smaller, more focused modules?**
  _Cohesion score 0.023809523809523808 - nodes in this community are weakly interconnected._
- **Should `Expense Prediction` be split into smaller, more focused modules?**
  _Cohesion score 0.028169014084507043 - nodes in this community are weakly interconnected._
- **Should `Animation Controller` be split into smaller, more focused modules?**
  _Cohesion score 0.03278688524590164 - nodes in this community are weakly interconnected._