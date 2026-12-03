import 'package:flutter/material.dart'
    show ChangeNotifier, Color, Colors, VoidCallback;
import '/backend/api_requests/api_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'flutter_flow/flutter_flow_util.dart';
import 'dart:convert';

class FFAppState extends ChangeNotifier {
  static FFAppState _instance = FFAppState._internal();

  factory FFAppState() {
    return _instance;
  }

  FFAppState._internal();

  static void reset() {
    _instance = FFAppState._internal();
  }

  Future initializePersistedState() async {
    prefs = await SharedPreferences.getInstance();
    _safeInit(() {
      _accessToken = prefs.getString('ff_accessToken') ?? _accessToken;
    });
    _safeInit(() {
      _refreshToken = prefs.getString('ff_refreshToken') ?? _refreshToken;
    });
    _safeInit(() {
      _userId = prefs.getString('ff_userId') ?? _userId;
    });
    _safeInit(() {
      _sessionId = prefs.getString('ff_sessionId') ?? _sessionId;
    });
    _safeInit(() {
      _deviceId = prefs.getString('ff_deviceId') ?? _deviceId;
    });
    _safeInit(() {
      _deviceFingerprint =
          prefs.getString('ff_deviceFingerprint') ?? _deviceFingerprint;
    });
    _safeInit(() {
      _languageCode = prefs.getString('ff_languageCode') ?? _languageCode;
    });
    _safeInit(() {
      final raw = prefs.getString('ff_signupCountry');
      if (raw != null) _signupCountry = jsonDecode(raw);
    });
    _safeInit(() {
      _pendingMobile = prefs.getString('ff_pendingMobile') ?? _pendingMobile;
    });
    _safeInit(() {
      _hasLoggedInBefore =
          prefs.getBool('ff_hasLoggedInBefore') ?? _hasLoggedInBefore;
    });
    _safeInit(() {
      _userPasscode = prefs.getString('ff_userPasscode') ?? _userPasscode;
    });
    _safeInit(() {
      _displayName = prefs.getString('ff_displayName') ?? _displayName;
    });
    _safeInit(() {
      _mobileMasked = prefs.getString('ff_mobileMasked') ?? _mobileMasked;
    });
    _safeInit(() {
      _businessLogoUrl =
          prefs.getString('ff_businessLogoUrl') ?? _businessLogoUrl;
    });
    _safeInit(() {
      _businessCoverUrl =
          prefs.getString('ff_businessCoverUrl') ?? _businessCoverUrl;
    });
    _safeInit(() {
      _seenNotificationActions =
          prefs.getString('ff_seenNotificationActions') ??
              _seenNotificationActions;
    });
  }

  void update(VoidCallback callback) {
    callback();
    notifyListeners();
  }

  late SharedPreferences prefs;

  String _accessToken = '';
  String get accessToken => _accessToken;
  set accessToken(String value) {
    _accessToken = value;
    prefs.setString('ff_accessToken', value);
  }

  String _refreshToken = '';
  String get refreshToken => _refreshToken;
  set refreshToken(String value) {
    _refreshToken = value;
    prefs.setString('ff_refreshToken', value);
  }

  String _userId = '';
  String get userId => _userId;
  set userId(String value) {
    _userId = value;
    prefs.setString('ff_userId', value);
  }

  String _sessionId = '';
  String get sessionId => _sessionId;
  set sessionId(String value) {
    _sessionId = value;
    prefs.setString('ff_sessionId', value);
  }

  String _deviceId = '';
  String get deviceId => _deviceId;
  set deviceId(String value) {
    _deviceId = value;
    prefs.setString('ff_deviceId', value);
  }

  String _deviceFingerprint = '';
  String get deviceFingerprint => _deviceFingerprint;
  set deviceFingerprint(String value) {
    _deviceFingerprint = value;
    prefs.setString('ff_deviceFingerprint', value);
  }

  String _languageCode = 'en';
  String get languageCode => _languageCode;
  set languageCode(String value) {
    _languageCode = value;
    prefs.setString('ff_languageCode', value);
  }

  String _pendingMobile = '';
  String get pendingMobile => _pendingMobile;
  set pendingMobile(String value) {
    _pendingMobile = value;
    prefs.setString('ff_pendingMobile', value);
  }

