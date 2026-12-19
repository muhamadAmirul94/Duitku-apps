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
  /// **'MyBudgetly'**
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
  /// **'Your data stays on this phone. No sign-up, no account, and it works without internet.'**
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

  /// New transaction form: saves and keeps the form open for the next transaction.
  ///
  /// In en, this message translates to:
  /// **'Save & add another'**
  String get saveAndAddAnother;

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
  /// **'Enter an amount greater than zero'**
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

  /// No description provided for @sectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get sectionPrivacy;

  /// No description provided for @privacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your financial data is stored only on this device. MyBudgetly has no account and never sends your records, receipts or notes anywhere. The free version shows ads from Google AdMob, which may use your device’s advertising ID; Premium removes them.'**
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
  /// **'Set a monthly limit for all spending or for a category, and MyBudgetly will track it for you.'**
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
  /// **'Used by {count, plural, =1{1 record} other{{count} records}}. Archive it instead.'**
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
  /// **'The balance before the first transaction you record in MyBudgetly.'**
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
  /// **'Notifications are off for MyBudgetly. Turn them on in Android settings to get reminders.'**
  String get notificationsDenied;

  /// No description provided for @billRemindersChannel.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get billRemindersChannel;

  /// No description provided for @billRemindersChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders for bills, recurring income and debt payments'**
  String get billRemindersChannelDescription;

  /// No description provided for @billReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Due {days, plural, =0{today} =1{tomorrow} other{in {days} days}}. Open MyBudgetly to mark it as paid.'**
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

  /// No description provided for @catDebts.
  ///
  /// In en, this message translates to:
  /// **'Debts & loans'**
  String get catDebts;

  /// No description provided for @debtsTitle.
  ///
  /// In en, this message translates to:
  /// **'Debts & loans'**
  String get debtsTitle;

  /// No description provided for @debtsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Loans, credit cards and money lent'**
  String get debtsSubtitle;

  /// No description provided for @addDebt.
  ///
  /// In en, this message translates to:
  /// **'Add debt'**
  String get addDebt;

  /// No description provided for @addMoneyLent.
  ///
  /// In en, this message translates to:
  /// **'Add money I lent'**
  String get addMoneyLent;

  /// No description provided for @newDebt.
  ///
  /// In en, this message translates to:
  /// **'New debt'**
  String get newDebt;

  /// No description provided for @newMoneyLent.
  ///
  /// In en, this message translates to:
  /// **'Money I lent'**
  String get newMoneyLent;

  /// No description provided for @editDebt.
  ///
  /// In en, this message translates to:
  /// **'Edit debt'**
  String get editDebt;

  /// No description provided for @noDebtsTitle.
  ///
  /// In en, this message translates to:
  /// **'No debts tracked'**
  String get noDebtsTitle;

  /// No description provided for @noDebtsBody.
  ///
  /// In en, this message translates to:
  /// **'Add loans, credit cards and money owed to or by family and friends. Record repayments to see what is left and when you will be debt-free.'**
  String get noDebtsBody;

  /// No description provided for @debtsYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get debtsYouOwe;

  /// No description provided for @debtsOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get debtsOwedToYou;

  /// No description provided for @debtsSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get debtsSettled;

  /// No description provided for @debtSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get debtSettled;

  /// No description provided for @debtFreeBy.
  ///
  /// In en, this message translates to:
  /// **'Debt-free by {month}'**
  String debtFreeBy(String month);

  /// No description provided for @debtFreeLabel.
  ///
  /// In en, this message translates to:
  /// **'Debt-free by'**
  String get debtFreeLabel;

  /// No description provided for @planNotFinished.
  ///
  /// In en, this message translates to:
  /// **'Not paid off within 50 years at these payments'**
  String get planNotFinished;

  /// No description provided for @planNotFinishedLong.
  ///
  /// In en, this message translates to:
  /// **'At these payments some debts are not paid off within 50 years, because the payment does not cover the interest. Pay more each month.'**
  String get planNotFinishedLong;

  /// No description provided for @monthlyPaymentsTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} in monthly payments'**
  String monthlyPaymentsTotal(String amount);

  /// No description provided for @payoffPlanner.
  ///
  /// In en, this message translates to:
  /// **'Payoff planner'**
  String get payoffPlanner;

  /// No description provided for @perMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String perMonth(String amount);

  /// No description provided for @dueDayShort.
  ///
  /// In en, this message translates to:
  /// **'due on the {day}'**
  String dueDayShort(int day);

  /// No description provided for @dueDayEveryMonth.
  ///
  /// In en, this message translates to:
  /// **'Day {day} every month'**
  String dueDayEveryMonth(int day);

  /// No description provided for @dueDayOption.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dueDayOption(int day);

  /// No description provided for @dueDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Due day each month'**
  String get dueDayLabel;

  /// No description provided for @dueDayNone.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get dueDayNone;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @debtKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get debtKindLabel;

  /// No description provided for @debtKindPtptn.
  ///
  /// In en, this message translates to:
  /// **'Student loan / PTPTN'**
  String get debtKindPtptn;

  /// No description provided for @debtKindCar.
  ///
  /// In en, this message translates to:
  /// **'Car loan'**
  String get debtKindCar;

  /// No description provided for @debtKindHome.
  ///
  /// In en, this message translates to:
  /// **'Home loan'**
  String get debtKindHome;

  /// No description provided for @debtKindPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal loan'**
  String get debtKindPersonal;

  /// No description provided for @debtKindCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get debtKindCard;

  /// No description provided for @debtKindBnpl.
  ///
  /// In en, this message translates to:
  /// **'PayLater (BNPL)'**
  String get debtKindBnpl;

  /// No description provided for @debtKindPerson.
  ///
  /// In en, this message translates to:
  /// **'Family & friends'**
  String get debtKindPerson;

  /// No description provided for @debtKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get debtKindOther;

  /// No description provided for @debtIOwe.
  ///
  /// In en, this message translates to:
  /// **'I owe'**
  String get debtIOwe;

  /// No description provided for @debtOwedToMe.
  ///
  /// In en, this message translates to:
  /// **'Owed to me'**
  String get debtOwedToMe;

  /// No description provided for @debtNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get debtNameLabel;

  /// No description provided for @debtNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Proton Saga loan'**
  String get debtNameHint;

  /// No description provided for @debtNameLentLabel.
  ///
  /// In en, this message translates to:
  /// **'Who owes you'**
  String get debtNameLentLabel;

  /// No description provided for @debtNameLentHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Aiman'**
  String get debtNameLentHint;

  /// No description provided for @debtNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get debtNameRequired;

  /// No description provided for @debtPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'How is it repaid?'**
  String get debtPlanLabel;

  /// No description provided for @debtPlanInstalment.
  ///
  /// In en, this message translates to:
  /// **'Instalments'**
  String get debtPlanInstalment;

  /// No description provided for @debtPlanReducing.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get debtPlanReducing;

  /// No description provided for @debtPlanFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get debtPlanFlexible;

  /// No description provided for @debtPlanInstalmentHelp.
  ///
  /// In en, this message translates to:
  /// **'Fixed monthly instalments with flat-rate interest, like hire purchase, personal loans, PTPTN or PayLater. Use 0% if interest-free.'**
  String get debtPlanInstalmentHelp;

  /// No description provided for @debtPlanReducingHelp.
  ///
  /// In en, this message translates to:
  /// **'Interest is charged on the remaining balance, like credit cards and home loans.'**
  String get debtPlanReducingHelp;

  /// No description provided for @debtPlanFlexibleHelp.
  ///
  /// In en, this message translates to:
  /// **'No interest and no fixed schedule, like money borrowed from family.'**
  String get debtPlanFlexibleHelp;

  /// No description provided for @debtPrincipalLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount borrowed'**
  String get debtPrincipalLabel;

  /// No description provided for @debtFlatRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Flat interest rate (% a year)'**
  String get debtFlatRateLabel;

  /// No description provided for @debtRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Interest rate (% a year)'**
  String get debtRateLabel;

  /// No description provided for @debtRateZeroHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave empty or 0 if interest-free'**
  String get debtRateZeroHelp;

  /// No description provided for @rateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a rate from 0 to 100'**
  String get rateInvalid;

  /// No description provided for @debtTermLabel.
  ///
  /// In en, this message translates to:
  /// **'Term (months)'**
  String get debtTermLabel;

  /// No description provided for @debtTermInvalid.
  ///
  /// In en, this message translates to:
  /// **'1 to 600 months'**
  String get debtTermInvalid;

  /// No description provided for @debtPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Already paid'**
  String get debtPaidLabel;

  /// No description provided for @debtPaidInvalid.
  ///
  /// In en, this message translates to:
  /// **'Less than the term'**
  String get debtPaidInvalid;

  /// No description provided for @debtBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount owed now'**
  String get debtBalanceLabel;

  /// No description provided for @debtLentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount owed to you'**
  String get debtLentAmountLabel;

  /// No description provided for @debtPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly payment'**
  String get debtPaymentLabel;

  /// No description provided for @debtPaymentHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. Needed for the payoff date and reminders.'**
  String get debtPaymentHelp;

  /// No description provided for @instalmentFixed.
  ///
  /// In en, this message translates to:
  /// **'Monthly instalment: {amount}'**
  String instalmentFixed(String amount);

  /// No description provided for @creditLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit limit (optional)'**
  String get creditLimitLabel;

  /// No description provided for @debtBalanceEditHint.
  ///
  /// In en, this message translates to:
  /// **'To change the amount owed, use Update balance on the debt.'**
  String get debtBalanceEditHint;

  /// No description provided for @followCardWallet.
  ///
  /// In en, this message translates to:
  /// **'Use my credit card wallet'**
  String get followCardWallet;

  /// No description provided for @followCardWalletHelp.
  ///
  /// In en, this message translates to:
  /// **'The amount owed follows the card wallet. Spending on the card adds to it; payments are transfers to the card.'**
  String get followCardWalletHelp;

  /// No description provided for @cardPaymentsAreTransfers.
  ///
  /// In en, this message translates to:
  /// **'Payments are recorded as transfers to {wallet}, so card spending is not counted twice.'**
  String cardPaymentsAreTransfers(String wallet);

  /// No description provided for @recordLentTitle.
  ///
  /// In en, this message translates to:
  /// **'Record the money I lent'**
  String get recordLentTitle;

  /// No description provided for @recordLentHelp.
  ///
  /// In en, this message translates to:
  /// **'Taken out of the wallet below today, under Debts & loans'**
  String get recordLentHelp;

  /// No description provided for @recordBorrowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Record the money I received'**
  String get recordBorrowedTitle;

  /// No description provided for @recordBorrowedHelp.
  ///
  /// In en, this message translates to:
  /// **'Added to the wallet below today, under Debts & loans. Leave off for bank loans paid straight to a seller.'**
  String get recordBorrowedHelp;

  /// No description provided for @payFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get payFromLabel;

  /// No description provided for @receiveIntoLabel.
  ///
  /// In en, this message translates to:
  /// **'Received into'**
  String get receiveIntoLabel;

  /// No description provided for @repaymentCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category for repayments'**
  String get repaymentCategoryLabel;

  /// No description provided for @monthlyInstalment.
  ///
  /// In en, this message translates to:
  /// **'Monthly instalment'**
  String get monthlyInstalment;

  /// No description provided for @totalInterest.
  ///
  /// In en, this message translates to:
  /// **'Total interest'**
  String get totalInterest;

  /// No description provided for @totalPayable.
  ///
  /// In en, this message translates to:
  /// **'Total to repay'**
  String get totalPayable;

  /// No description provided for @leftToPay.
  ///
  /// In en, this message translates to:
  /// **'Left to pay'**
  String get leftToPay;

  /// No description provided for @stillOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Still owed to you'**
  String get stillOwedToYou;

  /// No description provided for @stillOwed.
  ///
  /// In en, this message translates to:
  /// **'{amount} owed'**
  String stillOwed(String amount);

  /// No description provided for @debtSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get debtSaved;

  /// No description provided for @debtDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get debtDeleted;

  /// No description provided for @deleteDebtTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this debt?'**
  String get deleteDebtTitle;

  /// No description provided for @deleteDebtBody.
  ///
  /// In en, this message translates to:
  /// **'Recorded payments stay in your transactions. Its monthly reminder is removed.'**
  String get deleteDebtBody;

  /// No description provided for @updateBalance.
  ///
  /// In en, this message translates to:
  /// **'Update balance'**
  String get updateBalance;

  /// No description provided for @updateBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Enter what is owed today, for example from your latest statement. Payments you record from now on reduce it.'**
  String get updateBalanceBody;

  /// No description provided for @balanceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Balance updated'**
  String get balanceUpdated;

  /// No description provided for @recordDebtPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get recordDebtPayment;

  /// No description provided for @recordRepaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Record repayment received'**
  String get recordRepaymentReceived;

  /// No description provided for @debtPaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded. {amount} left.'**
  String debtPaymentRecorded(String amount);

  /// No description provided for @debtFullyRepaid.
  ///
  /// In en, this message translates to:
  /// **'Fully repaid. Well done!'**
  String get debtFullyRepaid;

  /// No description provided for @loanFullyReceived.
  ///
  /// In en, this message translates to:
  /// **'Fully repaid to you'**
  String get loanFullyReceived;

  /// No description provided for @cardPaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Card payment recorded'**
  String get cardPaymentRecorded;

  /// No description provided for @debtAmountTooHigh.
  ///
  /// In en, this message translates to:
  /// **'More than the {amount} still owed'**
  String debtAmountTooHigh(String amount);

  /// No description provided for @debtRepaidOf.
  ///
  /// In en, this message translates to:
  /// **'{paid} repaid of {total}'**
  String debtRepaidOf(String paid, String total);

  /// No description provided for @debtReceivedOf.
  ///
  /// In en, this message translates to:
  /// **'{paid} received of {total}'**
  String debtReceivedOf(String paid, String total);

  /// No description provided for @creditAvailable.
  ///
  /// In en, this message translates to:
  /// **'{available} available of {limit} limit'**
  String creditAvailable(String available, String limit);

  /// No description provided for @followsWallet.
  ///
  /// In en, this message translates to:
  /// **'Follows {wallet}'**
  String followsWallet(String wallet);

  /// No description provided for @interestLabel.
  ///
  /// In en, this message translates to:
  /// **'Interest'**
  String get interestLabel;

  /// No description provided for @interestFree.
  ///
  /// In en, this message translates to:
  /// **'Interest-free'**
  String get interestFree;

  /// No description provided for @interestFlat.
  ///
  /// In en, this message translates to:
  /// **'{rate} flat a year'**
  String interestFlat(String rate);

  /// No description provided for @interestReducing.
  ///
  /// In en, this message translates to:
  /// **'{rate} a year on the balance'**
  String interestReducing(String rate);

  /// No description provided for @paidOffBy.
  ///
  /// In en, this message translates to:
  /// **'Paid off by'**
  String get paidOffBy;

  /// No description provided for @interestStillToPay.
  ///
  /// In en, this message translates to:
  /// **'Interest still to pay'**
  String get interestStillToPay;

  /// No description provided for @debtNeedsPayment.
  ///
  /// In en, this message translates to:
  /// **'Add a monthly payment to see when it will be paid off.'**
  String get debtNeedsPayment;

  /// No description provided for @paymentBelowInterest.
  ///
  /// In en, this message translates to:
  /// **'This payment does not cover the interest, so the debt is not paid off. Pay more each month.'**
  String get paymentBelowInterest;

  /// No description provided for @interestNotAddedNote.
  ///
  /// In en, this message translates to:
  /// **'Interest is not added to the balance automatically. Update the balance from your statement now and then.'**
  String get interestNotAddedNote;

  /// No description provided for @debtRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Add to Bills & recurring'**
  String get debtRemindMe;

  /// No description provided for @debtReminderAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to Bills & recurring'**
  String get debtReminderAdded;

  /// No description provided for @debtReminderOn.
  ///
  /// In en, this message translates to:
  /// **'In Bills & recurring'**
  String get debtReminderOn;

  /// No description provided for @debtReminderOnHelp.
  ///
  /// In en, this message translates to:
  /// **'You can pay it from Bills too. Reminders follow your debt reminder settings.'**
  String get debtReminderOnHelp;

  /// No description provided for @debtReminderNeedsDetails.
  ///
  /// In en, this message translates to:
  /// **'Set a monthly payment and due day to add it to Bills & recurring.'**
  String get debtReminderNeedsDetails;

  /// No description provided for @billLinkedToDebt.
  ///
  /// In en, this message translates to:
  /// **'Reminder for a debt: paying it also reduces what you owe.'**
  String get billLinkedToDebt;

  /// No description provided for @paymentPlan.
  ///
  /// In en, this message translates to:
  /// **'Payment plan'**
  String get paymentPlan;

  /// No description provided for @balanceAfter.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String balanceAfter(String amount);

  /// No description provided for @seeAllPayments.
  ///
  /// In en, this message translates to:
  /// **'See all {count} payments'**
  String seeAllPayments(int count);

  /// No description provided for @durationMonths.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, =1{1 month} other{{months} months}}'**
  String durationMonths(int months);

  /// No description provided for @durationYears.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 year} other{{years} years}}'**
  String durationYears(int years);

  /// No description provided for @durationYearsMonths.
  ///
  /// In en, this message translates to:
  /// **'{years} {months}'**
  String durationYearsMonths(String years, String months);

  /// No description provided for @plannerIntro.
  ///
  /// In en, this message translates to:
  /// **'Pay the monthly payment on every debt, then put anything extra, and every payment freed by a debt you finish, on one debt at a time.'**
  String get plannerIntro;

  /// No description provided for @strategyAvalanche.
  ///
  /// In en, this message translates to:
  /// **'Avalanche'**
  String get strategyAvalanche;

  /// No description provided for @strategySnowball.
  ///
  /// In en, this message translates to:
  /// **'Snowball'**
  String get strategySnowball;

  /// No description provided for @strategyAvalancheHelp.
  ///
  /// In en, this message translates to:
  /// **'Highest interest rate first. Usually the least interest overall.'**
  String get strategyAvalancheHelp;

  /// No description provided for @strategySnowballHelp.
  ///
  /// In en, this message translates to:
  /// **'Smallest balance first. Each debt you clear frees its payment for the next, and quick wins keep you going.'**
  String get strategySnowballHelp;

  /// No description provided for @plannerExtraLabel.
  ///
  /// In en, this message translates to:
  /// **'Extra each month'**
  String get plannerExtraLabel;

  /// No description provided for @plannerExtraHelp.
  ///
  /// In en, this message translates to:
  /// **'On top of {amount} in monthly payments'**
  String plannerExtraHelp(String amount);

  /// No description provided for @interestToPay.
  ///
  /// In en, this message translates to:
  /// **'Interest to pay'**
  String get interestToPay;

  /// No description provided for @plannerSavings.
  ///
  /// In en, this message translates to:
  /// **'{time} sooner and {amount} less interest than paying each debt on its own'**
  String plannerSavings(String time, String amount);

  /// No description provided for @plannerOrder.
  ///
  /// In en, this message translates to:
  /// **'Order to pay off'**
  String get plannerOrder;

  /// No description provided for @paidOffIn.
  ///
  /// In en, this message translates to:
  /// **'Done {month}'**
  String paidOffIn(String month);

  /// No description provided for @notPaidOff.
  ///
  /// In en, this message translates to:
  /// **'Not within 50 years'**
  String get notPaidOff;

  /// No description provided for @plannerNotIncluded.
  ///
  /// In en, this message translates to:
  /// **'Not included, no monthly payment: {names}'**
  String plannerNotIncluded(String names);

  /// No description provided for @plannerDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimates only. Interest on balances is worked out monthly. Instalment loans already include their interest, and early-settlement rebates are not counted.'**
  String get plannerDisclaimer;

  /// No description provided for @plannerEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to plan yet'**
  String get plannerEmptyTitle;

  /// No description provided for @plannerEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the debts you owe to see when you could be debt-free.'**
  String get plannerEmptyBody;

  /// No description provided for @plannerNeedsPayments.
  ///
  /// In en, this message translates to:
  /// **'Add a monthly payment to the debts you owe to see your debt-free date.'**
  String get plannerNeedsPayments;

  /// No description provided for @savePlan.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get savePlan;

  /// No description provided for @planSaved.
  ///
  /// In en, this message translates to:
  /// **'Plan saved'**
  String get planSaved;

  /// No description provided for @factDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get factDue;

  /// No description provided for @factTerm.
  ///
  /// In en, this message translates to:
  /// **'Term'**
  String get factTerm;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get timeLeft;

  /// No description provided for @currencyPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose currency'**
  String get currencyPickerTitle;

  /// No description provided for @currencySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search currency'**
  String get currencySearchHint;

  /// No description provided for @currencySetupHint.
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Settings'**
  String get currencySetupHint;

  /// No description provided for @currencyChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}?'**
  String currencyChangeTitle(String name);

  /// No description provided for @currencyChangeBody.
  ///
  /// In en, this message translates to:
  /// **'Amounts are not converted: {before} will show as {after}. Use this if your records are already in this currency or you are starting fresh. MyBudgetly works offline, so it does not fetch exchange rates.'**
  String currencyChangeBody(String before, String after);

  /// No description provided for @currencyChange.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get currencyChange;

  /// No description provided for @currencyChanged.
  ///
  /// In en, this message translates to:
  /// **'Amounts now show in {code}'**
  String currencyChanged(String code);

  /// No description provided for @curMYR.
  ///
  /// In en, this message translates to:
  /// **'Malaysian Ringgit'**
  String get curMYR;

  /// No description provided for @curSGD.
  ///
  /// In en, this message translates to:
  /// **'Singapore Dollar'**
  String get curSGD;

  /// No description provided for @curBND.
  ///
  /// In en, this message translates to:
  /// **'Brunei Dollar'**
  String get curBND;

  /// No description provided for @curIDR.
  ///
  /// In en, this message translates to:
  /// **'Indonesian Rupiah'**
  String get curIDR;

  /// No description provided for @curTHB.
  ///
  /// In en, this message translates to:
  /// **'Thai Baht'**
  String get curTHB;

  /// No description provided for @curPHP.
  ///
  /// In en, this message translates to:
  /// **'Philippine Peso'**
  String get curPHP;

  /// No description provided for @curVND.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese Dong'**
  String get curVND;

  /// No description provided for @curCNY.
  ///
  /// In en, this message translates to:
  /// **'Chinese Yuan'**
  String get curCNY;

  /// No description provided for @curHKD.
  ///
  /// In en, this message translates to:
  /// **'Hong Kong Dollar'**
  String get curHKD;

  /// No description provided for @curTWD.
  ///
  /// In en, this message translates to:
  /// **'New Taiwan Dollar'**
  String get curTWD;

  /// No description provided for @curJPY.
  ///
  /// In en, this message translates to:
  /// **'Japanese Yen'**
  String get curJPY;

  /// No description provided for @curKRW.
  ///
  /// In en, this message translates to:
  /// **'South Korean Won'**
  String get curKRW;

  /// No description provided for @curINR.
  ///
  /// In en, this message translates to:
  /// **'Indian Rupee'**
  String get curINR;

  /// No description provided for @curPKR.
  ///
  /// In en, this message translates to:
  /// **'Pakistani Rupee'**
  String get curPKR;

  /// No description provided for @curBDT.
  ///
  /// In en, this message translates to:
  /// **'Bangladeshi Taka'**
  String get curBDT;

  /// No description provided for @curSAR.
  ///
  /// In en, this message translates to:
  /// **'Saudi Riyal'**
  String get curSAR;

  /// No description provided for @curAED.
  ///
  /// In en, this message translates to:
  /// **'UAE Dirham'**
  String get curAED;

  /// No description provided for @curUSD.
  ///
  /// In en, this message translates to:
  /// **'US Dollar'**
  String get curUSD;

  /// No description provided for @curEUR.
  ///
  /// In en, this message translates to:
  /// **'Euro'**
  String get curEUR;

  /// No description provided for @curGBP.
  ///
  /// In en, this message translates to:
  /// **'British Pound'**
  String get curGBP;

  /// No description provided for @curAUD.
  ///
  /// In en, this message translates to:
  /// **'Australian Dollar'**
  String get curAUD;

  /// No description provided for @curNZD.
  ///
  /// In en, this message translates to:
  /// **'New Zealand Dollar'**
  String get curNZD;

  /// No description provided for @curCAD.
  ///
  /// In en, this message translates to:
  /// **'Canadian Dollar'**
  String get curCAD;

  /// No description provided for @curCHF.
  ///
  /// In en, this message translates to:
  /// **'Swiss Franc'**
  String get curCHF;

  /// No description provided for @savingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get savingsTitle;

  /// No description provided for @savingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Goals, ASB, Tabung Haji and EPF'**
  String get savingsSubtitle;

  /// No description provided for @addGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get addGoal;

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New savings goal'**
  String get newGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get editGoal;

  /// No description provided for @noSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Start saving for something'**
  String get noSavingsTitle;

  /// No description provided for @noSavingsBody.
  ///
  /// In en, this message translates to:
  /// **'Set a goal like an emergency fund or Hari Raya, and see how much to put aside each month.'**
  String get noSavingsBody;

  /// No description provided for @trackLongTermSavings.
  ///
  /// In en, this message translates to:
  /// **'Track ASB, Tabung Haji or EPF'**
  String get trackLongTermSavings;

  /// No description provided for @goalsSection.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsSection;

  /// No description provided for @noActiveGoals.
  ///
  /// In en, this message translates to:
  /// **'No open goals. Start one for your next big plan.'**
  String get noActiveGoals;

  /// No description provided for @completedGoals.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedGoals;

  /// No description provided for @savedForGoals.
  ///
  /// In en, this message translates to:
  /// **'Saved for goals'**
  String get savedForGoals;

  /// No description provided for @longTermSavings.
  ///
  /// In en, this message translates to:
  /// **'Long-term savings'**
  String get longTermSavings;

  /// No description provided for @longTermSavingsNote.
  ///
  /// In en, this message translates to:
  /// **'Balances you type in from your statements. MyBudgetly does not connect to these schemes, and they are not part of your wallet balance.'**
  String get longTermSavingsNote;

  /// No description provided for @addSavingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addSavingsAccount;

  /// No description provided for @goalSavedOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {target}'**
  String goalSavedOf(String saved, String target);

  /// No description provided for @goalTargetOf.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String goalTargetOf(String target);

  /// No description provided for @goalSavedLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get goalSavedLabel;

  /// No description provided for @goalRemaining.
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String goalRemaining(String amount);

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get goalReached;

  /// No description provided for @goalReachedMessage.
  ///
  /// In en, this message translates to:
  /// **'Well done! You reached {name}.'**
  String goalReachedMessage(String name);

  /// No description provided for @goalReachedBanner.
  ///
  /// In en, this message translates to:
  /// **'You saved the full amount. Mark the goal as done once you have used the money.'**
  String get goalReachedBanner;

  /// No description provided for @goalOverdue.
  ///
  /// In en, this message translates to:
  /// **'The target date has passed'**
  String get goalOverdue;

  /// No description provided for @goalOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track this month'**
  String get goalOnTrack;

  /// No description provided for @goalNoDate.
  ///
  /// In en, this message translates to:
  /// **'No target date'**
  String get goalNoDate;

  /// No description provided for @goalSaveMoreThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} more this month'**
  String goalSaveMoreThisMonth(String amount);

  /// No description provided for @goalByDate.
  ///
  /// In en, this message translates to:
  /// **'By {date}'**
  String goalByDate(String date);

  /// No description provided for @goalKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving for'**
  String get goalKindLabel;

  /// No description provided for @goalKindEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency fund'**
  String get goalKindEmergency;

  /// No description provided for @goalKindHariRaya.
  ///
  /// In en, this message translates to:
  /// **'Hari Raya'**
  String get goalKindHariRaya;

  /// No description provided for @goalKindWedding.
  ///
  /// In en, this message translates to:
  /// **'Wedding'**
  String get goalKindWedding;

  /// No description provided for @goalKindHajj.
  ///
  /// In en, this message translates to:
  /// **'Hajj / Umrah'**
  String get goalKindHajj;

  /// No description provided for @goalKindHouse.
  ///
  /// In en, this message translates to:
  /// **'House deposit'**
  String get goalKindHouse;

  /// No description provided for @goalKindEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get goalKindEducation;

  /// No description provided for @goalKindTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get goalKindTravel;

  /// No description provided for @goalKindVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get goalKindVehicle;

  /// No description provided for @goalKindGadget.
  ///
  /// In en, this message translates to:
  /// **'Gadget'**
  String get goalKindGadget;

  /// No description provided for @goalKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get goalKindOther;

  /// No description provided for @goalNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalNameLabel;

  /// No description provided for @goalNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for this goal'**
  String get goalNameRequired;

  /// No description provided for @goalTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get goalTargetLabel;

  /// No description provided for @goalAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved (optional)'**
  String get goalAlreadySaved;

  /// No description provided for @goalAlreadySavedHelp.
  ///
  /// In en, this message translates to:
  /// **'Money you have put aside for this already. No wallet balance changes.'**
  String get goalAlreadySavedHelp;

  /// No description provided for @goalHasDate.
  ///
  /// In en, this message translates to:
  /// **'Set a target date'**
  String get goalHasDate;

  /// No description provided for @goalTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get goalTargetDate;

  /// No description provided for @goalMonthlyPreview.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} a month for {months, plural, =1{1 month} other{{months} months}} to get there.'**
  String goalMonthlyPreview(String amount, int months);

  /// No description provided for @goalWalletLabel.
  ///
  /// In en, this message translates to:
  /// **'Kept in (optional)'**
  String get goalWalletLabel;

  /// No description provided for @goalWalletHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick the wallet where you keep this money, and MyBudgetly can record a transfer each time you add to the goal from another wallet.'**
  String get goalWalletHelp;

  /// No description provided for @goalNoWallet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get goalNoWallet;

  /// No description provided for @goalArchivedWallet.
  ///
  /// In en, this message translates to:
  /// **'Archived wallet'**
  String get goalArchivedWallet;

  /// No description provided for @goalSaved.
  ///
  /// In en, this message translates to:
  /// **'Goal saved'**
  String get goalSaved;

  /// No description provided for @goalMonthlyNeed.
  ///
  /// In en, this message translates to:
  /// **'Needed each month'**
  String get goalMonthlyNeed;

  /// No description provided for @goalThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Saved this month'**
  String get goalThisMonth;

  /// No description provided for @goalKeptIn.
  ///
  /// In en, this message translates to:
  /// **'Kept in'**
  String get goalKeptIn;

  /// No description provided for @addToGoal.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get addToGoal;

  /// No description provided for @withdrawFromGoal.
  ///
  /// In en, this message translates to:
  /// **'Take out'**
  String get withdrawFromGoal;

  /// No description provided for @goalMoveFrom.
  ///
  /// In en, this message translates to:
  /// **'Move it from another wallet'**
  String get goalMoveFrom;

  /// No description provided for @goalMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move it to another wallet'**
  String get goalMoveTo;

  /// No description provided for @goalTransferHelp.
  ///
  /// In en, this message translates to:
  /// **'Also records a transfer from {from} to {to}.'**
  String goalTransferHelp(String from, String to);

  /// No description provided for @goalNotMovedHelp.
  ///
  /// In en, this message translates to:
  /// **'Only the goal changes; wallet balances stay the same.'**
  String get goalNotMovedHelp;

  /// No description provided for @goalMoneyAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to your goal'**
  String get goalMoneyAdded;

  /// No description provided for @goalMoneyTakenOut.
  ///
  /// In en, this message translates to:
  /// **'Taken out of your goal'**
  String get goalMoneyTakenOut;

  /// No description provided for @goalWithdrawTooHigh.
  ///
  /// In en, this message translates to:
  /// **'You can take out at most {amount}'**
  String goalWithdrawTooHigh(String amount);

  /// No description provided for @goalHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get goalHistory;

  /// No description provided for @goalNoEntries.
  ///
  /// In en, this message translates to:
  /// **'Nothing added yet.'**
  String get goalNoEntries;

  /// No description provided for @goalEntryFrom.
  ///
  /// In en, this message translates to:
  /// **'From {wallet}'**
  String goalEntryFrom(String wallet);

  /// No description provided for @goalEntryTo.
  ///
  /// In en, this message translates to:
  /// **'To {wallet}'**
  String goalEntryTo(String wallet);

  /// No description provided for @goalEntryNotMoved.
  ///
  /// In en, this message translates to:
  /// **'Goal only'**
  String get goalEntryNotMoved;

  /// No description provided for @deleteGoalEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteGoalEntryTitle;

  /// No description provided for @deleteGoalEntryBody.
  ///
  /// In en, this message translates to:
  /// **'The goal\'s saved amount will change.'**
  String get deleteGoalEntryBody;

  /// No description provided for @deleteGoalEntryTransferBody.
  ///
  /// In en, this message translates to:
  /// **'The goal\'s saved amount will change, and the transfer between wallets is deleted too.'**
  String get deleteGoalEntryTransferBody;

  /// No description provided for @goalEntryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get goalEntryDeleted;

  /// No description provided for @goalEntryDeleteBelowZero.
  ///
  /// In en, this message translates to:
  /// **'This would take the goal below zero. Delete the money taken out first.'**
  String get goalEntryDeleteBelowZero;

  /// No description provided for @markGoalDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markGoalDone;

  /// No description provided for @reopenGoal.
  ///
  /// In en, this message translates to:
  /// **'Reopen goal'**
  String get reopenGoal;

  /// No description provided for @goalMarkedDone.
  ///
  /// In en, this message translates to:
  /// **'Goal moved to Completed'**
  String get goalMarkedDone;

  /// No description provided for @goalReopened.
  ///
  /// In en, this message translates to:
  /// **'Goal reopened'**
  String get goalReopened;

  /// No description provided for @deleteGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this goal?'**
  String get deleteGoalTitle;

  /// No description provided for @deleteGoalBody.
  ///
  /// In en, this message translates to:
  /// **'Its history is deleted. Transfers it recorded between wallets stay, because that money really moved.'**
  String get deleteGoalBody;

  /// No description provided for @goalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Goal deleted'**
  String get goalDeleted;

  /// No description provided for @newSavingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Track savings'**
  String get newSavingsAccount;

  /// No description provided for @editSavingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit savings'**
  String get editSavingsAccount;

  /// No description provided for @accountKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accountKindLabel;

  /// No description provided for @accountKindAsb.
  ///
  /// In en, this message translates to:
  /// **'ASB'**
  String get accountKindAsb;

  /// No description provided for @accountKindTabungHaji.
  ///
  /// In en, this message translates to:
  /// **'Tabung Haji'**
  String get accountKindTabungHaji;

  /// No description provided for @accountKindEpf.
  ///
  /// In en, this message translates to:
  /// **'EPF'**
  String get accountKindEpf;

  /// No description provided for @accountKindSspn.
  ///
  /// In en, this message translates to:
  /// **'SSPN'**
  String get accountKindSspn;

  /// No description provided for @accountKindPrs.
  ///
  /// In en, this message translates to:
  /// **'PRS'**
  String get accountKindPrs;

  /// No description provided for @accountKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get accountKindOther;

  /// No description provided for @accountNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountNameLabel;

  /// No description provided for @accountNameOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get accountNameOptionalLabel;

  /// No description provided for @accountNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Akaun 2, ASB for Aisyah'**
  String get accountNameHint;

  /// No description provided for @accountNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get accountNameRequired;

  /// No description provided for @accountBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get accountBalanceLabel;

  /// No description provided for @accountBalanceDate.
  ///
  /// In en, this message translates to:
  /// **'Balance as of'**
  String get accountBalanceDate;

  /// No description provided for @balanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid balance'**
  String get balanceInvalid;

  /// No description provided for @balanceUpdatedOn.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String balanceUpdatedOn(String date);

  /// No description provided for @changeSince.
  ///
  /// In en, this message translates to:
  /// **'since {date}'**
  String changeSince(String date);

  /// No description provided for @changeThisYear.
  ///
  /// In en, this message translates to:
  /// **'this year'**
  String get changeThisYear;

  /// No description provided for @balanceHistory.
  ///
  /// In en, this message translates to:
  /// **'Balance history'**
  String get balanceHistory;

  /// No description provided for @balanceSameDayHelp.
  ///
  /// In en, this message translates to:
  /// **'A balance already recorded on this day is replaced.'**
  String get balanceSameDayHelp;

  /// No description provided for @deleteBalanceRecordTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this balance?'**
  String get deleteBalanceRecordTitle;

  /// No description provided for @balanceRecordDeleted.
  ///
  /// In en, this message translates to:
  /// **'Balance deleted'**
  String get balanceRecordDeleted;

  /// No description provided for @deleteSavingsAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteSavingsAccountTitle(String name);

  /// No description provided for @deleteSavingsAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Its balance history is deleted from MyBudgetly. Nothing else changes.'**
  String get deleteSavingsAccountBody;

  /// No description provided for @savingsAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get savingsAccountDeleted;

  /// No description provided for @savingsAccountSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savingsAccountSaved;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @reportLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get reportLastMonth;

  /// No description provided for @reportLast3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get reportLast3Months;

  /// No description provided for @reportLast6Months.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get reportLast6Months;

  /// No description provided for @reportThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get reportThisYear;

  /// No description provided for @reportLastYear.
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get reportLastYear;

  /// No description provided for @reportCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reportCustom;

  /// No description provided for @reportAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get reportAllTypes;

  /// No description provided for @reportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get reportEmptyTitle;

  /// No description provided for @reportEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try another period or filter.'**
  String get reportEmptyBody;

  /// No description provided for @reportNetLabel.
  ///
  /// In en, this message translates to:
  /// **'Net (income − spending)'**
  String get reportNetLabel;

  /// No description provided for @reportTotalSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get reportTotalSpent;

  /// No description provided for @reportKeptPercent.
  ///
  /// In en, this message translates to:
  /// **'You kept {percent}% of your income'**
  String reportKeptPercent(int percent);

  /// No description provided for @reportOverspentPercent.
  ///
  /// In en, this message translates to:
  /// **'You spent {percent}% more than you earned'**
  String reportOverspentPercent(int percent);

  /// No description provided for @reportDailyAverageValue.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent a day on average'**
  String reportDailyAverageValue(String amount);

  /// No description provided for @reportSpendingUp.
  ///
  /// In en, this message translates to:
  /// **'Spending up {percent}% on the previous period'**
  String reportSpendingUp(int percent);

  /// No description provided for @reportSpendingDown.
  ///
  /// In en, this message translates to:
  /// **'Spending down {percent}% on the previous period'**
  String reportSpendingDown(int percent);

  /// No description provided for @reportSpendingSame.
  ///
  /// In en, this message translates to:
  /// **'Spending the same as the previous period'**
  String get reportSpendingSame;

  /// No description provided for @reportLargestExpense.
  ///
  /// In en, this message translates to:
  /// **'Largest expense: {amount} on {category}'**
  String reportLargestExpense(String amount, String category);

  /// No description provided for @reportIncomeVsExpense.
  ///
  /// In en, this message translates to:
  /// **'Income vs spending'**
  String get reportIncomeVsExpense;

  /// No description provided for @reportCashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get reportCashFlow;

  /// No description provided for @reportCashFlowHint.
  ///
  /// In en, this message translates to:
  /// **'Running total of income minus spending'**
  String get reportCashFlowHint;

  /// No description provided for @reportByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get reportByCategory;

  /// No description provided for @reportNoSpending.
  ///
  /// In en, this message translates to:
  /// **'No spending in this period'**
  String get reportNoSpending;

  /// No description provided for @reportNoIncome.
  ///
  /// In en, this message translates to:
  /// **'No income in this period'**
  String get reportNoIncome;

  /// No description provided for @reportTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get reportTransactions;

  /// No description provided for @reportShareOfSpending.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of your spending in this period'**
  String reportShareOfSpending(int percent);

  /// No description provided for @reportShareOfIncome.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of your income in this period'**
  String reportShareOfIncome(int percent);

  /// No description provided for @reportCountAverage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction, {average}} other{{count} transactions, {average} each on average}}'**
  String reportCountAverage(int count, String average);

  /// No description provided for @reportChangeUp.
  ///
  /// In en, this message translates to:
  /// **'Up {percent}% on the previous period'**
  String reportChangeUp(int percent);

  /// No description provided for @reportChangeDown.
  ///
  /// In en, this message translates to:
  /// **'Down {percent}% on the previous period'**
  String reportChangeDown(int percent);

  /// No description provided for @reportChangeSame.
  ///
  /// In en, this message translates to:
  /// **'The same as the previous period'**
  String get reportChangeSame;

  /// No description provided for @reportIncomeByCategory.
  ///
  /// In en, this message translates to:
  /// **'Income by category'**
  String get reportIncomeByCategory;

  /// No description provided for @reportByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get reportByDay;

  /// No description provided for @reportByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get reportByMonth;

  /// No description provided for @reportMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get reportMonth;

  /// No description provided for @reportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get reportShare;

  /// No description provided for @reportTransactionsCount.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get reportTransactionsCount;

  /// No description provided for @reportSavingsRate.
  ///
  /// In en, this message translates to:
  /// **'Income kept'**
  String get reportSavingsRate;

  /// No description provided for @reportDailyAverage.
  ///
  /// In en, this message translates to:
  /// **'Average spending a day'**
  String get reportDailyAverage;

  /// No description provided for @reportPreviousSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending in the previous period'**
  String get reportPreviousSpending;

  /// No description provided for @reportSpendingChange.
  ///
  /// In en, this message translates to:
  /// **'Change in spending'**
  String get reportSpendingChange;

  /// No description provided for @reportNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions.'**
  String get reportNoTransactions;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportSummary.
  ///
  /// In en, this message translates to:
  /// **'{period} · {count, plural, =1{1 transaction} other{{count} transactions}}'**
  String exportSummary(String period, int count);

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF report'**
  String get exportPdf;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV'**
  String get exportCsv;

  /// No description provided for @exportPdfHint.
  ///
  /// In en, this message translates to:
  /// **'A printable summary with categories, totals and every transaction.'**
  String get exportPdfHint;

  /// No description provided for @exportCsvHint.
  ///
  /// In en, this message translates to:
  /// **'Every transaction, for Excel, Google Sheets or Numbers.'**
  String get exportCsvHint;

  /// No description provided for @exportSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get exportSave;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved'**
  String get exportSaved;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the file. Please try again.'**
  String get exportFailed;

  /// No description provided for @exportColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get exportColDate;

  /// No description provided for @exportColTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get exportColTime;

  /// No description provided for @exportColType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get exportColType;

  /// No description provided for @exportColCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get exportColCategory;

  /// No description provided for @exportColWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get exportColWallet;

  /// No description provided for @exportColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get exportColAmount;

  /// No description provided for @exportColCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get exportColCurrency;

  /// No description provided for @exportColNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get exportColNote;

  /// No description provided for @pdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial report'**
  String get pdfTitle;

  /// No description provided for @pdfAmountsIn.
  ///
  /// In en, this message translates to:
  /// **'Amounts in {code}'**
  String pdfAmountsIn(String code);

  /// No description provided for @pdfGenerated.
  ///
  /// In en, this message translates to:
  /// **'Created with MyBudgetly on {date}'**
  String pdfGenerated(String date);

  /// No description provided for @pdfPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {pages}'**
  String pdfPage(int page, int pages);

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get searchAllCategories;

  /// No description provided for @searchAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get searchAnyTime;

  /// No description provided for @searchIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Search your transactions'**
  String get searchIntroTitle;

  /// No description provided for @searchIntroBody.
  ///
  /// In en, this message translates to:
  /// **'Type a note, category, wallet or exact amount, or use the filters above.'**
  String get searchIntroBody;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try other words or fewer filters.'**
  String get searchNoResultsBody;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String searchResultCount(int count);

  /// No description provided for @searchLimited.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {count}. Add a filter to narrow the results.'**
  String searchLimited(int count);

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @receiptsLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptsLabel;

  /// No description provided for @receiptScan.
  ///
  /// In en, this message translates to:
  /// **'Scan receipt'**
  String get receiptScan;

  /// No description provided for @receiptTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get receiptTakePhoto;

  /// No description provided for @receiptChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get receiptChoosePhoto;

  /// No description provided for @receiptReading.
  ///
  /// In en, this message translates to:
  /// **'Reading…'**
  String get receiptReading;

  /// No description provided for @receiptOpen.
  ///
  /// In en, this message translates to:
  /// **'Open receipt'**
  String get receiptOpen;

  /// No description provided for @receiptRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove receipt'**
  String get receiptRemove;

  /// No description provided for @receiptLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} receipts per transaction'**
  String receiptLimit(int count);

  /// No description provided for @receiptPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Photos and the text read from them stay on this phone.'**
  String get receiptPrivacyNote;

  /// No description provided for @receiptPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera or photos. Please try again.'**
  String get receiptPickFailed;

  /// No description provided for @receiptNotRead.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this receipt. The photo is attached; enter the details yourself.'**
  String get receiptNotRead;

  /// No description provided for @receiptFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Found on the receipt'**
  String get receiptFoundTitle;

  /// No description provided for @receiptFoundBody.
  ///
  /// In en, this message translates to:
  /// **'Check these before using them. Untick anything that is wrong.'**
  String get receiptFoundBody;

  /// No description provided for @receiptMerchantAsNote.
  ///
  /// In en, this message translates to:
  /// **'Shop (as the note)'**
  String get receiptMerchantAsNote;

  /// No description provided for @receiptSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get receiptSkip;

  /// No description provided for @receiptUse.
  ///
  /// In en, this message translates to:
  /// **'Use selected'**
  String get receiptUse;

  /// No description provided for @receiptViewerTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptViewerTitle;

  /// No description provided for @receiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt attached'**
  String get receiptAttached;

  /// No description provided for @receiptStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt photos'**
  String get receiptStorageTitle;

  /// No description provided for @receiptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No receipts} =1{1 receipt} other{{count} receipts}}'**
  String receiptCount(int count);

  /// No description provided for @receiptOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest from {date}'**
  String receiptOldest(String date);

  /// No description provided for @receiptDeleteOlder.
  ///
  /// In en, this message translates to:
  /// **'Delete older receipts'**
  String get receiptDeleteOlder;

  /// No description provided for @receiptDeleteOlderHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps the transactions; removes only the photos'**
  String get receiptDeleteOlderHint;

  /// No description provided for @receiptDeleteOlderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete receipts of transactions older than'**
  String get receiptDeleteOlderTitle;

  /// No description provided for @receiptOlderMonths.
  ///
  /// In en, this message translates to:
  /// **'{count} months'**
  String receiptOlderMonths(int count);

  /// No description provided for @receiptOlderYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String receiptOlderYears(int count);

  /// No description provided for @receiptDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all receipt photos'**
  String get receiptDeleteAll;

  /// No description provided for @receiptDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all receipt photos?'**
  String get receiptDeleteAllTitle;

  /// No description provided for @receiptDeleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'Your transactions stay. The photos cannot be recovered.'**
  String get receiptDeleteAllBody;

  /// No description provided for @receiptsDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No receipts to delete} =1{1 receipt deleted} other{{count} receipts deleted}}'**
  String receiptsDeleted(int count);

  /// No description provided for @receiptStorageNote.
  ///
  /// In en, this message translates to:
  /// **'Receipt photos are kept in MyBudgetly\'s private storage on this phone. They are not in your gallery, not backed up to the cloud and never uploaded. Text is read on the phone.'**
  String get receiptStorageNote;

  /// No description provided for @securityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securityTitle;

  /// No description provided for @securityLockOn.
  ///
  /// In en, this message translates to:
  /// **'App lock is on'**
  String get securityLockOn;

  /// No description provided for @securityLockOff.
  ///
  /// In en, this message translates to:
  /// **'App lock is off'**
  String get securityLockOff;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @appLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for your PIN when MyBudgetly opens'**
  String get appLockSubtitle;

  /// No description provided for @appLockTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'App lock turned on'**
  String get appLockTurnedOn;

  /// No description provided for @appLockTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'App lock turned off'**
  String get appLockTurnedOff;

  /// No description provided for @changePin.
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get changePin;

  /// No description provided for @pinChanged.
  ///
  /// In en, this message translates to:
  /// **'PIN changed'**
  String get pinChanged;

  /// No description provided for @unlockWithFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint or face'**
  String get unlockWithFingerprint;

  /// No description provided for @unlockWithFingerprintSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your PIN still works too'**
  String get unlockWithFingerprintSubtitle;

  /// No description provided for @lockAfter.
  ///
  /// In en, this message translates to:
  /// **'Lock after leaving the app'**
  String get lockAfter;

  /// No description provided for @autoLockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get autoLockImmediately;

  /// No description provided for @autoLock30s.
  ///
  /// In en, this message translates to:
  /// **'After 30 seconds'**
  String get autoLock30s;

  /// No description provided for @autoLock1m.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get autoLock1m;

  /// No description provided for @autoLock5m.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes'**
  String get autoLock5m;

  /// No description provided for @sectionPrivacyScreen.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get sectionPrivacyScreen;

  /// No description provided for @hideBalances.
  ///
  /// In en, this message translates to:
  /// **'Hide balances'**
  String get hideBalances;

  /// No description provided for @hideBalancesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Balances on Home and Wallets show as dots until you tap the eye'**
  String get hideBalancesSubtitle;

  /// No description provided for @showBalances.
  ///
  /// In en, this message translates to:
  /// **'Show balances'**
  String get showBalances;

  /// No description provided for @blockScreenshots.
  ///
  /// In en, this message translates to:
  /// **'Block screenshots'**
  String get blockScreenshots;

  /// No description provided for @blockScreenshotsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No screenshots, screen recording or previews in recent apps'**
  String get blockScreenshotsSubtitle;

  /// No description provided for @sectionEncryption.
  ///
  /// In en, this message translates to:
  /// **'Encryption'**
  String get sectionEncryption;

  /// No description provided for @encryptionOn.
  ///
  /// In en, this message translates to:
  /// **'Your data is encrypted on this phone'**
  String get encryptionOn;

  /// No description provided for @encryptionOnBody.
  ///
  /// In en, this message translates to:
  /// **'AES-256 (SQLCipher). The key is kept in Android\'s secure key storage and never leaves this phone.'**
  String get encryptionOnBody;

  /// No description provided for @encryptionOff.
  ///
  /// In en, this message translates to:
  /// **'Encryption is not available on this phone'**
  String get encryptionOff;

  /// No description provided for @encryptionOffBody.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s secure key storage could not be used, so your data is stored unencrypted. Turn on the app lock and keep backups.'**
  String get encryptionOffBody;

  /// No description provided for @fingerprintReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock MyBudgetly'**
  String get fingerprintReason;

  /// No description provided for @fingerprintConfirmReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm your fingerprint or face to use it for MyBudgetly'**
  String get fingerprintConfirmReason;

  /// No description provided for @fingerprintUsePin.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get fingerprintUsePin;

  /// No description provided for @fingerprintNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint or face not confirmed'**
  String get fingerprintNotConfirmed;

  /// No description provided for @pinCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a 6-digit PIN'**
  String get pinCreateTitle;

  /// No description provided for @pinConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pinConfirmTitle;

  /// No description provided for @pinCurrentTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your current PIN'**
  String get pinCurrentTitle;

  /// No description provided for @pinNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a new 6-digit PIN'**
  String get pinNewTitle;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs did not match. Try again.'**
  String get pinMismatch;

  /// No description provided for @pinTooSimple.
  ///
  /// In en, this message translates to:
  /// **'Too easy to guess. Choose another PIN.'**
  String get pinTooSimple;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get pinWrong;

  /// No description provided for @pinWait.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in {time}.'**
  String pinWait(String time);

  /// No description provided for @pinHint.
  ///
  /// In en, this message translates to:
  /// **'You will need this PIN to open MyBudgetly. It cannot be recovered if you forget it.'**
  String get pinHint;

  /// No description provided for @pinDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pinDelete;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get lockTitle;

  /// No description provided for @lockForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get lockForgot;

  /// No description provided for @lockUseFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face'**
  String get lockUseFingerprint;

  /// No description provided for @forgotPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get forgotPinTitle;

  /// No description provided for @forgotPinBody.
  ///
  /// In en, this message translates to:
  /// **'Your PIN cannot be recovered. The only way back in is to erase all MyBudgetly data on this phone. If you have a backup, you can restore it afterwards.'**
  String get forgotPinBody;

  /// No description provided for @forgotPinErase.
  ///
  /// In en, this message translates to:
  /// **'Erase all data'**
  String get forgotPinErase;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get backupTitle;

  /// No description provided for @backupIntro.
  ///
  /// In en, this message translates to:
  /// **'A backup is one file with all your MyBudgetly data, locked with a password you choose. Keep it somewhere safe, such as your computer or Google Drive.'**
  String get backupIntro;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String backupLast(String date);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get backupNever;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get backupRestore;

  /// No description provided for @backupDriveNote.
  ///
  /// In en, this message translates to:
  /// **'MyBudgetly never uploads anything itself. To keep a backup in Google Drive, choose Drive in the save screen or share the file to Drive.'**
  String get backupDriveNote;

  /// No description provided for @backupPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect your backup'**
  String get backupPasswordTitle;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get backupPassword;

  /// No description provided for @backupPasswordAgain.
  ///
  /// In en, this message translates to:
  /// **'Enter the password again'**
  String get backupPasswordAgain;

  /// No description provided for @backupPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get backupPasswordShort;

  /// No description provided for @backupPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get backupPasswordMismatch;

  /// No description provided for @backupPasswordWarning.
  ///
  /// In en, this message translates to:
  /// **'If you forget this password, the backup cannot be opened. Nobody, including MyBudgetly, can recover it.'**
  String get backupPasswordWarning;

  /// No description provided for @backupShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get backupShowPassword;

  /// No description provided for @backupIncludeReceipts.
  ///
  /// In en, this message translates to:
  /// **'Include receipt photos'**
  String get backupIncludeReceipts;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save backup'**
  String get backupSave;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share backup'**
  String get backupShare;

  /// No description provided for @backupCreating.
  ///
  /// In en, this message translates to:
  /// **'Encrypting your backup…'**
  String get backupCreating;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not make the backup. Please try again.'**
  String get backupFailed;

  /// No description provided for @restoreNotBackup.
  ///
  /// In en, this message translates to:
  /// **'This is not a MyBudgetly backup file'**
  String get restoreNotBackup;

  /// No description provided for @restorePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the backup password'**
  String get restorePasswordTitle;

  /// No description provided for @restoreOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get restoreOpen;

  /// No description provided for @restoreWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password, or the file is damaged'**
  String get restoreWrongPassword;

  /// No description provided for @restoreTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer MyBudgetly. Update the app first.'**
  String get restoreTooNew;

  /// No description provided for @restoreReading.
  ///
  /// In en, this message translates to:
  /// **'Opening the backup…'**
  String get restoreReading;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreMadeOn.
  ///
  /// In en, this message translates to:
  /// **'Made on {date}'**
  String restoreMadeOn(String date);

  /// No description provided for @restoreTransactions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No transactions} =1{1 transaction} other{{count} transactions}}'**
  String restoreTransactions(int count);

  /// No description provided for @restoreWarning.
  ///
  /// In en, this message translates to:
  /// **'Everything in MyBudgetly on this phone will be replaced by this backup. Your app lock stays as it is.'**
  String get restoreWarning;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace and restore'**
  String get restoreConfirm;

  /// No description provided for @restoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoring;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get restoreDone;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore this backup. Nothing was changed.'**
  String get restoreFailed;

  /// No description provided for @dbErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'MyBudgetly can\'t open your data'**
  String get dbErrorTitle;

  /// No description provided for @dbErrorKeyBody.
  ///
  /// In en, this message translates to:
  /// **'The key that protects your data on this phone is no longer available, so your data cannot be read. This can happen after some security changes on the phone.'**
  String get dbErrorKeyBody;

  /// No description provided for @dbErrorOtherBody.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while opening your data. Try again; if it keeps happening, restart the phone.'**
  String get dbErrorOtherBody;

  /// No description provided for @dbErrorHint.
  ///
  /// In en, this message translates to:
  /// **'If you have a backup, you can erase and start again, then restore it in Settings → Backup & restore.'**
  String get dbErrorHint;

  /// No description provided for @dbErrorRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get dbErrorRetry;

  /// No description provided for @dbErrorErase.
  ///
  /// In en, this message translates to:
  /// **'Erase and start again'**
  String get dbErrorErase;

  /// No description provided for @adLabel.
  ///
  /// In en, this message translates to:
  /// **'Ad'**
  String get adLabel;

  /// No description provided for @premiumTitle.
  ///
  /// In en, this message translates to:
  /// **'MyBudgetly Premium'**
  String get premiumTitle;

  /// No description provided for @premiumBadge.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premiumBadge;

  /// No description provided for @premiumTagline.
  ///
  /// In en, this message translates to:
  /// **'Pay once, use forever'**
  String get premiumTagline;

  /// No description provided for @premiumIntro.
  ///
  /// In en, this message translates to:
  /// **'One payment unlocks everything below, for good. No subscription and nothing to renew.'**
  String get premiumIntro;

  /// No description provided for @premiumNoAds.
  ///
  /// In en, this message translates to:
  /// **'No ads'**
  String get premiumNoAds;

  /// No description provided for @premiumNoAdsBody.
  ///
  /// In en, this message translates to:
  /// **'Ads are removed everywhere in the app.'**
  String get premiumNoAdsBody;

  /// No description provided for @premiumScans.
  ///
  /// In en, this message translates to:
  /// **'Unlimited receipt scans'**
  String get premiumScans;

  /// No description provided for @premiumScansBody.
  ///
  /// In en, this message translates to:
  /// **'Free users get {count} scans a month.'**
  String premiumScansBody(int count);

  /// No description provided for @premiumPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF reports'**
  String get premiumPdf;

  /// No description provided for @premiumPdfBody.
  ///
  /// In en, this message translates to:
  /// **'Professional PDF reports to share, print or keep. CSV export stays free.'**
  String get premiumPdfBody;

  /// No description provided for @premiumPlanner.
  ///
  /// In en, this message translates to:
  /// **'Debt payoff planner'**
  String get premiumPlanner;

  /// No description provided for @premiumPlannerBody.
  ///
  /// In en, this message translates to:
  /// **'Snowball and avalanche plans with your debt-free date.'**
  String get premiumPlannerBody;

  /// No description provided for @premiumFreeNote.
  ///
  /// In en, this message translates to:
  /// **'Free forever: budgets, wallets, bills, debts, savings goals, ASB / Tabung Haji / EPF, reports, CSV export, app lock, encryption and backup.'**
  String get premiumFreeNote;

  /// No description provided for @premiumBuy.
  ///
  /// In en, this message translates to:
  /// **'Get Premium · {price}'**
  String premiumBuy(String price);

  /// No description provided for @premiumOneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time payment through Google Play. Also restores on a new phone with the same Google account.'**
  String get premiumOneTime;

  /// No description provided for @premiumRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchase'**
  String get premiumRestore;

  /// No description provided for @premiumOwnedTitle.
  ///
  /// In en, this message translates to:
  /// **'You have Premium'**
  String get premiumOwnedTitle;

  /// No description provided for @premiumOwnedBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting MyBudgetly. Every Premium feature is yours, for good.'**
  String get premiumOwnedBody;

  /// No description provided for @premiumStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google Play is not available right now. Check your connection and try again.'**
  String get premiumStoreUnavailable;

  /// No description provided for @premiumPending.
  ///
  /// In en, this message translates to:
  /// **'Your payment is pending. Premium unlocks as soon as Google Play confirms it.'**
  String get premiumPending;

  /// No description provided for @premiumThanks.
  ///
  /// In en, this message translates to:
  /// **'Premium unlocked. Thank you!'**
  String get premiumThanks;

  /// No description provided for @premiumFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase did not go through.'**
  String get premiumFailed;

  /// No description provided for @premiumRestored.
  ///
  /// In en, this message translates to:
  /// **'Premium restored'**
  String get premiumRestored;

  /// No description provided for @premiumNotFound.
  ///
  /// In en, this message translates to:
  /// **'No Premium purchase was found for this Google account.'**
  String get premiumNotFound;

  /// No description provided for @premiumTileFree.
  ///
  /// In en, this message translates to:
  /// **'No ads, unlimited scans, PDF reports'**
  String get premiumTileFree;

  /// No description provided for @premiumTileOwned.
  ///
  /// In en, this message translates to:
  /// **'Lifetime · thank you!'**
  String get premiumTileOwned;

  /// No description provided for @getPremium.
  ///
  /// In en, this message translates to:
  /// **'Get Premium'**
  String get getPremium;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @adPrivacyChoices.
  ///
  /// In en, this message translates to:
  /// **'Ad privacy choices'**
  String get adPrivacyChoices;

  /// No description provided for @adPrivacyChoicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Change how Google may use your data for ads'**
  String get adPrivacyChoicesSubtitle;

  /// No description provided for @adUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No ad is available right now. Check your connection and try again.'**
  String get adUnavailable;

  /// No description provided for @adNotFinished.
  ///
  /// In en, this message translates to:
  /// **'The ad was closed early, so nothing was unlocked.'**
  String get adNotFinished;

  /// No description provided for @scansLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} of {total} free scans left this month'**
  String scansLeft(int left, int total);

  /// No description provided for @scanLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'No free scans left this month'**
  String get scanLimitTitle;

  /// No description provided for @scanLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Your photo is attached. Watch a short ad to scan it, or get Premium for unlimited scans. You can also type the amount yourself.'**
  String get scanLimitBody;

  /// No description provided for @watchAdForScans.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad · {count} more scans'**
  String watchAdForScans(int count);

  /// No description provided for @scansAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} scans added for this month'**
  String scansAdded(int count);

  /// No description provided for @receiptNotScanned.
  ///
  /// In en, this message translates to:
  /// **'Photo attached without scanning'**
  String get receiptNotScanned;

  /// No description provided for @pdfLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'PDF reports are Premium'**
  String get pdfLockedTitle;

  /// No description provided for @pdfLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Get Premium for unlimited PDF reports, or watch a short ad to export this one. CSV export is always free.'**
  String get pdfLockedBody;

  /// No description provided for @watchAdForPdf.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad · export this PDF'**
  String get watchAdForPdf;

  /// No description provided for @plannerLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'The debt freedom planner is Premium'**
  String get plannerLockedTitle;

  /// No description provided for @plannerLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Get a monthly recommendation, compare snowball, avalanche and your own order, see interest savings, milestones, what-if results and a repayment calendar. Tracking debts, recording payments and due-date reminders stay free.'**
  String get plannerLockedBody;

  /// No description provided for @debtKindBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business debt'**
  String get debtKindBusiness;

  /// No description provided for @debtReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Debt payment reminder'**
  String get debtReminderTitle;

  /// No description provided for @debtDueBody.
  ///
  /// In en, this message translates to:
  /// **'Payment due {days, plural, =0{today} =1{tomorrow} other{in {days} days}}. Record it in MyBudgetly once paid.'**
  String debtDueBody(int days);

  /// No description provided for @debtOverdueBody.
  ///
  /// In en, this message translates to:
  /// **'A payment looks overdue. Record it if you have already paid.'**
  String get debtOverdueBody;

  /// No description provided for @debtWeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly debt check-in'**
  String get debtWeeklyTitle;

  /// No description provided for @debtWeeklyBody.
  ///
  /// In en, this message translates to:
  /// **'See your progress and what is due this week.'**
  String get debtWeeklyBody;

  /// No description provided for @debtMonthlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your repayment plan for this month'**
  String get debtMonthlyTitle;

  /// No description provided for @debtMonthlyBody.
  ///
  /// In en, this message translates to:
  /// **'Open MyBudgetly to see this month\'s recommendation.'**
  String get debtMonthlyBody;

  /// No description provided for @debtSalaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Payday'**
  String get debtSalaryTitle;

  /// No description provided for @debtSalaryBody.
  ///
  /// In en, this message translates to:
  /// **'Set aside this month\'s debt payments first.'**
  String get debtSalaryBody;

  /// No description provided for @debtTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'New focus debt'**
  String get debtTargetTitle;

  /// No description provided for @debtTargetBody.
  ///
  /// In en, this message translates to:
  /// **'Your plan has moved on to the next debt. Open MyBudgetly to see it.'**
  String get debtTargetBody;

  /// No description provided for @debtTargetBodyNamed.
  ///
  /// In en, this message translates to:
  /// **'Next up: {name}.'**
  String debtTargetBodyNamed(String name);

  /// No description provided for @debtSettledTitle.
  ///
  /// In en, this message translates to:
  /// **'Debt settled! 🎉'**
  String get debtSettledTitle;

  /// No description provided for @debtSettledBody.
  ///
  /// In en, this message translates to:
  /// **'One of your debts is fully paid. Well done!'**
  String get debtSettledBody;

  /// No description provided for @debtSettledBodyNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} is fully paid. Well done!'**
  String debtSettledBodyNamed(String name);

  /// No description provided for @frequencyMonthlyDebt.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get frequencyMonthlyDebt;

  /// No description provided for @frequencyFortnightly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get frequencyFortnightly;

  /// No description provided for @frequencyWeeklyDebt.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get frequencyWeeklyDebt;

  /// No description provided for @frequencyQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Every 3 months'**
  String get frequencyQuarterly;

  /// No description provided for @frequencyYearlyDebt.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get frequencyYearlyDebt;

  /// No description provided for @debtFrequencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment frequency'**
  String get debtFrequencyLabel;

  /// No description provided for @debtFirstDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Next payment due'**
  String get debtFirstDueLabel;

  /// No description provided for @debtTypeLabelLabel.
  ///
  /// In en, this message translates to:
  /// **'Type of debt'**
  String get debtTypeLabelLabel;

  /// No description provided for @debtTypeLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Tax instalment'**
  String get debtTypeLabelHint;

  /// No description provided for @debtCreditorLabel.
  ///
  /// In en, this message translates to:
  /// **'Creditor (optional)'**
  String get debtCreditorLabel;

  /// No description provided for @debtCreditorHint.
  ///
  /// In en, this message translates to:
  /// **'Bank, lender or person'**
  String get debtCreditorHint;

  /// No description provided for @debtOriginalLabel.
  ///
  /// In en, this message translates to:
  /// **'Original amount (optional)'**
  String get debtOriginalLabel;

  /// No description provided for @debtOriginalHelp.
  ///
  /// In en, this message translates to:
  /// **'What you first borrowed, if more than you owe now. Used for progress.'**
  String get debtOriginalHelp;

  /// No description provided for @debtOriginalTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Must be at least the amount owed now'**
  String get debtOriginalTooSmall;

  /// No description provided for @debtExtraAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow extra payments'**
  String get debtExtraAllowedTitle;

  /// No description provided for @debtExtraAllowedHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn off for loans with early settlement penalties. The planner then pays only the minimum.'**
  String get debtExtraAllowedHelp;

  /// No description provided for @debtNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get debtNoteLabel;

  /// No description provided for @debtStateActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get debtStateActive;

  /// No description provided for @debtStateDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get debtStateDueToday;

  /// No description provided for @debtStateOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get debtStateOverdue;

  /// No description provided for @debtStateArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get debtStateArchived;

  /// No description provided for @debtArchived.
  ///
  /// In en, this message translates to:
  /// **'Debt archived'**
  String get debtArchived;

  /// No description provided for @debtRestored.
  ///
  /// In en, this message translates to:
  /// **'Debt restored'**
  String get debtRestored;

  /// No description provided for @debtArchivedBanner.
  ///
  /// In en, this message translates to:
  /// **'This debt is archived'**
  String get debtArchivedBanner;

  /// No description provided for @debtArchivedBannerHelp.
  ///
  /// In en, this message translates to:
  /// **'It is left out of totals, plans and reminders. Its payments stay in your history.'**
  String get debtArchivedBannerHelp;

  /// No description provided for @remainingInstalments.
  ///
  /// In en, this message translates to:
  /// **'Payments left'**
  String get remainingInstalments;

  /// No description provided for @debtOverdueSince.
  ///
  /// In en, this message translates to:
  /// **'Payment overdue since {date}'**
  String debtOverdueSince(String date);

  /// No description provided for @debtOverdueAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} still due ({count, plural, =1{1 payment} other{{count} payments}})'**
  String debtOverdueAmount(String amount, int count);

  /// No description provided for @debtOverdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment missed} other{{count} payments missed}}'**
  String debtOverdueCount(int count);

  /// No description provided for @debtNextPayment.
  ///
  /// In en, this message translates to:
  /// **'Next payment'**
  String get debtNextPayment;

  /// No description provided for @debtReminderSettings.
  ///
  /// In en, this message translates to:
  /// **'Debt reminders'**
  String get debtReminderSettings;

  /// No description provided for @debtReminderSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose when you are reminded before and after due dates.'**
  String get debtReminderSettingsHelp;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore from archive'**
  String get unarchive;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @daysBeforeChoice.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day before} other{{days} days before}}'**
  String daysBeforeChoice(int days);

  /// No description provided for @debtReminderPremiumNote.
  ///
  /// In en, this message translates to:
  /// **'Included with Premium.'**
  String get debtReminderPremiumNote;

  /// No description provided for @debtRemindersAllOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders are turned off for the whole app.'**
  String get debtRemindersAllOff;

  /// No description provided for @debtRemindersDueHeader.
  ///
  /// In en, this message translates to:
  /// **'Due dates'**
  String get debtRemindersDueHeader;

  /// No description provided for @debtRemindersBefore.
  ///
  /// In en, this message translates to:
  /// **'Remind me before a payment is due'**
  String get debtRemindersBefore;

  /// No description provided for @debtRemindersOnDueDay.
  ///
  /// In en, this message translates to:
  /// **'On the due date'**
  String get debtRemindersOnDueDay;

  /// No description provided for @debtRemindersOverdue.
  ///
  /// In en, this message translates to:
  /// **'If a payment is missed'**
  String get debtRemindersOverdue;

  /// No description provided for @debtRemindersOverdueHelp.
  ///
  /// In en, this message translates to:
  /// **'1, 3 and 7 days after a due date, until a payment is recorded.'**
  String get debtRemindersOverdueHelp;

  /// No description provided for @debtRemindersProgressHeader.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get debtRemindersProgressHeader;

  /// No description provided for @debtRemindersWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly progress summary'**
  String get debtRemindersWeekly;

  /// No description provided for @debtRemindersWeeklyHelp.
  ///
  /// In en, this message translates to:
  /// **'A weekly nudge to check how far you have come.'**
  String get debtRemindersWeeklyHelp;

  /// No description provided for @debtRemindersWeekday.
  ///
  /// In en, this message translates to:
  /// **'Day of the week'**
  String get debtRemindersWeekday;

  /// No description provided for @debtRemindersMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly repayment plan'**
  String get debtRemindersMonthly;

  /// No description provided for @debtRemindersMonthlyHelp.
  ///
  /// In en, this message translates to:
  /// **'On the 1st: your recommendation for the month is ready.'**
  String get debtRemindersMonthlyHelp;

  /// No description provided for @debtRemindersTarget.
  ///
  /// In en, this message translates to:
  /// **'New target debt'**
  String get debtRemindersTarget;

  /// No description provided for @debtRemindersTargetHelp.
  ///
  /// In en, this message translates to:
  /// **'When your strategy moves on to the next debt.'**
  String get debtRemindersTargetHelp;

  /// No description provided for @debtRemindersSettled.
  ///
  /// In en, this message translates to:
  /// **'Settlement celebration'**
  String get debtRemindersSettled;

  /// No description provided for @debtRemindersSettledHelp.
  ///
  /// In en, this message translates to:
  /// **'When a debt is fully paid.'**
  String get debtRemindersSettledHelp;

  /// No description provided for @debtRemindersSalaryHeader.
  ///
  /// In en, this message translates to:
  /// **'Salary day'**
  String get debtRemindersSalaryHeader;

  /// No description provided for @debtRemindersSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary-day reminder'**
  String get debtRemindersSalary;

  /// No description provided for @debtRemindersSalaryHelp.
  ///
  /// In en, this message translates to:
  /// **'A reminder to set aside your debt payments when you are paid.'**
  String get debtRemindersSalaryHelp;

  /// No description provided for @debtRemindersSalaryDay.
  ///
  /// In en, this message translates to:
  /// **'Salary arrives on'**
  String get debtRemindersSalaryDay;

  /// No description provided for @debtRemindersTimeHeader.
  ///
  /// In en, this message translates to:
  /// **'Time and privacy'**
  String get debtRemindersTimeHeader;

  /// No description provided for @debtRemindersHour.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get debtRemindersHour;

  /// No description provided for @debtRemindersShowNames.
  ///
  /// In en, this message translates to:
  /// **'Show debt names in notifications'**
  String get debtRemindersShowNames;

  /// No description provided for @debtRemindersShowNamesHelp.
  ///
  /// In en, this message translates to:
  /// **'Off by default, because notifications can appear on the lock screen. Amounts are never shown.'**
  String get debtRemindersShowNamesHelp;

  /// No description provided for @debtRemindersFooter.
  ///
  /// In en, this message translates to:
  /// **'Reminders stop for settled and archived debts. MyBudgetly never pays anything for you: record each payment yourself after paying.'**
  String get debtRemindersFooter;

  /// No description provided for @debtsOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue payments'**
  String get debtsOverdue;

  /// No description provided for @debtsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Due in the next {days} days'**
  String debtsUpcoming(int days);

  /// No description provided for @debtsArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived ({count})'**
  String debtsArchived(int count);

  /// No description provided for @recordDebtPaymentShort.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recordDebtPaymentShort;

  /// No description provided for @debtProgressLine.
  ///
  /// In en, this message translates to:
  /// **'{percent}% repaid · {paid} of {original}'**
  String debtProgressLine(int percent, String paid, String original);

  /// No description provided for @debtFreeByEstimate.
  ///
  /// In en, this message translates to:
  /// **'Debt-free by {month} (estimate)'**
  String debtFreeByEstimate(String month);

  /// No description provided for @debtFreedomPlanner.
  ///
  /// In en, this message translates to:
  /// **'Debt freedom planner'**
  String get debtFreedomPlanner;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get moveDown;

  /// No description provided for @strategyManual.
  ///
  /// In en, this message translates to:
  /// **'My order'**
  String get strategyManual;

  /// No description provided for @strategyManualHelp.
  ///
  /// In en, this message translates to:
  /// **'Your own order. Move the debts below to choose which one gets extra money first.'**
  String get strategyManualHelp;

  /// No description provided for @strategySnowballNote.
  ///
  /// In en, this message translates to:
  /// **'The debt snowball was popularised by Dave Ramsey. MyBudgetly is not affiliated with or endorsed by him.'**
  String get strategySnowballNote;

  /// No description provided for @plannerStrategyTitle.
  ///
  /// In en, this message translates to:
  /// **'Strategy'**
  String get plannerStrategyTitle;

  /// No description provided for @plannerOrderManualHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag, or use the arrows. Saved straight away.'**
  String get plannerOrderManualHelp;

  /// No description provided for @plannerExtraAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Extra payments'**
  String get plannerExtraAllowedTitle;

  /// No description provided for @plannerExtraAllowedHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn off a debt that charges a penalty for paying early. It keeps getting its minimum.'**
  String get plannerExtraAllowedHelp;

  /// No description provided for @extraAllowedOn.
  ///
  /// In en, this message translates to:
  /// **'Can get extra money'**
  String get extraAllowedOn;

  /// No description provided for @extraAllowedOff.
  ///
  /// In en, this message translates to:
  /// **'Minimum only'**
  String get extraAllowedOff;

  /// No description provided for @comparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare strategies'**
  String get comparisonTitle;

  /// No description provided for @comparisonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'With {amount} extra each month'**
  String comparisonSubtitle(String amount);

  /// No description provided for @comparisonLine.
  ///
  /// In en, this message translates to:
  /// **'Debt-free {month} · interest {amount}'**
  String comparisonLine(String month, String amount);

  /// No description provided for @comparisonLeastInterest.
  ///
  /// In en, this message translates to:
  /// **'Least interest'**
  String get comparisonLeastInterest;

  /// No description provided for @comparisonMinimumOnly.
  ///
  /// In en, this message translates to:
  /// **'Minimum payments only'**
  String get comparisonMinimumOnly;

  /// No description provided for @comparisonSame.
  ///
  /// In en, this message translates to:
  /// **'Snowball and avalanche cost the same interest for your debts.'**
  String get comparisonSame;

  /// No description provided for @comparisonSnowballCost.
  ///
  /// In en, this message translates to:
  /// **'Snowball costs about {amount} more interest than avalanche, in exchange for quicker wins.'**
  String comparisonSnowballCost(String amount);

  /// No description provided for @timelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Repayment timeline (estimate)'**
  String get timelineTitle;

  /// No description provided for @timelineYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get timelineYourPlan;

  /// No description provided for @timelineSemantics.
  ///
  /// In en, this message translates to:
  /// **'Chart: total owed falls from {amount} to zero by {month}'**
  String timelineSemantics(String amount, String month);

  /// No description provided for @milestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones (estimate)'**
  String get milestonesTitle;

  /// No description provided for @milestonePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% repaid'**
  String milestonePercent(int percent);

  /// No description provided for @milestoneDebtFree.
  ///
  /// In en, this message translates to:
  /// **'Debt-free'**
  String get milestoneDebtFree;

  /// No description provided for @whatIfTitle.
  ///
  /// In en, this message translates to:
  /// **'What if?'**
  String get whatIfTitle;

  /// No description provided for @whatIfQuestion.
  ///
  /// In en, this message translates to:
  /// **'What if you paid more each month?'**
  String get whatIfQuestion;

  /// No description provided for @whatIfResult.
  ///
  /// In en, this message translates to:
  /// **'With {amount} more each month: debt-free {month}, interest {interest}'**
  String whatIfResult(String amount, String month, String interest);

  /// No description provided for @whatIfSaves.
  ///
  /// In en, this message translates to:
  /// **'{time} sooner and {amount} less interest than your plan'**
  String whatIfSaves(String time, String amount);

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Repayment calendar'**
  String get calendarTitle;

  /// No description provided for @calendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'No due dates in the next three months. Add a due date to a debt to see it here.'**
  String get calendarEmpty;

  /// No description provided for @assumptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'How these estimates work'**
  String get assumptionsTitle;

  /// No description provided for @assumptionEstimates.
  ///
  /// In en, this message translates to:
  /// **'Dates and interest are estimates from what you entered, not figures from your lender.'**
  String get assumptionEstimates;

  /// No description provided for @assumptionInterest.
  ///
  /// In en, this message translates to:
  /// **'Interest rates stay as entered, and no new borrowing or fees are added.'**
  String get assumptionInterest;

  /// No description provided for @assumptionPayments.
  ///
  /// In en, this message translates to:
  /// **'Every payment is made in full and on time each month. Weekly and yearly payments are counted as their monthly equivalent.'**
  String get assumptionPayments;

  /// No description provided for @assumptionExcluded.
  ///
  /// In en, this message translates to:
  /// **'Debts set to minimum only never get extra money, and money lent to others is not included.'**
  String get assumptionExcluded;

  /// No description provided for @recommendationTitle.
  ///
  /// In en, this message translates to:
  /// **'This month\'s recommendation'**
  String get recommendationTitle;

  /// No description provided for @recommendationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From your saved plan ({strategy}) and your wallets'**
  String recommendationSubtitle(String strategy);

  /// No description provided for @recommendationShortfall.
  ///
  /// In en, this message translates to:
  /// **'Your wallets are {amount} short of the debt payments and bills due in the next {days} days. Pay at least the minimums first; no extra payment is suggested.'**
  String recommendationShortfall(String amount, int days);

  /// No description provided for @recommendationRequired.
  ///
  /// In en, this message translates to:
  /// **'Pay at least'**
  String get recommendationRequired;

  /// No description provided for @recommendationNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due in the next {days} days.'**
  String recommendationNothingDue(int days);

  /// No description provided for @recommendationExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra payment'**
  String get recommendationExtra;

  /// No description provided for @recommendationExtraDetail.
  ///
  /// In en, this message translates to:
  /// **'{amount} extra, after its minimum'**
  String recommendationExtraDetail(String amount);

  /// No description provided for @recommendationNoBudget.
  ///
  /// In en, this message translates to:
  /// **'Set an extra amount below to see where it should go.'**
  String get recommendationNoBudget;

  /// No description provided for @recommendationAllExcluded.
  ///
  /// In en, this message translates to:
  /// **'Every debt is set to minimum payments only.'**
  String get recommendationAllExcluded;

  /// No description provided for @recommendationShortNoExtra.
  ///
  /// In en, this message translates to:
  /// **'No extra this month: keep up the minimums first.'**
  String get recommendationShortNoExtra;

  /// No description provided for @recommendationNoRoom.
  ///
  /// In en, this message translates to:
  /// **'After the payments and bills due, nothing is left over for an extra payment.'**
  String get recommendationNoRoom;

  /// No description provided for @recommendationTarget.
  ///
  /// In en, this message translates to:
  /// **'Current target: {name}'**
  String recommendationTarget(String name);

  /// No description provided for @recommendationFunds.
  ///
  /// In en, this message translates to:
  /// **'In your wallets: {available} · Other bills in the next 30 days: {bills}'**
  String recommendationFunds(String available, String bills);

  /// No description provided for @recommendationNeverPays.
  ///
  /// In en, this message translates to:
  /// **'MyBudgetly never pays anything for you. Record a payment after you make it with your bank.'**
  String get recommendationNeverPays;

  /// No description provided for @debtRepaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'{amount} repaid so far'**
  String debtRepaidSoFar(String amount);

  /// No description provided for @repaidByMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Repaid by month'**
  String get repaidByMonthTitle;

  /// No description provided for @repaidByMonthEmpty.
  ///
  /// In en, this message translates to:
  /// **'No repayments recorded in the last six months.'**
  String get repaidByMonthEmpty;

  /// No description provided for @repaidByMonthTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} repaid in the last six months'**
  String repaidByMonthTotal(String amount);

  /// Country choice for users outside the listed countries
  ///
  /// In en, this message translates to:
  /// **'Global / other'**
  String get countryGlobal;

  /// No description provided for @countryMY.
  ///
  /// In en, this message translates to:
  /// **'Malaysia'**
  String get countryMY;

  /// No description provided for @countrySG.
  ///
  /// In en, this message translates to:
  /// **'Singapore'**
  String get countrySG;

  /// No description provided for @countryBN.
  ///
  /// In en, this message translates to:
  /// **'Brunei'**
  String get countryBN;

  /// No description provided for @countryID.
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get countryID;

  /// No description provided for @countryTH.
  ///
  /// In en, this message translates to:
  /// **'Thailand'**
  String get countryTH;

  /// No description provided for @countryPH.
  ///
  /// In en, this message translates to:
  /// **'Philippines'**
  String get countryPH;

  /// No description provided for @countryVN.
  ///
  /// In en, this message translates to:
  /// **'Vietnam'**
  String get countryVN;

  /// No description provided for @countryCN.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get countryCN;

  /// No description provided for @countryHK.
  ///
  /// In en, this message translates to:
  /// **'Hong Kong'**
  String get countryHK;

  /// No description provided for @countryTW.
  ///
  /// In en, this message translates to:
  /// **'Taiwan'**
  String get countryTW;

  /// No description provided for @countryJP.
  ///
  /// In en, this message translates to:
  /// **'Japan'**
  String get countryJP;

  /// No description provided for @countryKR.
  ///
  /// In en, this message translates to:
  /// **'South Korea'**
  String get countryKR;

  /// No description provided for @countryIN.
  ///
  /// In en, this message translates to:
  /// **'India'**
  String get countryIN;

  /// No description provided for @countryPK.
  ///
  /// In en, this message translates to:
  /// **'Pakistan'**
  String get countryPK;

  /// No description provided for @countryBD.
  ///
  /// In en, this message translates to:
  /// **'Bangladesh'**
  String get countryBD;

  /// No description provided for @countrySA.
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia'**
  String get countrySA;

  /// No description provided for @countryAE.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates'**
  String get countryAE;

  /// No description provided for @countryUS.
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get countryUS;

  /// No description provided for @countryGB.
  ///
  /// In en, this message translates to:
  /// **'United Kingdom'**
  String get countryGB;

  /// No description provided for @countryIE.
  ///
  /// In en, this message translates to:
  /// **'Ireland'**
  String get countryIE;

  /// No description provided for @countryDE.
  ///
  /// In en, this message translates to:
  /// **'Germany'**
  String get countryDE;

  /// No description provided for @countryFR.
  ///
  /// In en, this message translates to:
  /// **'France'**
  String get countryFR;

  /// No description provided for @countryNL.
  ///
  /// In en, this message translates to:
  /// **'Netherlands'**
  String get countryNL;

  /// No description provided for @countryES.
  ///
  /// In en, this message translates to:
  /// **'Spain'**
  String get countryES;

  /// No description provided for @countryIT.
  ///
  /// In en, this message translates to:
  /// **'Italy'**
  String get countryIT;

  /// No description provided for @countryAU.
  ///
  /// In en, this message translates to:
  /// **'Australia'**
  String get countryAU;

  /// No description provided for @countryNZ.
  ///
  /// In en, this message translates to:
  /// **'New Zealand'**
  String get countryNZ;

  /// No description provided for @countryCA.
  ///
  /// In en, this message translates to:
  /// **'Canada'**
  String get countryCA;

  /// No description provided for @countryCH.
  ///
  /// In en, this message translates to:
  /// **'Switzerland'**
  String get countryCH;

  /// A range of two dates
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String dateRange(String start, String end);

  /// No description provided for @sectionRegion.
  ///
  /// In en, this message translates to:
  /// **'Region & format'**
  String get sectionRegion;

  /// No description provided for @countrySetting.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countrySetting;

  /// No description provided for @countrySettingHelp.
  ///
  /// In en, this message translates to:
  /// **'Changes which local options are offered and how dates and numbers look. Your language, currency and amounts stay the same.'**
  String get countrySettingHelp;

  /// No description provided for @countryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get countryPickerTitle;

  /// No description provided for @countrySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search countries'**
  String get countrySearchHint;

  /// No description provided for @countryGlobalHelp.
  ///
  /// In en, this message translates to:
  /// **'Universal options only'**
  String get countryGlobalHelp;

  /// No description provided for @countryChanged.
  ///
  /// In en, this message translates to:
  /// **'Country set to {country}'**
  String countryChanged(String country);

  /// No description provided for @countrySuggestCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Use {currency} too?'**
  String countrySuggestCurrencyTitle(String currency);

  /// No description provided for @countrySuggestCurrencyBody.
  ///
  /// In en, this message translates to:
  /// **'Your amounts are shown in {current}. Switching relabels them in {currency}; nothing is converted.'**
  String countrySuggestCurrencyBody(String current, String currency);

  /// No description provided for @keepCurrency.
  ///
  /// In en, this message translates to:
  /// **'Keep {currency}'**
  String keepCurrency(String currency);

  /// No description provided for @useCurrency.
  ///
  /// In en, this message translates to:
  /// **'Use {currency}'**
  String useCurrency(String currency);

  /// No description provided for @numberFormat.
  ///
  /// In en, this message translates to:
  /// **'Number format'**
  String get numberFormat;

  /// No description provided for @numberFormatAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get numberFormatAuto;

  /// No description provided for @numberFormatAutoHelp.
  ///
  /// In en, this message translates to:
  /// **'Follows your country: {example}'**
  String numberFormatAutoHelp(String example);

  /// No description provided for @numberFormatIndian.
  ///
  /// In en, this message translates to:
  /// **'Lakh grouping'**
  String get numberFormatIndian;

  /// No description provided for @budgetStartDay.
  ///
  /// In en, this message translates to:
  /// **'Budget month starts on'**
  String get budgetStartDay;

  /// No description provided for @budgetStartDayFirst.
  ///
  /// In en, this message translates to:
  /// **'The 1st (calendar month)'**
  String get budgetStartDayFirst;

  /// No description provided for @budgetStartDayValue.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of each month'**
  String budgetStartDayValue(int day);

  /// No description provided for @budgetStartDayHelp.
  ///
  /// In en, this message translates to:
  /// **'Paid on a fixed day? Start your budget month on payday. Budgets, carry-over and Home\'s monthly totals follow it; history and reports stay in calendar months.'**
  String get budgetStartDayHelp;

  /// No description provided for @islamicOptions.
  ///
  /// In en, this message translates to:
  /// **'Islamic finance'**
  String get islamicOptions;

  /// No description provided for @islamicOptionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Adds a zakat calculator, profit-rate wording for Islamic financing and Hajj / Umrah goals. Off by default. MyBudgetly never asks about your religion; this only shows these tools.'**
  String get islamicOptionsHelp;

  /// No description provided for @accountKindRetirement.
  ///
  /// In en, this message translates to:
  /// **'Retirement'**
  String get accountKindRetirement;

  /// No description provided for @accountKindInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get accountKindInvestment;

  /// No description provided for @accountKindFixedDeposit.
  ///
  /// In en, this message translates to:
  /// **'Fixed deposit'**
  String get accountKindFixedDeposit;

  /// No description provided for @accountKindEducation.
  ///
  /// In en, this message translates to:
  /// **'Education savings'**
  String get accountKindEducation;

  /// No description provided for @debtKindStudentLoan.
  ///
  /// In en, this message translates to:
  /// **'Student loan'**
  String get debtKindStudentLoan;

  /// No description provided for @goalKindFestive.
  ///
  /// In en, this message translates to:
  /// **'Festive season'**
  String get goalKindFestive;

  /// No description provided for @profileCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country (optional)'**
  String get profileCountryLabel;

  /// No description provided for @savingsSubtitleUniversal.
  ///
  /// In en, this message translates to:
  /// **'Goals and long-term savings'**
  String get savingsSubtitleUniversal;

  /// No description provided for @noSavingsBodyUniversal.
  ///
  /// In en, this message translates to:
  /// **'Set a goal like an emergency fund or a holiday, and see how much to put aside each month.'**
  String get noSavingsBodyUniversal;

  /// No description provided for @trackLongTermSavingsUniversal.
  ///
  /// In en, this message translates to:
  /// **'Track retirement, investment or deposit balances'**
  String get trackLongTermSavingsUniversal;

  /// No description provided for @debtPlanInstalmentHelpUniversal.
  ///
  /// In en, this message translates to:
  /// **'Fixed monthly instalments with flat-rate interest, like hire purchase, personal loans, student loans or PayLater. Use 0% if interest-free.'**
  String get debtPlanInstalmentHelpUniversal;

  /// No description provided for @accountNameHintUniversal.
  ///
  /// In en, this message translates to:
  /// **'e.g. Pension, Index fund'**
  String get accountNameHintUniversal;

  /// No description provided for @premiumFreeNoteUniversal.
  ///
  /// In en, this message translates to:
  /// **'Free forever: budgets, wallets, bills, debts, savings goals, long-term savings, reports, CSV export, app lock, encryption and backup.'**
  String get premiumFreeNoteUniversal;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @insightsSetting.
  ///
  /// In en, this message translates to:
  /// **'Smart insights'**
  String get insightsSetting;

  /// No description provided for @insightsSettingHelp.
  ///
  /// In en, this message translates to:
  /// **'Tips worked out on this phone from your own records'**
  String get insightsSettingHelp;

  /// No description provided for @insightsPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Worked out on this phone from your own records. Nothing is sent anywhere, and nothing changes unless you tap a button.'**
  String get insightsPrivacyNote;

  /// No description provided for @insightsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to point out'**
  String get insightsEmptyTitle;

  /// No description provided for @insightsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Insights appear as your records build up: unusual spending, repeating payments and budget ideas.'**
  String get insightsEmptyBody;

  /// No description provided for @insightsOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights are off'**
  String get insightsOffTitle;

  /// No description provided for @insightsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get insightsTurnOn;

  /// No description provided for @insightsRestore.
  ///
  /// In en, this message translates to:
  /// **'Show dismissed insights'**
  String get insightsRestore;

  /// No description provided for @insightsRestored.
  ///
  /// In en, this message translates to:
  /// **'Dismissed insights are back'**
  String get insightsRestored;

  /// No description provided for @insightDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get insightDismiss;

  /// No description provided for @insightDismissed.
  ///
  /// In en, this message translates to:
  /// **'Insight dismissed'**
  String get insightDismissed;

  /// No description provided for @insightUnusualAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending is higher than usual'**
  String get insightUnusualAllTitle;

  /// No description provided for @insightUnusualTitle.
  ///
  /// In en, this message translates to:
  /// **'More on {category} than usual'**
  String insightUnusualTitle(String category);

  /// No description provided for @insightUnusualBody.
  ///
  /// In en, this message translates to:
  /// **'{spent} so far this month. By this day you usually spend about {usual} ({percent}% more).'**
  String insightUnusualBody(String spent, String usual, int percent);

  /// No description provided for @insightRecurringTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} looks like a monthly payment'**
  String insightRecurringTitle(String name);

  /// No description provided for @insightRecurringBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} in {months} of the last 6 months, usually around day {day}. Add it as a bill to get reminders.'**
  String insightRecurringBody(String amount, int months, int day);

  /// No description provided for @insightMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} isn\'t recorded this month'**
  String insightMissedTitle(String name);

  /// No description provided for @insightMissedBody.
  ///
  /// In en, this message translates to:
  /// **'You usually pay {amount} around day {day}. If you\'ve paid, record it; to be reminded from now on, add it as a bill.'**
  String insightMissedBody(String amount, int day);

  /// No description provided for @insightBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a budget for {category}?'**
  String insightBudgetTitle(String category);

  /// No description provided for @insightBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'You spent about {average} a month on it over the last 3 months. A budget of {suggested} would match that.'**
  String insightBudgetBody(String average, String suggested);

  /// No description provided for @insightAddAsBill.
  ///
  /// In en, this message translates to:
  /// **'Add as bill'**
  String get insightAddAsBill;

  /// No description provided for @insightRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get insightRecordPayment;

  /// No description provided for @insightSetBudget.
  ///
  /// In en, this message translates to:
  /// **'Set budget'**
  String get insightSetBudget;

  /// No description provided for @insightSeeDetails.
  ///
  /// In en, this message translates to:
  /// **'See details'**
  String get insightSeeDetails;

  /// No description provided for @insightAddBillTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {name} as a bill?'**
  String insightAddBillTitle(String name);

  /// No description provided for @insightAddBillBody.
  ///
  /// In en, this message translates to:
  /// **'A monthly bill of {amount}, next due {date}, with a reminder the day before. Nothing is paid automatically.'**
  String insightAddBillBody(String amount, String date);

  /// No description provided for @insightBillAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added to bills'**
  String insightBillAdded(String name);

  /// No description provided for @insightBudgetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget for {category}'**
  String insightBudgetConfirmTitle(String category);

  /// No description provided for @insightBudgetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'A monthly budget of {amount} from this month. You can change it any time in Budget.'**
  String insightBudgetConfirmBody(String amount);

  /// No description provided for @insightBudgetAdded.
  ///
  /// In en, this message translates to:
  /// **'Budget set'**
  String get insightBudgetAdded;

  /// No description provided for @insightsMore.
  ///
  /// In en, this message translates to:
  /// **'See all ({count})'**
  String insightsMore(int count);

  /// No description provided for @outlookTitle.
  ///
  /// In en, this message translates to:
  /// **'Outlook'**
  String get outlookTitle;

  /// No description provided for @outlookForecast.
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get outlookForecast;

  /// No description provided for @outlookHealthNeedsData.
  ///
  /// In en, this message translates to:
  /// **'Health score after one full month of records'**
  String get outlookHealthNeedsData;

  /// No description provided for @forecastTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash-flow forecast'**
  String get forecastTitle;

  /// No description provided for @forecastDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String forecastDays(int days);

  /// No description provided for @forecastToday.
  ///
  /// In en, this message translates to:
  /// **'Spendable today'**
  String get forecastToday;

  /// No description provided for @forecastExpectedIn.
  ///
  /// In en, this message translates to:
  /// **'Expected in {days} days'**
  String forecastExpectedIn(int days);

  /// No description provided for @forecastLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest {amount} on {date}'**
  String forecastLowest(String amount, String date);

  /// No description provided for @forecastBelowZero.
  ///
  /// In en, this message translates to:
  /// **'Your balance may go below zero around {date}. Check the payments due before then.'**
  String forecastBelowZero(String date);

  /// No description provided for @forecastStaysAbove.
  ///
  /// In en, this message translates to:
  /// **'Your balance is expected to stay above zero for the next {days} days.'**
  String forecastStaysAbove(int days);

  /// No description provided for @forecastChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected balance for the next {days} days, from {start} to {end}'**
  String forecastChartLabel(int days, String start, String end);

  /// No description provided for @forecastScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get forecastScheduled;

  /// No description provided for @forecastScheduledEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bills, repeating income or debt payments in this period.'**
  String get forecastScheduledEmpty;

  /// No description provided for @forecastScheduledTotals.
  ///
  /// In en, this message translates to:
  /// **'In {income} · Out {spending}'**
  String forecastScheduledTotals(String income, String spending);

  /// No description provided for @forecastOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue, counted today'**
  String get forecastOverdue;

  /// No description provided for @forecastEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday spending and income'**
  String get forecastEveryday;

  /// No description provided for @forecastDailySpend.
  ///
  /// In en, this message translates to:
  /// **'Spending per day'**
  String get forecastDailySpend;

  /// No description provided for @forecastDailyIncome.
  ///
  /// In en, this message translates to:
  /// **'Other income per day'**
  String get forecastDailyIncome;

  /// No description provided for @forecastBaselineNote.
  ///
  /// In en, this message translates to:
  /// **'Average of your last {days} days, not counting bills, debt repayments, transfers or credit-card spending.'**
  String forecastBaselineNote(int days);

  /// No description provided for @forecastNoBaseline.
  ///
  /// In en, this message translates to:
  /// **'There are fewer than 14 days of records, so everyday spending is not included yet.'**
  String get forecastNoBaseline;

  /// No description provided for @forecastHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How this is worked out'**
  String get forecastHowTitle;

  /// No description provided for @forecastHowBody.
  ///
  /// In en, this message translates to:
  /// **'It starts from today\'s balance of your cash, bank and e-wallet wallets (not credit cards or archived wallets). It adds the bills, repeating income and debt payments due in the period, with overdue ones counted today, and spreads your usual everyday spending and other income evenly over the days. It is an estimate: nothing is paid or moved for you.'**
  String get forecastHowBody;

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial health score'**
  String get healthTitle;

  /// No description provided for @healthScoreShort.
  ///
  /// In en, this message translates to:
  /// **'Health score'**
  String get healthScoreShort;

  /// No description provided for @healthScoreOf.
  ///
  /// In en, this message translates to:
  /// **'{score} / 100'**
  String healthScoreOf(int score);

  /// No description provided for @healthBandStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get healthBandStrong;

  /// No description provided for @healthBandSteady.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get healthBandSteady;

  /// No description provided for @healthBandBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get healthBandBuilding;

  /// No description provided for @healthBandAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get healthBandAttention;

  /// No description provided for @healthBasedOn.
  ///
  /// In en, this message translates to:
  /// **'Based on your last {months, plural, =1{complete month} other{{months} complete months}} of records. It describes your records, not you.'**
  String healthBasedOn(int months);

  /// No description provided for @healthNotEnough.
  ///
  /// In en, this message translates to:
  /// **'The score needs at least one complete month of records, and two parts that can be measured.'**
  String get healthNotEnough;

  /// No description provided for @healthPoints.
  ///
  /// In en, this message translates to:
  /// **'{points}/{max}'**
  String healthPoints(int points, int max);

  /// No description provided for @healthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not measured'**
  String get healthUnavailable;

  /// No description provided for @healthSavingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get healthSavingsTitle;

  /// No description provided for @healthSavingsValue.
  ///
  /// In en, this message translates to:
  /// **'{percent} of income kept'**
  String healthSavingsValue(String percent);

  /// No description provided for @healthSavingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Income minus spending, as a share of income, averaged over the months. 20% or more scores in full.'**
  String get healthSavingsHelp;

  /// No description provided for @healthSavingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No income was recorded in these months.'**
  String get healthSavingsUnavailable;

  /// No description provided for @healthDebtTitle.
  ///
  /// In en, this message translates to:
  /// **'Debt payments'**
  String get healthDebtTitle;

  /// No description provided for @healthDebtValue.
  ///
  /// In en, this message translates to:
  /// **'{percent} of monthly income'**
  String healthDebtValue(String percent);

  /// No description provided for @healthDebtNone.
  ///
  /// In en, this message translates to:
  /// **'No debt payments to make'**
  String get healthDebtNone;

  /// No description provided for @healthDebtHelp.
  ///
  /// In en, this message translates to:
  /// **'Your monthly debt payments compared with your monthly income. 10% or less scores in full; 50% or more scores nothing.'**
  String get healthDebtHelp;

  /// No description provided for @healthDebtUnavailable.
  ///
  /// In en, this message translates to:
  /// **'There are debt payments but no income in these months, so this is not measured.'**
  String get healthDebtUnavailable;

  /// No description provided for @healthEmergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency fund'**
  String get healthEmergencyTitle;

  /// No description provided for @healthEmergencyValue.
  ///
  /// In en, this message translates to:
  /// **'{months} months of spending'**
  String healthEmergencyValue(String months);

  /// No description provided for @healthEmergencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Today\'s cash, bank and e-wallet balance, in months of your average spending. 6 months or more scores in full. Savings accounts you track separately are not counted.'**
  String get healthEmergencyHelp;

  /// No description provided for @healthEmergencyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No spending was recorded in these months.'**
  String get healthEmergencyUnavailable;

  /// No description provided for @healthBudgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Budgets kept'**
  String get healthBudgetsTitle;

  /// No description provided for @healthBudgetsValue.
  ///
  /// In en, this message translates to:
  /// **'{percent} of budgets within their limit'**
  String healthBudgetsValue(String percent);

  /// No description provided for @healthBudgetsHelp.
  ///
  /// In en, this message translates to:
  /// **'Each budget counts once for each month. A budget scores when spending stayed within its limit, carry-over included.'**
  String get healthBudgetsHelp;

  /// No description provided for @healthBudgetsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No budgets in these months. Set one to include this part.'**
  String get healthBudgetsUnavailable;

  /// No description provided for @healthScaledNote.
  ///
  /// In en, this message translates to:
  /// **'Each part is worth 25 points. Parts that cannot be measured are left out and the score is scaled to the rest.'**
  String get healthScaledNote;

  /// No description provided for @healthDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'A guide to your own records, worked out on this phone. Not financial advice.'**
  String get healthDisclaimer;

  /// No description provided for @netWorthTitle.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get netWorthTitle;

  /// No description provided for @netWorthChange.
  ///
  /// In en, this message translates to:
  /// **'{amount} since the end of last month'**
  String netWorthChange(String amount);

  /// No description provided for @netWorthOwn.
  ///
  /// In en, this message translates to:
  /// **'What you own'**
  String get netWorthOwn;

  /// No description provided for @netWorthOwe.
  ///
  /// In en, this message translates to:
  /// **'What you owe'**
  String get netWorthOwe;

  /// No description provided for @netWorthWallets.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get netWorthWallets;

  /// No description provided for @netWorthSavings.
  ///
  /// In en, this message translates to:
  /// **'Long-term savings'**
  String get netWorthSavings;

  /// No description provided for @netWorthAssets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get netWorthAssets;

  /// No description provided for @netWorthOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get netWorthOwedToYou;

  /// No description provided for @netWorthCards.
  ///
  /// In en, this message translates to:
  /// **'Credit cards'**
  String get netWorthCards;

  /// No description provided for @netWorthDebts.
  ///
  /// In en, this message translates to:
  /// **'Debts & loans'**
  String get netWorthDebts;

  /// No description provided for @netWorthLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Liabilities'**
  String get netWorthLiabilities;

  /// No description provided for @netWorthHistory.
  ///
  /// In en, this message translates to:
  /// **'Over time'**
  String get netWorthHistory;

  /// No description provided for @netWorthChartLabel.
  ///
  /// In en, this message translates to:
  /// **'Net worth from {start} ({startAmount}) to {end} ({endAmount})'**
  String netWorthChartLabel(
    String start,
    String startAmount,
    String end,
    String endAmount,
  );

  /// No description provided for @netWorthAddAsset.
  ///
  /// In en, this message translates to:
  /// **'Add asset'**
  String get netWorthAddAsset;

  /// No description provided for @netWorthAddLiability.
  ///
  /// In en, this message translates to:
  /// **'Add liability'**
  String get netWorthAddLiability;

  /// No description provided for @netWorthNoAssets.
  ///
  /// In en, this message translates to:
  /// **'Add property, vehicles, investments or gold to see everything you own in one place.'**
  String get netWorthNoAssets;

  /// No description provided for @netWorthNoLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Money you owe that you don\'t track as a debt, such as a family loan, can be added here.'**
  String get netWorthNoLiabilities;

  /// No description provided for @netWorthClosed.
  ///
  /// In en, this message translates to:
  /// **'Sold or closed'**
  String get netWorthClosed;

  /// No description provided for @netWorthHowBody.
  ///
  /// In en, this message translates to:
  /// **'Net worth is what you own minus what you owe: your wallet balances, long-term savings, assets and money owed to you, less credit cards, debts and liabilities. Asset and savings values are the ones you typed in; nothing is looked up or sent. Earlier months use the balances and values recorded by then. Debts count from the day you added them.'**
  String get netWorthHowBody;

  /// No description provided for @netWorthUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String netWorthUpdated(String date);

  /// No description provided for @assetKindProperty.
  ///
  /// In en, this message translates to:
  /// **'Property'**
  String get assetKindProperty;

  /// No description provided for @assetKindVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get assetKindVehicle;

  /// No description provided for @assetKindInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get assetKindInvestment;

  /// No description provided for @assetKindGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get assetKindGold;

  /// No description provided for @assetKindBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get assetKindBusiness;

  /// No description provided for @assetKindValuables.
  ///
  /// In en, this message translates to:
  /// **'Valuables'**
  String get assetKindValuables;

  /// No description provided for @assetKindOtherAsset.
  ///
  /// In en, this message translates to:
  /// **'Other asset'**
  String get assetKindOtherAsset;

  /// No description provided for @assetKindLoan.
  ///
  /// In en, this message translates to:
  /// **'Loan'**
  String get assetKindLoan;

  /// No description provided for @assetKindOtherLiability.
  ///
  /// In en, this message translates to:
  /// **'Other liability'**
  String get assetKindOtherLiability;

  /// No description provided for @newAsset.
  ///
  /// In en, this message translates to:
  /// **'New asset'**
  String get newAsset;

  /// No description provided for @newLiability.
  ///
  /// In en, this message translates to:
  /// **'New liability'**
  String get newLiability;

  /// No description provided for @editAsset.
  ///
  /// In en, this message translates to:
  /// **'Edit asset'**
  String get editAsset;

  /// No description provided for @editLiability.
  ///
  /// In en, this message translates to:
  /// **'Edit liability'**
  String get editLiability;

  /// No description provided for @assetKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get assetKindLabel;

  /// No description provided for @assetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get assetNameLabel;

  /// No description provided for @assetNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Family home, car, gold coins'**
  String get assetNameHint;

  /// No description provided for @liabilityNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Loan from family'**
  String get liabilityNameHint;

  /// No description provided for @assetNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get assetNameRequired;

  /// No description provided for @assetNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get assetNoteLabel;

  /// No description provided for @assetValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get assetValueLabel;

  /// No description provided for @liabilityValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount owed'**
  String get liabilityValueLabel;

  /// No description provided for @assetValueDate.
  ///
  /// In en, this message translates to:
  /// **'Value on'**
  String get assetValueDate;

  /// No description provided for @assetValueInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a value'**
  String get assetValueInvalid;

  /// No description provided for @assetValueNote.
  ///
  /// In en, this message translates to:
  /// **'Type in what it is worth, for example from a recent valuation, statement or price you checked. MyBudgetly never looks prices up.'**
  String get assetValueNote;

  /// No description provided for @assetSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get assetSaved;

  /// No description provided for @updateValue.
  ///
  /// In en, this message translates to:
  /// **'Update value'**
  String get updateValue;

  /// No description provided for @valueHistory.
  ///
  /// In en, this message translates to:
  /// **'Value history'**
  String get valueHistory;

  /// No description provided for @valueUpdated.
  ///
  /// In en, this message translates to:
  /// **'Value updated'**
  String get valueUpdated;

  /// No description provided for @valueSameDayHelp.
  ///
  /// In en, this message translates to:
  /// **'A value for the same day replaces the one recorded before.'**
  String get valueSameDayHelp;

  /// No description provided for @deleteValueTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this value?'**
  String get deleteValueTitle;

  /// No description provided for @valueDeleted.
  ///
  /// In en, this message translates to:
  /// **'Value deleted'**
  String get valueDeleted;

  /// No description provided for @deleteAssetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteAssetTitle(String name);

  /// No description provided for @deleteAssetBody.
  ///
  /// In en, this message translates to:
  /// **'Its value history is deleted too, and it leaves past net worth. If you sold it, mark it as sold instead to keep its history.'**
  String get deleteAssetBody;

  /// No description provided for @assetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get assetDeleted;

  /// No description provided for @markClosed.
  ///
  /// In en, this message translates to:
  /// **'Mark as sold or closed'**
  String get markClosed;

  /// No description provided for @markClosedBody.
  ///
  /// In en, this message translates to:
  /// **'Its value becomes 0 from today and it moves to Sold or closed. Its history stays in past net worth.'**
  String get markClosedBody;

  /// No description provided for @markClosedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked as sold or closed'**
  String get markClosedDone;

  /// No description provided for @reopenAsset.
  ///
  /// In en, this message translates to:
  /// **'Track again'**
  String get reopenAsset;

  /// No description provided for @reopenAssetDone.
  ///
  /// In en, this message translates to:
  /// **'Tracking again. Update its value when you can.'**
  String get reopenAssetDone;

  /// Built-in expense category for zakat payments
  ///
  /// In en, this message translates to:
  /// **'Zakat'**
  String get catZakat;

  /// Zakat screen title
  ///
  /// In en, this message translates to:
  /// **'Zakat'**
  String get zakatTitle;

  /// Settings tile opening the zakat screen
  ///
  /// In en, this message translates to:
  /// **'Zakat calculator'**
  String get zakatOpen;

  /// Settings tile subtitle
  ///
  /// In en, this message translates to:
  /// **'Savings, gold and business, with your own nisab'**
  String get zakatOpenHelp;

  /// Zakat screen introduction
  ///
  /// In en, this message translates to:
  /// **'An estimate to help you plan, from figures you choose. Rules differ between schools of thought and states, so check with your local zakat authority. Everything stays on this phone.'**
  String get zakatIntro;

  /// Total zakatable wealth label
  ///
  /// In en, this message translates to:
  /// **'Wealth counted'**
  String get zakatWealth;

  /// Nisab label
  ///
  /// In en, this message translates to:
  /// **'Nisab'**
  String get zakatNisab;

  /// Button when no nisab
  ///
  /// In en, this message translates to:
  /// **'Set your nisab'**
  String get zakatSetNisab;

  /// How the nisab was worked out
  ///
  /// In en, this message translates to:
  /// **'{grams} g of gold at {price} a gram'**
  String zakatNisabFromGold(int grams, String price);

  /// Nisab typed in
  ///
  /// In en, this message translates to:
  /// **'Entered by you'**
  String get zakatNisabTyped;

  /// Zakat amount label
  ///
  /// In en, this message translates to:
  /// **'Zakat (2.5%)'**
  String get zakatDue;

  /// Status
  ///
  /// In en, this message translates to:
  /// **'Your wealth reaches the nisab.'**
  String get zakatAboveNisab;

  /// Status
  ///
  /// In en, this message translates to:
  /// **'Below the nisab: no zakat is due on these figures.'**
  String get zakatBelowNisab;

  /// Status
  ///
  /// In en, this message translates to:
  /// **'Set the nisab to see whether zakat is due.'**
  String get zakatNoNisab;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'What counts'**
  String get zakatWhatCounts;

  /// Section help
  ///
  /// In en, this message translates to:
  /// **'Turn on what you pay zakat on. Amounts come from your wallets, savings and assets today; tap a typed-in line to change it.'**
  String get zakatWhatCountsHelp;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Cash, bank and e-wallets'**
  String get zakatLineWallets;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Long-term savings accounts'**
  String get zakatLineSavings;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get zakatLineGold;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get zakatLineInvestments;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Money owed to you'**
  String get zakatLineOwed;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Business wealth'**
  String get zakatLineBusiness;

  /// Zakat line help
  ///
  /// In en, this message translates to:
  /// **'Business cash, stock and money owed to the business'**
  String get zakatLineBusinessHelp;

  /// Zakat line
  ///
  /// In en, this message translates to:
  /// **'Other wealth'**
  String get zakatLineOther;

  /// Zakat deduction line
  ///
  /// In en, this message translates to:
  /// **'Debts due now'**
  String get zakatLineDeduct;

  /// Zakat deduction help
  ///
  /// In en, this message translates to:
  /// **'Taken off your wealth'**
  String get zakatLineDeductHelp;

  /// Nisab sheet help
  ///
  /// In en, this message translates to:
  /// **'Use the nisab announced by your state zakat authority, or work it out from today\'s gold price ({grams} g of gold).'**
  String zakatNisabSheetHelp(int grams);

  /// Nisab mode
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get zakatNisabByAmount;

  /// Nisab mode
  ///
  /// In en, this message translates to:
  /// **'Gold price'**
  String get zakatNisabByGold;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Nisab amount'**
  String get zakatNisabAmount;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Gold price per gram'**
  String get zakatGoldPrice;

  /// Live nisab preview
  ///
  /// In en, this message translates to:
  /// **'Nisab: {amount}'**
  String zakatNisabResult(String amount);

  /// Clear nisab
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get zakatClearNisab;

  /// Haul date label
  ///
  /// In en, this message translates to:
  /// **'Zakat date'**
  String get zakatDate;

  /// Haul help
  ///
  /// In en, this message translates to:
  /// **'The end of your haul: one lunar year of holding the wealth.'**
  String get zakatDateHelp;

  /// No haul date
  ///
  /// In en, this message translates to:
  /// **'Set your zakat date'**
  String get zakatSetDate;

  /// Days to haul
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Today} =1{Tomorrow} other{In {days} days}}'**
  String zakatDaysLeft(int days);

  /// Haul passed
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day ago} other{{days} days ago}}'**
  String zakatDatePassed(int days);

  /// Reminder switch
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get zakatRemind;

  /// Reminder help
  ///
  /// In en, this message translates to:
  /// **'7 days before and on the day. Notifications never show amounts.'**
  String get zakatRemindHelp;

  /// Button
  ///
  /// In en, this message translates to:
  /// **'Record zakat payment'**
  String get zakatRecordPayment;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get zakatPayAmount;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Date paid'**
  String get zakatPayDate;

  /// Checkbox after paying
  ///
  /// In en, this message translates to:
  /// **'Set the next zakat date to {date}'**
  String zakatMoveDate(String date);

  /// Transaction note for a zakat payment
  ///
  /// In en, this message translates to:
  /// **'Zakat {year}'**
  String zakatNote(String year);

  /// Snackbar
  ///
  /// In en, this message translates to:
  /// **'Zakat payment recorded'**
  String get zakatPaymentSaved;

  /// Section title
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get zakatPayments;

  /// Empty payments
  ///
  /// In en, this message translates to:
  /// **'No zakat payments recorded yet. They also appear in your history under Zakat.'**
  String get zakatNoPayments;

  /// Footnote
  ///
  /// In en, this message translates to:
  /// **'Estimate only, from figures you entered. Not a religious ruling.'**
  String get zakatEstimateNote;

  /// Notification body, no amounts
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Your zakat date is today.} =1{Your zakat date is tomorrow.} other{Your zakat date is in {days} days.}}'**
  String zakatReminderBody(int days);

  /// Debt form switch
  ///
  /// In en, this message translates to:
  /// **'Islamic financing'**
  String get debtIslamic;

  /// Debt form switch help
  ///
  /// In en, this message translates to:
  /// **'Shows profit rate instead of interest. The figures are worked out the same way.'**
  String get debtIslamicHelp;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Profit rate (% a year)'**
  String get debtProfitRateLabel;

  /// Field
  ///
  /// In en, this message translates to:
  /// **'Flat profit rate (% a year)'**
  String get debtFlatProfitRateLabel;

  /// Field help
  ///
  /// In en, this message translates to:
  /// **'Leave empty or 0 if no profit is charged'**
  String get debtProfitZeroHelp;

  /// Debt fact label
  ///
  /// In en, this message translates to:
  /// **'Profit rate'**
  String get profitLabel;

  /// Debt fact
  ///
  /// In en, this message translates to:
  /// **'No profit charged'**
  String get profitFree;

  /// Debt fact
  ///
  /// In en, this message translates to:
  /// **'Profit still to pay'**
  String get profitStillToPay;

  /// Debt note
  ///
  /// In en, this message translates to:
  /// **'Profit is not added to the balance automatically. Update the balance from your statement now and then.'**
  String get profitNotAddedNote;

  /// Planner total with Islamic financing
  ///
  /// In en, this message translates to:
  /// **'Interest and profit to pay'**
  String get interestOrProfitToPay;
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
