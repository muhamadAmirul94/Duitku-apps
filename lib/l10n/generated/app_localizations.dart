import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ms'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'DuitKu'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your money, beautifully organised'**
  String get tagline;

  /// No description provided for @byStudio.
  ///
  /// In en, this message translates to:
  /// **'by Owns Creative Studio'**
  String get byStudio;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onb1Title.
  ///
  /// In en, this message translates to:
  /// **'Track every ringgit'**
  String get onb1Title;

  /// No description provided for @onb1Body.
  ///
  /// In en, this message translates to:
  /// **'Record income and expenses in seconds and always know where your balance stands.'**
  String get onb1Body;

  /// No description provided for @onb2Title.
  ///
  /// In en, this message translates to:
  /// **'Private and offline'**
  String get onb2Title;

  /// No description provided for @onb2Body.
  ///
  /// In en, this message translates to:
  /// **'Your data stays on this phone. No sign-up, no account and no internet needed.'**
  String get onb2Body;

  /// No description provided for @onb3Title.
  ///
  /// In en, this message translates to:
  /// **'See where your money goes'**
  String get onb3Title;

  /// No description provided for @onb3Body.
  ///
  /// In en, this message translates to:
  /// **'Clear, interactive charts show your spending by day and by category.'**
  String get onb3Body;

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get to know you'**
  String get profileSetupTitle;

  /// No description provided for @profileSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your name is only used to greet you. It never leaves this device.'**
  String get profileSetupSubtitle;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get profileNameLabel;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Aisyah'**
  String get profileNameHint;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get profileNameRequired;

  /// No description provided for @profileAvatarColor.
  ///
  /// In en, this message translates to:
  /// **'Avatar colour'**
  String get profileAvatarColor;

  /// No description provided for @profileContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profileContinue;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTitle;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @greetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingNight;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get totalBalance;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get net;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @addIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get addIncome;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Spending, last 7 days'**
  String get last7Days;

  /// No description provided for @spendingByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get spendingByCategory;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @noTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactionsTitle;

  /// No description provided for @noTransactionsBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to record your first income or expense.'**
  String get noTransactionsBody;

  /// No description provided for @noSpendingThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No spending recorded this month.'**
  String get noSpendingThisMonth;

  /// No description provided for @noSpendingThisWeek.
  ///
  /// In en, this message translates to:
  /// **'No spending in the last 7 days.'**
  String get noSpendingThisWeek;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while loading your data.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @noTransactionsInMonth.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this month.'**
  String get noTransactionsInMonth;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @newTransaction.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get newTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount greater than RM 0.00'**
  String get amountInvalid;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @categoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get categoryRequired;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteLabel;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Lunch with colleagues'**
  String get noteHint;

  /// No description provided for @transactionSaved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get transactionSaved;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get transactionDeleted;

  /// No description provided for @deleteTransactionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get deleteTransactionTitle;

  /// No description provided for @deleteTransactionBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteTransactionBody;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again.'**
  String get saveFailed;

  /// No description provided for @catSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get catSalary;

  /// No description provided for @catBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get catBusiness;

  /// No description provided for @catInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get catInvestment;

  /// No description provided for @catGift.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get catGift;

  /// No description provided for @catOtherIncome.
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get catOtherIncome;

  /// No description provided for @catFood.
  ///
  /// In en, this message translates to:
  /// **'Food & drinks'**
  String get catFood;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catBills.
  ///
  /// In en, this message translates to:
  /// **'Bills & utilities'**
  String get catBills;

  /// No description provided for @catShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get catShopping;

  /// No description provided for @catGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get catGroceries;

  /// No description provided for @catHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get catHealth;

  /// No description provided for @catEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get catEntertainment;

  /// No description provided for @catEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get catEducation;

  /// No description provided for @catFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get catFamily;

  /// No description provided for @catOtherExpense.
  ///
  /// In en, this message translates to:
  /// **'Other expenses'**
  String get catOtherExpense;

  /// No description provided for @sectionProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get sectionProfile;

  /// No description provided for @sectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @sectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get sectionGeneral;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @currencyValue.
  ///
  /// In en, this message translates to:
  /// **'Malaysian Ringgit (RM)'**
  String get currencyValue;

  /// No description provided for @sectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get sectionPrivacy;

  /// No description provided for @privacyNote.
  ///
  /// In en, this message translates to:
  /// **'All your data is stored only on this device. DuitKu has no account and does not send your financial data anywhere.'**
  String get privacyNote;

  /// No description provided for @deleteAllData.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get deleteAllData;

  /// No description provided for @deleteAllDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove your profile, transactions and settings from this device'**
  String get deleteAllDataSubtitle;

  /// No description provided for @deleteAllDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all data?'**
  String get deleteAllDataTitle;

  /// No description provided for @deleteAllDataBody.
  ///
  /// In en, this message translates to:
  /// **'Your profile, every transaction and all settings will be permanently removed from this device. This cannot be undone.'**
  String get deleteAllDataBody;

  /// No description provided for @deleteAllDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteAllDataConfirm;

  /// No description provided for @sectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get sectionAbout;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @developer.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get developer;

  /// No description provided for @navBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get navBudget;

  /// No description provided for @budgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgetsTitle;

  /// No description provided for @overallBudget.
  ///
  /// In en, this message translates to:
  /// **'Monthly budget'**
  String get overallBudget;

  /// No description provided for @overallBudgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All expenses'**
  String get overallBudgetSubtitle;

  /// No description provided for @categoryBudgets.
  ///
  /// In en, this message translates to:
  /// **'Category budgets'**
  String get categoryBudgets;

  /// No description provided for @addBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get addBudget;

  /// No description provided for @newBudget.
  ///
  /// In en, this message translates to:
  /// **'New budget'**
  String get newBudget;

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get editBudget;

  /// No description provided for @budgetFor.
  ///
  /// In en, this message translates to:
  /// **'Budget for'**
  String get budgetFor;

  /// No description provided for @budgetAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get budgetAmountLabel;

  /// No description provided for @rolloverTitle.
  ///
  /// In en, this message translates to:
  /// **'Carry over to next month'**
  String get rolloverTitle;

  /// No description provided for @rolloverBody.
  ///
  /// In en, this message translates to:
  /// **'Money you don\'t spend is added to next month\'s limit. Overspending is taken from it.'**
  String get rolloverBody;

  /// No description provided for @budgetsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet'**
  String get budgetsEmptyTitle;

  /// No description provided for @budgetsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly limit for all spending or for a category, and DuitKu will track it for you.'**
  String get budgetsEmptyBody;

  /// No description provided for @budgetsNoneThisMonth.
  ///
  /// In en, this message translates to:
  /// **'No budgets applied in this month.'**
  String get budgetsNoneThisMonth;

  /// No description provided for @budgetSaved.
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get budgetSaved;

  /// No description provided for @budgetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Budget deleted'**
  String get budgetDeleted;

  /// No description provided for @deleteBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this budget?'**
  String get deleteBudgetTitle;

  /// No description provided for @deleteBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Your transactions are not affected.'**
  String get deleteBudgetBody;

  /// No description provided for @budgetExists.
  ///
  /// In en, this message translates to:
  /// **'A budget for this already exists.'**
  String get budgetExists;

  /// No description provided for @allCategoriesBudgeted.
  ///
  /// In en, this message translates to:
  /// **'Every expense category already has a budget.'**
  String get allCategoriesBudgeted;

  /// No description provided for @statusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get statusOnTrack;

  /// No description provided for @statusWarning.
  ///
  /// In en, this message translates to:
  /// **'Almost at limit'**
  String get statusWarning;

  /// No description provided for @statusOver.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get statusOver;

  /// No description provided for @budgetThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Budget this month'**
  String get budgetThisMonth;

  /// No description provided for @dashboardBudgetCta.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly budget'**
  String get dashboardBudgetCta;

  /// No description provided for @dashboardBudgetCtaBody.
  ///
  /// In en, this message translates to:
  /// **'Stay in control of your spending every month.'**
  String get dashboardBudgetCtaBody;

  /// No description provided for @archivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedLabel;

  /// No description provided for @manageCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get manageCategories;

  /// No description provided for @manageCategoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add, edit, reorder and archive'**
  String get manageCategoriesSubtitle;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @categoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryNameLabel;

  /// No description provided for @categoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get categoryNameRequired;

  /// No description provided for @categoryIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoryIconLabel;

  /// No description provided for @categoryColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get categoryColorLabel;

  /// No description provided for @resetName.
  ///
  /// In en, this message translates to:
  /// **'Use default name'**
  String get resetName;

  /// No description provided for @archiveCategory.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveCategory;

  /// No description provided for @restoreCategory.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreCategory;

  /// No description provided for @categoryArchived.
  ///
  /// In en, this message translates to:
  /// **'Category archived'**
  String get categoryArchived;

  /// No description provided for @categoryRestored.
  ///
  /// In en, this message translates to:
  /// **'Category restored'**
  String get categoryRestored;

  /// No description provided for @categorySaved.
  ///
  /// In en, this message translates to:
  /// **'Category saved'**
  String get categorySaved;

  /// No description provided for @categoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category deleted'**
  String get categoryDeleted;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this category?'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Its budget, if any, will also be deleted. This cannot be undone.'**
  String get deleteCategoryBody;

  /// No description provided for @reorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the handle to reorder.'**
  String get reorderHint;

  /// No description provided for @archivedCategoriesHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden when adding transactions. Existing transactions keep them.'**
  String get archivedCategoriesHint;

  /// No description provided for @reorderHandle.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorderHandle;

  /// No description provided for @budgetSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String budgetSpentOf(String spent, String limit);

  /// No description provided for @budgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetLeft(String amount);

  /// No description provided for @budgetOverBy.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String budgetOverBy(String amount);

  /// No description provided for @budgetPerDay.
  ///
  /// In en, this message translates to:
  /// **'About {amount} a day for {days, plural, =1{1 more day} other{{days} more days}}'**
  String budgetPerDay(String amount, int days);

  /// No description provided for @budgetCarry.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} carried over'**
  String budgetCarry(String amount);

  /// No description provided for @budgetCarryNegative.
  ///
  /// In en, this message translates to:
  /// **'Reduced by {amount} overspent last month'**
  String budgetCarryNegative(String amount);

  /// No description provided for @budgetWarningAlert.
  ///
  /// In en, this message translates to:
  /// **'{name}: {percent}% of budget used'**
  String budgetWarningAlert(String name, int percent);

  /// No description provided for @budgetOverAlert.
  ///
  /// In en, this message translates to:
  /// **'{name}: over budget by {amount}'**
  String budgetOverAlert(String name, String amount);

  /// No description provided for @categoryInUse.
  ///
  /// In en, this message translates to:
  /// **'Used by {count, plural, =1{1 transaction or bill} other{{count} transactions or bills}}. Archive it instead.'**
  String categoryInUse(int count);

  /// No description provided for @percentUsed.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String percentUsed(int percent);

  /// No description provided for @walletsTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get walletsTitle;

  /// No description provided for @walletsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cash, bank accounts, e-wallets and cards'**
  String get walletsSubtitle;

  /// No description provided for @walletCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get walletCash;

  /// No description provided for @walletKindCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get walletKindCash;

  /// No description provided for @walletKindBank.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get walletKindBank;

  /// No description provided for @walletKindEwallet.
  ///
  /// In en, this message translates to:
  /// **'E-wallet'**
  String get walletKindEwallet;

  /// No description provided for @walletKindCreditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get walletKindCreditCard;

  /// No description provided for @walletKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get walletKindOther;

  /// No description provided for @newWallet.
  ///
  /// In en, this message translates to:
  /// **'New wallet'**
  String get newWallet;

  /// No description provided for @editWallet.
  ///
  /// In en, this message translates to:
  /// **'Edit wallet'**
  String get editWallet;

  /// No description provided for @addWallet.
  ///
  /// In en, this message translates to:
  /// **'Add wallet'**
  String get addWallet;

  /// No description provided for @walletLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletLabel;

  /// No description provided for @walletNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Wallet name'**
  String get walletNameLabel;

  /// No description provided for @walletNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Maybank, Touch \'n Go eWallet'**
  String get walletNameHint;

  /// No description provided for @walletNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get walletNameRequired;

  /// No description provided for @walletTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get walletTypeLabel;

  /// No description provided for @openingBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Starting balance'**
  String get openingBalanceLabel;

  /// No description provided for @openingBalanceHelp.
  ///
  /// In en, this message translates to:
  /// **'The balance before the first transaction you record in DuitKu.'**
  String get openingBalanceHelp;

  /// No description provided for @openingOwedLabel.
  ///
  /// In en, this message translates to:
  /// **'This is money owed'**
  String get openingOwedLabel;

  /// No description provided for @openingOwedHelp.
  ///
  /// In en, this message translates to:
  /// **'For credit cards and overdrafts. Stored as a negative balance.'**
  String get openingOwedHelp;

  /// No description provided for @walletSaved.
  ///
  /// In en, this message translates to:
  /// **'Wallet saved'**
  String get walletSaved;

  /// No description provided for @walletArchived.
  ///
  /// In en, this message translates to:
  /// **'Wallet archived'**
  String get walletArchived;

  /// No description provided for @walletRestored.
  ///
  /// In en, this message translates to:
  /// **'Wallet restored'**
  String get walletRestored;

  /// No description provided for @walletDeleted.
  ///
  /// In en, this message translates to:
  /// **'Wallet deleted'**
  String get walletDeleted;

  /// No description provided for @deleteWalletTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this wallet?'**
  String get deleteWalletTitle;

  /// No description provided for @deleteWalletBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteWalletBody;

  /// No description provided for @lastWalletError.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one active wallet.'**
  String get lastWalletError;

  /// No description provided for @archivedWalletsHint.
  ///
  /// In en, this message translates to:
  /// **'Hidden when recording. They keep their history and still count in your total balance.'**
  String get archivedWalletsHint;

  /// No description provided for @allWallets.
  ///
  /// In en, this message translates to:
  /// **'All wallets'**
  String get allWallets;

  /// No description provided for @walletRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a wallet'**
  String get walletRequired;

  /// No description provided for @manageAction.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageAction;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @newTransfer.
  ///
  /// In en, this message translates to:
  /// **'New transfer'**
  String get newTransfer;

  /// No description provided for @editTransfer.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get editTransfer;

  /// No description provided for @transferFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get transferFrom;

  /// No description provided for @transferTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get transferTo;

  /// No description provided for @transferSameWallet.
  ///
  /// In en, this message translates to:
  /// **'Choose two different wallets'**
  String get transferSameWallet;

  /// No description provided for @transferSaved.
  ///
  /// In en, this message translates to:
  /// **'Transfer saved'**
  String get transferSaved;

  /// No description provided for @transferDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transfer deleted'**
  String get transferDeleted;

  /// No description provided for @deleteTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transfer?'**
  String get deleteTransferTitle;

  /// No description provided for @deleteTransferBody.
  ///
  /// In en, this message translates to:
  /// **'Both wallet balances will be updated.'**
  String get deleteTransferBody;

  /// No description provided for @transferNeedsTwoWallets.
  ///
  /// In en, this message translates to:
  /// **'Add a second wallet to move money between wallets.'**
  String get transferNeedsTwoWallets;

  /// No description provided for @transferExplainer.
  ///
  /// In en, this message translates to:
  /// **'Transfers move money between your wallets. They are not income, expenses or budget spending.'**
  String get transferExplainer;

  /// No description provided for @transferLabel.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transferLabel;

  /// No description provided for @balanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceLabel;

  /// No description provided for @walletInUse.
  ///
  /// In en, this message translates to:
  /// **'Used by {count, plural, =1{1 record} other{{count} records}}. Archive it instead.'**
  String walletInUse(int count);

  /// No description provided for @openingBalanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount, e.g. 1500.00'**
  String get openingBalanceInvalid;

  /// No description provided for @billsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills & recurring'**
  String get billsTitle;

  /// No description provided for @billsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bills, subscriptions and regular income'**
  String get billsSubtitle;

  /// No description provided for @newBill.
  ///
  /// In en, this message translates to:
  /// **'New bill'**
  String get newBill;

  /// No description provided for @newRecurringIncome.
  ///
  /// In en, this message translates to:
  /// **'New recurring income'**
  String get newRecurringIncome;

  /// No description provided for @editBill.
  ///
  /// In en, this message translates to:
  /// **'Edit bill'**
  String get editBill;

  /// No description provided for @editRecurringIncome.
  ///
  /// In en, this message translates to:
  /// **'Edit recurring income'**
  String get editRecurringIncome;

  /// No description provided for @billKindBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billKindBill;

  /// No description provided for @billKindIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get billKindIncome;

  /// No description provided for @billNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get billNameLabel;

  /// No description provided for @billNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. TNB, Unifi, Netflix, Rent'**
  String get billNameHint;

  /// No description provided for @billNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get billNameRequired;

  /// No description provided for @billAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Usual amount'**
  String get billAmountLabel;

  /// No description provided for @billAmountHelp.
  ///
  /// In en, this message translates to:
  /// **'You can change it each time you pay.'**
  String get billAmountHelp;

  /// No description provided for @repeatsLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get repeatsLabel;

  /// No description provided for @frequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get frequencyWeekly;

  /// No description provided for @frequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get frequencyMonthly;

  /// No description provided for @frequencyYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get frequencyYearly;

  /// No description provided for @everyWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every {count, plural, =1{week} other{{count} weeks}}'**
  String everyWeeks(int count);

  /// No description provided for @everyMonths.
  ///
  /// In en, this message translates to:
  /// **'Every {count, plural, =1{month} other{{count} months}}'**
  String everyMonths(int count);

  /// No description provided for @everyYears.
  ///
  /// In en, this message translates to:
  /// **'Every {count, plural, =1{year} other{{count} years}}'**
  String everyYears(int count);

  /// No description provided for @intervalLess.
  ///
  /// In en, this message translates to:
  /// **'Less often'**
  String get intervalLess;

  /// No description provided for @intervalMore.
  ///
  /// In en, this message translates to:
  /// **'More often'**
  String get intervalMore;

  /// No description provided for @firstDateLabel.
  ///
  /// In en, this message translates to:
  /// **'First due date'**
  String get firstDateLabel;

  /// No description provided for @nextDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Next due date'**
  String get nextDateLabel;

  /// No description provided for @reminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderLabel;

  /// No description provided for @reminderNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get reminderNone;

  /// No description provided for @reminderOnDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get reminderOnDay;

  /// No description provided for @reminderDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day before} other{{days} days before}}'**
  String reminderDaysBefore(int days);

  /// No description provided for @billActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get billActiveLabel;

  /// No description provided for @billActiveHelp.
  ///
  /// In en, this message translates to:
  /// **'Paused items get no reminders.'**
  String get billActiveHelp;

  /// No description provided for @billSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get billSaved;

  /// No description provided for @billDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get billDeleted;

  /// No description provided for @deleteBillTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this item?'**
  String get deleteBillTitle;

  /// No description provided for @deleteBillBody.
  ///
  /// In en, this message translates to:
  /// **'Payments already recorded stay in your transactions.'**
  String get deleteBillBody;

  /// No description provided for @pauseBill.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseBill;

  /// No description provided for @resumeBill.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeBill;

  /// No description provided for @billPausedMessage.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get billPausedMessage;

  /// No description provided for @billResumedMessage.
  ///
  /// In en, this message translates to:
  /// **'Resumed'**
  String get billResumedMessage;

  /// No description provided for @payAction.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payAction;

  /// No description provided for @receiveAction.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get receiveAction;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get markPaid;

  /// No description provided for @markReceived.
  ///
  /// In en, this message translates to:
  /// **'Mark as received'**
  String get markReceived;

  /// No description provided for @paymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded. Next due {date}.'**
  String paymentRecorded(String date);

  /// No description provided for @incomeRecorded.
  ///
  /// In en, this message translates to:
  /// **'Income recorded. Next expected {date}.'**
  String incomeRecorded(String date);

  /// No description provided for @skipOccurrence.
  ///
  /// In en, this message translates to:
  /// **'Skip this time'**
  String get skipOccurrence;

  /// No description provided for @skippedTo.
  ///
  /// In en, this message translates to:
  /// **'Skipped. Next due {date}.'**
  String skippedTo(String date);

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueToday;

  /// No description provided for @dueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get dueTomorrow;

  /// No description provided for @dueInDays.
  ///
  /// In en, this message translates to:
  /// **'Due in {days} days'**
  String dueInDays(int days);

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @overdueDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day overdue} other{{days} days overdue}}'**
  String overdueDays(int days);

  /// No description provided for @expectedToday.
  ///
  /// In en, this message translates to:
  /// **'Expected today'**
  String get expectedToday;

  /// No description provided for @expectedTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Expected tomorrow'**
  String get expectedTomorrow;

  /// No description provided for @expectedInDays.
  ///
  /// In en, this message translates to:
  /// **'Expected in {days} days'**
  String expectedInDays(int days);

  /// No description provided for @expectedOn.
  ///
  /// In en, this message translates to:
  /// **'Expected {date}'**
  String expectedOn(String date);

  /// No description provided for @lateDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day late} other{{days} days late}}'**
  String lateDays(int days);

  /// No description provided for @billsAttention.
  ///
  /// In en, this message translates to:
  /// **'Overdue & due soon'**
  String get billsAttention;

  /// No description provided for @billsLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get billsLater;

  /// No description provided for @billsPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get billsPaused;

  /// No description provided for @dueThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Bills still to pay this month'**
  String get dueThisMonth;

  /// No description provided for @noBillsTitle.
  ///
  /// In en, this message translates to:
  /// **'No bills yet'**
  String get noBillsTitle;

  /// No description provided for @noBillsBody.
  ///
  /// In en, this message translates to:
  /// **'Add bills, subscriptions and regular income to see what\'s due and get reminders.'**
  String get noBillsBody;

  /// No description provided for @addBill.
  ///
  /// In en, this message translates to:
  /// **'Add bill'**
  String get addBill;

  /// No description provided for @upcomingBills.
  ///
  /// In en, this message translates to:
  /// **'Upcoming bills'**
  String get upcomingBills;

  /// No description provided for @billsCtaTitle.
  ///
  /// In en, this message translates to:
  /// **'Track your bills'**
  String get billsCtaTitle;

  /// No description provided for @billsCtaBody.
  ///
  /// In en, this message translates to:
  /// **'Get reminded before TNB, Unifi or rent is due.'**
  String get billsCtaBody;

  /// No description provided for @nothingDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Nothing due in the next 7 days.'**
  String get nothingDueSoon;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get paymentHistory;

  /// No description provided for @noPaymentsYet.
  ///
  /// In en, this message translates to:
  /// **'No payments recorded yet.'**
  String get noPaymentsYet;

  /// No description provided for @billRemindersSetting.
  ///
  /// In en, this message translates to:
  /// **'Bill reminders'**
  String get billRemindersSetting;

  /// No description provided for @billRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications on this device before bills are due'**
  String get billRemindersSubtitle;

  /// No description provided for @notificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for DuitKu. Turn them on in Android settings to get reminders.'**
  String get notificationsDenied;

  /// No description provided for @billRemindersChannel.
  ///
  /// In en, this message translates to:
  /// **'Bill reminders'**
  String get billRemindersChannel;

  /// No description provided for @billRemindersChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders before bills and recurring income are due'**
  String get billRemindersChannelDescription;

  /// No description provided for @billReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Due {days, plural, =0{today} =1{tomorrow} other{in {days} days}}. Open DuitKu to mark it as paid.'**
  String billReminderBody(int days);

  /// No description provided for @incomeReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Expected {days, plural, =0{today} =1{tomorrow} other{in {days} days}}.'**
  String incomeReminderBody(int days);

  /// No description provided for @billPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get billPayTitle;

  /// No description provided for @billReceiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Record income'**
  String get billReceiveTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ms'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