  String _mfaToken = '';
  String get mfaToken => _mfaToken;
  set mfaToken(String value) {
    _mfaToken = value;
  }

  /// Whether Home shows My Business instead of My Money.
  ///
  /// Kept here and not on the page, because pull-to-refresh and coming back to
  /// Home rebuild the page and would put it back on My Money. Not saved: a new
  /// start opens on My Money.
  bool _homeBusinessTab = false;
  bool get homeBusinessTab => _homeBusinessTab;
  set homeBusinessTab(bool value) {
    _homeBusinessTab = value;
  }

  /// True once the user has reached the home screen at least once.
  ///
  /// Switches the app from the first-time welcome to the returning-user login
  /// screen.
  bool _hasLoggedInBefore = false;
  bool get hasLoggedInBefore => _hasLoggedInBefore;
  set hasLoggedInBefore(bool value) {
    _hasLoggedInBefore = value;
    prefs.setBool('ff_hasLoggedInBefore', value);
  }

  String _devOtpCode = '';
  String get devOtpCode => _devOtpCode;
  set devOtpCode(String value) {
    _devOtpCode = value;
  }

  String _username = '';
  String get username => _username;
  set username(String value) {
    _username = value;
  }

  bool _hasPassword = false;
  bool get hasPassword => _hasPassword;
  set hasPassword(bool value) {
    _hasPassword = value;
  }

  bool _hasPasscode = false;
  bool get hasPasscode => _hasPasscode;
  set hasPasscode(bool value) {
    _hasPasscode = value;
  }

  bool _mobileVerified = false;
  bool get mobileVerified => _mobileVerified;
  set mobileVerified(bool value) {
    _mobileVerified = value;
  }

  bool _mfaEnabled = false;
  bool get mfaEnabled => _mfaEnabled;
  set mfaEnabled(bool value) {
    _mfaEnabled = value;
  }

  bool _mustChangePassword = false;
  bool get mustChangePassword => _mustChangePassword;
  set mustChangePassword(bool value) {
    _mustChangePassword = value;
  }

  String _accountStatus = '';
  String get accountStatus => _accountStatus;
  set accountStatus(String value) {
    _accountStatus = value;
  }

  String _authStatus = '';
  String get authStatus => _authStatus;
  set authStatus(String value) {
    _authStatus = value;
  }

  /// The passcode the user set during onboarding.
  ///
  /// Checked on the passcode login screen.
  String _userPasscode = '';
  String get userPasscode => _userPasscode;
  set userPasscode(String value) {
    _userPasscode = value;
    prefs.setString('ff_userPasscode', value);
  }

  /// What the business sells, as backend category keys — never labels, because
  /// PATCH /organizations validates against its own catalogue.
  List<String> _selectedCategories = [];
  List<String> get selectedCategories => _selectedCategories;
  set selectedCategories(List<String> value) {
    _selectedCategories = value;
  }

  void addToSelectedCategories(String value) {
    selectedCategories.add(value);
  }

  void removeFromSelectedCategories(String value) {
    selectedCategories.remove(value);
  }

  void removeAtIndexFromSelectedCategories(int index) {
    selectedCategories.removeAt(index);
  }

  void updateSelectedCategoriesAtIndex(
    int index,
    String Function(String) updateFn,
  ) {
    selectedCategories[index] = updateFn(_selectedCategories[index]);
  }

  void insertAtIndexInSelectedCategories(int index, String value) {
    selectedCategories.insert(index, value);
  }

  /// Where the business sells — one sales-channel key, or empty.
  String _selectedSalesChannel = '';
  String get selectedSalesChannel => _selectedSalesChannel;
  set selectedSalesChannel(String value) {
    _selectedSalesChannel = value;
  }

  /// One of the Blink SDK's own names: passport, nationalId, idCard or
  /// drivingLicence.
  String _kycDocumentType = 'nationalId';
  String get kycDocumentType => _kycDocumentType;
  set kycDocumentType(String value) {
    _kycDocumentType = value;
  }

  /// Where the business sells, as backend sales-channel keys.
  ///
  /// The count the setup screen shows on Continue is read from here.
  List<String> _selectedSalesChannels = [];
  List<String> get selectedSalesChannels => _selectedSalesChannels;
  set selectedSalesChannels(List<String> value) {
    _selectedSalesChannels = value;
  }

  void addToSelectedSalesChannels(String value) {
    selectedSalesChannels.add(value);
  }

  void removeFromSelectedSalesChannels(String value) {
    selectedSalesChannels.remove(value);
  }

  void removeAtIndexFromSelectedSalesChannels(int index) {
    selectedSalesChannels.removeAt(index);
  }

  void updateSelectedSalesChannelsAtIndex(
    int index,
    String Function(String) updateFn,
  ) {
    selectedSalesChannels[index] = updateFn(_selectedSalesChannels[index]);
  }

  void insertAtIndexInSelectedSalesChannels(int index, String value) {
    selectedSalesChannels.insert(index, value);
  }

  /// The sentence to show after an identity check, or empty when there is
  /// nothing to say.
  ///
  /// Written by haatRunKyc.
  String _kycMessage = '';
  String get kycMessage => _kycMessage;
  set kycMessage(String value) {
    _kycMessage = value;
  }

  /// The signed-in merchant's name, or their handle, or their masked number —
  /// whichever they have.
  ///
  /// Never empty for a signed-in account.
  String _displayName = '';
  String get displayName => _displayName;
  set displayName(String value) {
    _displayName = value;
    prefs.setString('ff_displayName', value);
  }

  /// The last four digits of the signed-in number, as the backend masks it.
  ///
  /// The whole number never reaches the handset.
  String _mobileMasked = '';
  String get mobileMasked => _mobileMasked;
  set mobileMasked(String value) {
    _mobileMasked = value;
    prefs.setString('ff_mobileMasked', value);
  }

  /// Address of the business's logo, or empty when it has none.
  ///
  /// Written by haatPickBusinessLogo and haatLoadProfile.
  String _businessLogoUrl = '';
  String get businessLogoUrl => _businessLogoUrl;
  set businessLogoUrl(String value) {
    _businessLogoUrl = value;
    prefs.setString('ff_businessLogoUrl', value);
  }

  /// Address of the business's profile cover, or empty when it has none.
  ///
  /// Kept between visits so the header shows at once instead of waiting for the
  /// profile to load again. Written by the Store Profile page.
  String _businessCoverUrl = '';
  String get businessCoverUrl => _businessCoverUrl;
  set businessCoverUrl(String value) {
    _businessCoverUrl = value;
    prefs.setString('ff_businessCoverUrl', value);
  }

  /// The business's wallet number, as a value — the line it is written in is
  /// made from it by the bbanLine function.
  ///
  /// Empty until the wallet has been read; never a shared design placeholder.
  String _bban = '';
  String get bban => _bban;
  set bban(String value) {
    _bban = value;
  }

  /// The linked bank account's number, spaced as the bank prints it — empty while no
  /// account is linked. Written where the wallet is read; the line under the wallet
  /// number and the Transfer sheet listen to it.
  String _sibAccount = '';
  String get sibAccount => _sibAccount;
  set sibAccount(String value) {
    _sibAccount = value;
  }

  /// Who the linked account is held by, as the bank has it.
  String _sibHolder = '';
  String get sibHolder => _sibHolder;
  set sibHolder(String value) {
    _sibHolder = value;
  }

  /// The bank's short name for the linked account, SIB, as the home screen labels it.
  String _sibBank = '';
  String get sibBank => _sibBank;
  set sibBank(String value) {
    _sibBank = value;
  }

  /// The bank's customer number (CIF) for the linked account — empty while none is
  /// linked. The Transfer sheet shows it under "To my bank account".
  String _sibCif = '';
  String get sibCif => _sibCif;
  set sibCif(String value) {
    _sibCif = value;
  }

  /// What the Link your SIB account screens carry from one to the next: the account or
  /// customer number as typed, the phone in international form, where the code went, the
  /// code itself while no SMS provider sends it, and what the bank holds to confirm.
  String _saibNumber = '';
  String get saibNumber => _saibNumber;
  set saibNumber(String value) {
    _saibNumber = value;
  }

  String _saibMobile = '';
  String get saibMobile => _saibMobile;
  set saibMobile(String value) {
    _saibMobile = value;
  }

  String _saibMobileMasked = '';
  String get saibMobileMasked => _saibMobileMasked;
  set saibMobileMasked(String value) {
    _saibMobileMasked = value;
  }

  String _saibDevCode = '';
  String get saibDevCode => _saibDevCode;
  set saibDevCode(String value) {
    _saibDevCode = value;
  }

  dynamic _saibDetails;
  dynamic get saibDetails => _saibDetails;
  set saibDetails(dynamic value) {
    _saibDetails = value;
  }

  /// True once the statement has come back with at least one line.
  ///
  /// Written by the haatHasTransactions action, read by the empty screen of the
  /// transactions page.
  bool _hasTransactions = false;
  bool get hasTransactions => _hasTransactions;
  set hasTransactions(bool value) {
    _hasTransactions = value;
  }

  /// How the last send ended, from the passcode sheet to Review Details.
  ///
  /// Empty while the sheet is open.
  dynamic _lastTransfer;
  dynamic get lastTransfer => _lastTransfer;
  set lastTransfer(dynamic value) {
    _lastTransfer = value;
  }

  /// The country the number on the send screen belongs to, as the picker
  /// returned it: iso, name, dialCode, flag.
  ///
  /// Empty means Sudan.
  dynamic _transferCountry;
  dynamic get transferCountry => _transferCountry;
  set transferCountry(dynamic value) {
    _transferCountry = value;
  }

  /// The country the sign-up phone number belongs to, as the picker returned it.
  ///
  /// Kept on the phone, so signing in with the same number later is read under the same
  /// country code. Empty means Pakistan, as the sign-up screen has always said.
  dynamic _signupCountry;
  dynamic get signupCountry => _signupCountry;
  set signupCountry(dynamic value) {
    _signupCountry = value;
    prefs.setString('ff_signupCountry', jsonEncode(value));
  }

  /// The country the phone on the Link your SIB account screen belongs to. Empty means
  /// Sudan, whose +249 that screen has always shown.
  dynamic _saibCountry;
  dynamic get saibCountry => _saibCountry;
  set saibCountry(dynamic value) {
    _saibCountry = value;
  }

  /// True when the Link your SIB account screens were opened from the Transfer sheet,
  /// which draws them white; opened from the verification step they are black.
  bool _saibLight = false;
  bool get saibLight => _saibLight;
  set saibLight(bool value) {
    _saibLight = value;
  }

  /// Set by the recipient sheet when the merchant confirms the person; the send
  /// screen reads it once the sheet closes.
  bool _transferConfirmed = false;
  bool get transferConfirmed => _transferConfirmed;
  set transferConfirmed(bool value) {
    _transferConfirmed = value;
  }

  /// How many notifications the merchant has not read: unread feed items plus
  /// pending actions not yet marked read.
  ///
  /// Drives the dot on the home bell.
  int _unreadNotifications = 0;
  int get unreadNotifications => _unreadNotifications;
  set unreadNotifications(int value) {
    _unreadNotifications = value;
  }

  /// What the signed-in role may do, as resource:action keys (payment:create,
  /// staff:read…).
  ///
  /// Empty until read, and empty means nothing is hidden. Not persisted: a role
  /// can change between visits.
  List<String> _permissions = [];
  List<String> get permissions => _permissions;
  set permissions(List<String> value) {
    _permissions = value;
  }

  void addToPermissions(String value) {
    permissions.add(value);
  }

  void removeFromPermissions(String value) {
    permissions.remove(value);
  }

  void removeAtIndexFromPermissions(int index) {
    permissions.removeAt(index);
  }

  void updatePermissionsAtIndex(
    int index,
    String Function(String) updateFn,
  ) {
    permissions[index] = updateFn(_permissions[index]);
  }

  void insertAtIndexInPermissions(int index, String value) {
    permissions.insert(index, value);
  }

  /// Comma-separated keys of the pending actions the merchant marked as read.
  String _seenNotificationActions = '';
  String get seenNotificationActions => _seenNotificationActions;
  set seenNotificationActions(String value) {
    _seenNotificationActions = value;
    prefs.setString('ff_seenNotificationActions', value);
  }
}

void _safeInit(Function() initializeField) {
  try {
    initializeField();
  } catch (_) {}
}

Future _safeInitAsync(Function() initializeField) async {
  try {
    await initializeField();
  } catch (_) {}
}
