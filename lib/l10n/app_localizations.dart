import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

enum AppLanguage {
  tr(code: 'tr', nativeName: 'Türkçe', shortLabel: 'TR'),
  ru(code: 'ru', nativeName: 'Русский', shortLabel: 'RU'),
  en(code: 'en', nativeName: 'English', shortLabel: 'EN'),
  tk(code: 'tk', nativeName: 'Türkmençe', shortLabel: 'TM');

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.shortLabel,
  });

  final String code;
  final String nativeName;
  final String shortLabel;

  /// Flutter's built-in GlobalMaterialLocalizations doesn't include `tk`.
  /// Fall back to `tr` for Material date pickers/system widgets when `tk` is active.
  Locale get materialLocale {
    switch (this) {
      case AppLanguage.tr:
        return const Locale('tr');
      case AppLanguage.ru:
        return const Locale('ru');
      case AppLanguage.en:
        return const Locale('en');
      case AppLanguage.tk:
        return const Locale('tr');
    }
  }

  static AppLanguage fromCode(String? code) {
    for (final lang in AppLanguage.values) {
      if (lang.code == code) return lang;
    }
    return AppLanguage.tr;
  }
}

class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String text(String key) {
    final map = _localizedValues[language.code] ?? _localizedValues['en']!;
    return map[key] ?? _localizedValues['en']![key] ?? key;
  }

  /// Exposed for tests to verify key parity across all 4 languages.
  static Map<String, Map<String, String>> get allTranslations =>
      _localizedValues;

  String formatMoney(double amount, String currencyCode) {
    final localeStr = switch (language) {
      AppLanguage.tr => 'tr_TR',
      AppLanguage.ru => 'ru_RU',
      AppLanguage.en => 'en_US',
      AppLanguage.tk => 'tr_TR',
    };
    final hasDecimals = (amount - amount.roundToDouble()).abs() > 0.005;
    final formatter = NumberFormat(
      hasDecimals ? '#,##0.00' : '#,##0',
      localeStr,
    );
    return '${formatter.format(amount)} $currencyCode';
  }

  String formatDate(DateTime date) {
    final localeStr = switch (language) {
      AppLanguage.tr => 'tr_TR',
      AppLanguage.ru => 'ru_RU',
      AppLanguage.en => 'en_US',
      AppLanguage.tk => 'tr_TR',
    };
    try {
      return DateFormat('dd.MM.yyyy', localeStr).format(date);
    } catch (_) {
      return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
    }
  }

  String formatDateTime(DateTime date) {
    final dayPart = formatDate(date);
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$dayPart $hh:$mm';
  }

  // Convenience getters
  String get appTitle => text('appTitle');
  String get people => text('people');
  String get summary => text('summary');
  String get totalReceivable => text('totalReceivable');
  String get totalDebt => text('totalDebt');
  String get netBalance => text('netBalance');
  String get lentLabel => text('lentLabel');
  String get lentShort => text('lentShort');
  String get borrowedLabel => text('borrowedLabel');
  String get borrowedShort => text('borrowedShort');
  String get searchHint => text('searchHint');
  String get filterAll => text('filterAll');
  String get filterReceivable => text('filterReceivable');
  String get filterDebt => text('filterDebt');
  String get filterSettled => text('filterSettled');
  String get addRecord => text('addRecord');
  String get editRecord => text('editRecord');
  String get addPerson => text('addPerson');
  String get editPerson => text('editPerson');
  String get deletePerson => text('deletePerson');
  String get deletePersonConfirm => text('deletePersonConfirm');
  String get deleteRecord => text('deleteRecord');
  String get deleteRecordConfirm => text('deleteRecordConfirm');
  String get deletePaymentConfirm => text('deletePaymentConfirm');
  String get personName => text('personName');
  String get personNameHint => text('personNameHint');
  String get selectPerson => text('selectPerson');
  String get newPersonOption => text('newPersonOption');
  String get phoneOptional => text('phoneOptional');
  String get noteOptional => text('noteOptional');
  String get amount => text('amount');
  String get currency => text('currency');
  String get dueDateOptional => text('dueDateOptional');
  String get clearDate => text('clearDate');
  String get save => text('save');
  String get cancel => text('cancel');
  String get delete => text('delete');
  String get edit => text('edit');
  String get close => text('close');
  String get addPayment => text('addPayment');
  String get partialPayment => text('partialPayment');
  String get paymentAmount => text('paymentAmount');
  String get paymentDate => text('paymentDate');
  String get paymentHistory => text('paymentHistory');
  String get noPaymentsYet => text('noPaymentsYet');
  String get paid => text('paid');
  String get remaining => text('remaining');
  String get total => text('total');
  String get settled => text('settled');
  String get overdue => text('overdue');
  String get dueOn => text('dueOn');
  String get fullAmount => text('fullAmount');
  String get activeRecords => text('activeRecords');
  String get noPeopleTitle => text('noPeopleTitle');
  String get noPeopleSubtitle => text('noPeopleSubtitle');
  String get noRecordsForPerson => text('noRecordsForPerson');
  String get noSearchResults => text('noSearchResults');
  String get requiredField => text('requiredField');
  String get invalidAmount => text('invalidAmount');
  String get exceedsRemaining => text('exceedsRemaining');
  String get settings => text('settings');
  String get languageLabel => text('languageLabel');
  String get defaultCurrency => text('defaultCurrency');
  String get theme => text('theme');
  String get themeSystem => text('themeSystem');
  String get themeLight => text('themeLight');
  String get themeDark => text('themeDark');
  String get googleDriveBackup => text('googleDriveBackup');
  String get googleDriveSubtitle => text('googleDriveSubtitle');
  String get signInGoogle => text('signInGoogle');
  String get signOut => text('signOut');
  String get signedInAs => text('signedInAs');
  String get backupNow => text('backupNow');
  String get restoreFromDrive => text('restoreFromDrive');
  String get restoreConfirmTitle => text('restoreConfirmTitle');
  String get restoreConfirmBody => text('restoreConfirmBody');
  String get restore => text('restore');
  String get autoBackupTitle => text('autoBackupTitle');
  String get autoBackupSubtitle => text('autoBackupSubtitle');
  String get lastBackup => text('lastBackup');
  String get neverBackedUp => text('neverBackedUp');
  String get statusSynced => text('statusSynced');
  String get statusSyncing => text('statusSyncing');
  String get statusPending => text('statusPending');
  String get statusOffline => text('statusOffline');
  String get statusNotConnected => text('statusNotConnected');
  String get statusError => text('statusError');
  String get backupSuccess => text('backupSuccess');
  String get restoreSuccess => text('restoreSuccess');
  String get noBackupFound => text('noBackupFound');
  String get offlineCannotSync => text('offlineCannotSync');
  String get googleSignInSetupHint => text('googleSignInSetupHint');
  String get paymentAdded => text('paymentAdded');
  String get recordSaved => text('recordSaved');
  String get personSaved => text('personSaved');
  String get phoneCopied => text('phoneCopied');
  String get generalSection => text('generalSection');
  String get cloudSection => text('cloudSection');
  String get markFullyPaid => text('markFullyPaid');
  String get createdOn => text('createdOn');
  String get paymentDistribution => text('paymentDistribution');
  String get paymentForPersonHint => text('paymentForPersonHint');
  String get willSettle => text('willSettle');

  static const Map<String, Map<String, String>> _localizedValues = {
    'tr': {
      'appTitle': 'Borç Takip',
      'people': 'Kişiler',
      'summary': 'Özet',
      'totalReceivable': 'Toplam Alacak',
      'totalDebt': 'Toplam Borç',
      'netBalance': 'Net Bakiye',
      'lentLabel': 'Alacak (Bana Borçlu)',
      'lentShort': 'Alacak',
      'borrowedLabel': 'Borç (Ben Borçluyum)',
      'borrowedShort': 'Borç',
      'searchHint': 'Kişi veya not ara...',
      'filterAll': 'Tümü',
      'filterReceivable': 'Alacaklar',
      'filterDebt': 'Borçlar',
      'filterSettled': 'Kapananlar',
      'addRecord': 'Kayıt Ekle',
      'editRecord': 'Kaydı Düzenle',
      'addPerson': 'Kişi Ekle',
      'editPerson': 'Kişiyi Düzenle',
      'deletePerson': 'Kişiyi Sil',
      'deletePersonConfirm':
          'Bu kişi ve tüm borç/ödeme kayıtları silinecek. Emin misiniz?',
      'deleteRecord': 'Kaydı Sil',
      'deleteRecordConfirm':
          'Bu borç/alacak kaydı ve ödemeleri silinecek. Emin misiniz?',
      'deletePaymentConfirm': 'Bu ödeme kaydı silinsin mi?',
      'personName': 'Kişi Adı',
      'personNameHint': 'Örn. Ahmet Yılmaz',
      'selectPerson': 'Kişi Seç',
      'newPersonOption': '+ Yeni kişi ekle',
      'phoneOptional': 'Telefon (isteğe bağlı)',
      'noteOptional': 'Not / Açıklama (isteğe bağlı)',
      'amount': 'Tutar',
      'currency': 'Para Birimi',
      'dueDateOptional': 'Vade Tarihi (isteğe bağlı)',
      'clearDate': 'Tarihi temizle',
      'save': 'Kaydet',
      'cancel': 'İptal',
      'delete': 'Sil',
      'edit': 'Düzenle',
      'close': 'Kapat',
      'addPayment': 'Ödeme Ekle',
      'partialPayment': 'Kısmi Ödeme',
      'paymentAmount': 'Ödeme Tutarı',
      'paymentDate': 'Ödeme Tarihi',
      'paymentHistory': 'Ödeme Geçmişi',
      'noPaymentsYet': 'Henüz ödeme yapılmadı',
      'paid': 'Ödenen',
      'remaining': 'Kalan',
      'total': 'Toplam',
      'settled': 'Ödendi',
      'overdue': 'Vadesi Geçti',
      'dueOn': 'Vade',
      'fullAmount': 'Tamamı',
      'activeRecords': 'aktif kayıt',
      'noPeopleTitle': 'Henüz kayıt yok',
      'noPeopleSubtitle':
          'Yeni bir borç veya alacak eklemek için aşağıdaki + butonuna dokunun.',
      'noRecordsForPerson': 'Bu kişi için henüz borç/alacak kaydı yok.',
      'noSearchResults': 'Aramanızla eşleşen kişi bulunamadı.',
      'requiredField': 'Bu alan zorunludur',
      'invalidAmount': 'Geçerli bir tutar girin',
      'exceedsRemaining': 'Kalan tutardan fazla girilemez',
      'settings': 'Ayarlar',
      'languageLabel': 'Dil',
      'defaultCurrency': 'Varsayılan Para Birimi',
      'theme': 'Tema',
      'themeSystem': 'Sistem',
      'themeLight': 'Açık',
      'themeDark': 'Koyu',
      'googleDriveBackup': 'Google Drive Yedekleme',
      'googleDriveSubtitle':
          'Verileriniz telefonda çevrimdışı saklanır, çevrimiçi olunca Google Drive\'a yedeklenir.',
      'signInGoogle': 'Google ile Giriş Yap',
      'signOut': 'Çıkış Yap',
      'signedInAs': 'Bağlı hesap',
      'backupNow': 'Şimdi Yedekle',
      'restoreFromDrive': 'Drive\'dan Geri Yükle',
      'restoreConfirmTitle': 'Drive\'dan Geri Yüklensin mi?',
      'restoreConfirmBody':
          'Telefondaki mevcut kayıtlar Google Drive yedeği ile değiştirilecektir.',
      'restore': 'Geri Yükle',
      'autoBackupTitle': 'Otomatik Yedekleme',
      'autoBackupSubtitle':
          'İnternet bağlantısı olduğunda değişiklikleri otomatik Drive\'a kaydet',
      'lastBackup': 'Son yedekleme',
      'neverBackedUp': 'Henüz yedeklenmedi',
      'statusSynced': 'Senkronize',
      'statusSyncing': 'Yedekleniyor...',
      'statusPending': 'Yedekleme bekliyor',
      'statusOffline': 'Çevrimdışı',
      'statusNotConnected': 'Drive bağlı değil',
      'statusError': 'Senkronizasyon hatası',
      'backupSuccess': 'Google Drive\'a başarıyla yedeklendi.',
      'restoreSuccess': 'Google Drive yedeği geri yüklendi.',
      'noBackupFound': 'Google Drive\'da kayıtlı yedek bulunamadı.',
      'offlineCannotSync': 'İnternet bağlantısı yok. Çevrimiçi olunca deneyin.',
      'googleSignInSetupHint':
          'Google girişi için Google Cloud Console OAuth (Android SHA-1) ayarı gerekir. Detaylar GOOGLE_DRIVE_SETUP.md dosyasında.',
      'paymentAdded': 'Ödeme kaydedildi',
      'recordSaved': 'Kayıt kaydedildi',
      'personSaved': 'Kişi kaydedildi',
      'phoneCopied': 'Telefon numarası kopyalandı',
      'generalSection': 'Genel',
      'cloudSection': 'Bulut & Yedekleme',
      'markFullyPaid': 'Tamamını Ödendi İşaretle',
      'createdOn': 'Tarih',
      'paymentDistribution': 'Ödeme Dağılımı',
      'paymentForPersonHint':
          'Ödeme en eski kayıttan başlayarak otomatik dağıtılır.',
      'willSettle': 'Kapanacak',
    },
    'ru': {
      'appTitle': 'Учёт долгов',
      'people': 'Люди',
      'summary': 'Сводка',
      'totalReceivable': 'Мне должны',
      'totalDebt': 'Я должен',
      'netBalance': 'Итого баланс',
      'lentLabel': 'Мне должны (Дал в долг)',
      'lentShort': 'Мне должны',
      'borrowedLabel': 'Я должен (Взял в долг)',
      'borrowedShort': 'Я должен',
      'searchHint': 'Поиск по имени или заметке...',
      'filterAll': 'Все',
      'filterReceivable': 'Мне должны',
      'filterDebt': 'Я должен',
      'filterSettled': 'Погашенные',
      'addRecord': 'Добавить запись',
      'editRecord': 'Изменить запись',
      'addPerson': 'Добавить человека',
      'editPerson': 'Изменить контакт',
      'deletePerson': 'Удалить человека',
      'deletePersonConfirm':
          'Этот человек и все его долги и платежи будут удалены. Продолжить?',
      'deleteRecord': 'Удалить запись',
      'deleteRecordConfirm':
          'Эта запись о долге и все её платежи будут удалены. Продолжить?',
      'deletePaymentConfirm': 'Удалить этот платёж?',
      'personName': 'Имя',
      'personNameHint': 'Например: Иван Петров',
      'selectPerson': 'Выберите человека',
      'newPersonOption': '+ Новый человек',
      'phoneOptional': 'Телефон (необязательно)',
      'noteOptional': 'Заметка (необязательно)',
      'amount': 'Сумма',
      'currency': 'Валюта',
      'dueDateOptional': 'Срок возврата (необязательно)',
      'clearDate': 'Очистить дату',
      'save': 'Сохранить',
      'cancel': 'Отмена',
      'delete': 'Удалить',
      'edit': 'Изменить',
      'close': 'Закрыть',
      'addPayment': 'Добавить оплату',
      'partialPayment': 'Частичная оплата',
      'paymentAmount': 'Сумма оплаты',
      'paymentDate': 'Дата оплаты',
      'paymentHistory': 'История оплат',
      'noPaymentsYet': 'Оплат пока нет',
      'paid': 'Оплачено',
      'remaining': 'Остаток',
      'total': 'Всего',
      'settled': 'Погашено',
      'overdue': 'Просрочено',
      'dueOn': 'Срок',
      'fullAmount': 'Вся сумма',
      'activeRecords': 'активных записей',
      'noPeopleTitle': 'Пока нет записей',
      'noPeopleSubtitle':
          'Нажмите кнопку + внизу, чтобы добавить долг или заём.',
      'noRecordsForPerson': 'У этого человека пока нет записей.',
      'noSearchResults': 'Ничего не найдено по вашему запросу.',
      'requiredField': 'Обязательное поле',
      'invalidAmount': 'Введите корректную сумму',
      'exceedsRemaining': 'Сумма превышает остаток',
      'settings': 'Настройки',
      'languageLabel': 'Язык',
      'defaultCurrency': 'Валюта по умолчанию',
      'theme': 'Тема',
      'themeSystem': 'Системная',
      'themeLight': 'Светлая',
      'themeDark': 'Тёмная',
      'googleDriveBackup': 'Резервная копия Google Диск',
      'googleDriveSubtitle':
          'Данные хранятся офлайн на телефоне и синхронизируются с Google Диском при подключении к сети.',
      'signInGoogle': 'Войти через Google',
      'signOut': 'Выйти',
      'signedInAs': 'Аккаунт',
      'backupNow': 'Сохранить сейчас',
      'restoreFromDrive': 'Восстановить с Диска',
      'restoreConfirmTitle': 'Восстановить с Google Диска?',
      'restoreConfirmBody':
          'Текущие данные на телефоне будут заменены резервной копией из Google Диска.',
      'restore': 'Восстановить',
      'autoBackupTitle': 'Автосохранение',
      'autoBackupSubtitle':
          'Автоматически сохранять изменения на Google Диск при наличии интернета',
      'lastBackup': 'Последняя копия',
      'neverBackedUp': 'Ещё не сохранялось',
      'statusSynced': 'Синхронизировано',
      'statusSyncing': 'Сохранение...',
      'statusPending': 'Ожидает синхронизации',
      'statusOffline': 'Офлайн',
      'statusNotConnected': 'Диск не подключён',
      'statusError': 'Ошибка синхронизации',
      'backupSuccess': 'Успешно сохранено на Google Диск.',
      'restoreSuccess': 'Данные восстановлены с Google Диска.',
      'noBackupFound': 'Резервная копия на Google Диске не найдена.',
      'offlineCannotSync': 'Нет подключения к интернету.',
      'googleSignInSetupHint':
          'Для входа через Google настройте OAuth (Android SHA-1) в Google Cloud Console. Подробности в GOOGLE_DRIVE_SETUP.md.',
      'paymentAdded': 'Оплата добавлена',
      'recordSaved': 'Запись сохранена',
      'personSaved': 'Контакт сохранён',
      'phoneCopied': 'Номер телефона скопирован',
      'generalSection': 'Основные',
      'cloudSection': 'Облако и копии',
      'markFullyPaid': 'Отметить полностью оплаченным',
      'createdOn': 'Дата',
      'paymentDistribution': 'Распределение оплаты',
      'paymentForPersonHint':
          'Оплата автоматически распределяется начиная со старых записей.',
      'willSettle': 'Погасится',
    },
    'en': {
      'appTitle': 'Debt Tracker',
      'people': 'People',
      'summary': 'Summary',
      'totalReceivable': 'Total Receivable',
      'totalDebt': 'Total Debt',
      'netBalance': 'Net Balance',
      'lentLabel': 'Receivable (Owed to me)',
      'lentShort': 'Receivable',
      'borrowedLabel': 'Debt (I owe)',
      'borrowedShort': 'Debt',
      'searchHint': 'Search person or note...',
      'filterAll': 'All',
      'filterReceivable': 'Receivable',
      'filterDebt': 'Debts',
      'filterSettled': 'Settled',
      'addRecord': 'Add Record',
      'editRecord': 'Edit Record',
      'addPerson': 'Add Person',
      'editPerson': 'Edit Person',
      'deletePerson': 'Delete Person',
      'deletePersonConfirm':
          'This person and all their debts and payments will be deleted. Continue?',
      'deleteRecord': 'Delete Record',
      'deleteRecordConfirm':
          'This record and all of its payments will be deleted. Continue?',
      'deletePaymentConfirm': 'Delete this payment?',
      'personName': 'Person Name',
      'personNameHint': 'e.g. Alex Smith',
      'selectPerson': 'Select Person',
      'newPersonOption': '+ Add new person',
      'phoneOptional': 'Phone (optional)',
      'noteOptional': 'Note (optional)',
      'amount': 'Amount',
      'currency': 'Currency',
      'dueDateOptional': 'Due Date (optional)',
      'clearDate': 'Clear date',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'close': 'Close',
      'addPayment': 'Add Payment',
      'partialPayment': 'Partial Payment',
      'paymentAmount': 'Payment Amount',
      'paymentDate': 'Payment Date',
      'paymentHistory': 'Payment History',
      'noPaymentsYet': 'No payments recorded yet',
      'paid': 'Paid',
      'remaining': 'Remaining',
      'total': 'Total',
      'settled': 'Settled',
      'overdue': 'Overdue',
      'dueOn': 'Due',
      'fullAmount': 'Full',
      'activeRecords': 'active records',
      'noPeopleTitle': 'No records yet',
      'noPeopleSubtitle':
          'Tap the + button below to add your first debt or receivable.',
      'noRecordsForPerson': 'No debt or receivable records for this person yet.',
      'noSearchResults': 'No matching people found.',
      'requiredField': 'This field is required',
      'invalidAmount': 'Enter a valid amount',
      'exceedsRemaining': 'Amount cannot exceed remaining balance',
      'settings': 'Settings',
      'languageLabel': 'Language',
      'defaultCurrency': 'Default Currency',
      'theme': 'Theme',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'googleDriveBackup': 'Google Drive Backup',
      'googleDriveSubtitle':
          'Your data works offline locally and backs up to Google Drive when online.',
      'signInGoogle': 'Sign in with Google',
      'signOut': 'Sign Out',
      'signedInAs': 'Signed in as',
      'backupNow': 'Backup Now',
      'restoreFromDrive': 'Restore from Drive',
      'restoreConfirmTitle': 'Restore from Google Drive?',
      'restoreConfirmBody':
          'Current local records on this device will be replaced with your Google Drive backup.',
      'restore': 'Restore',
      'autoBackupTitle': 'Auto-Backup',
      'autoBackupSubtitle':
          'Automatically save changes to Google Drive whenever you are online',
      'lastBackup': 'Last backup',
      'neverBackedUp': 'Never backed up',
      'statusSynced': 'Synced',
      'statusSyncing': 'Syncing...',
      'statusPending': 'Pending sync',
      'statusOffline': 'Offline',
      'statusNotConnected': 'Drive not connected',
      'statusError': 'Sync error',
      'backupSuccess': 'Backed up to Google Drive successfully.',
      'restoreSuccess': 'Restored from Google Drive successfully.',
      'noBackupFound': 'No backup file found on Google Drive.',
      'offlineCannotSync': 'No internet connection. Try again when online.',
      'googleSignInSetupHint':
          'Google Sign-In requires an Android OAuth client (SHA-1) in Google Cloud Console. See GOOGLE_DRIVE_SETUP.md.',
      'paymentAdded': 'Payment recorded',
      'recordSaved': 'Record saved',
      'personSaved': 'Person saved',
      'phoneCopied': 'Phone number copied',
      'generalSection': 'General',
      'cloudSection': 'Cloud & Backup',
      'markFullyPaid': 'Mark Fully Paid',
      'createdOn': 'Date',
      'paymentDistribution': 'Payment Distribution',
      'paymentForPersonHint':
          'Payment is automatically applied starting from the oldest record.',
      'willSettle': 'Will settle',
    },
    'tk': {
      'appTitle': 'Bergi Hasaby',
      'people': 'Adamlar',
      'summary': 'Jemi',
      'totalReceivable': 'Jemi algy',
      'totalDebt': 'Jemi bergi',
      'netBalance': 'Galyndy balans',
      'lentLabel': 'Algy (Maňa bergili)',
      'lentShort': 'Algy',
      'borrowedLabel': 'Bergi (Men bergili)',
      'borrowedShort': 'Bergi',
      'searchHint': 'Adam ýa-da bellik gözle...',
      'filterAll': 'Ählisi',
      'filterReceivable': 'Algylar',
      'filterDebt': 'Bergiler',
      'filterSettled': 'Üzülenler',
      'addRecord': 'Ýazgy goş',
      'editRecord': 'Ýazgyny üýtget',
      'addPerson': 'Adam goş',
      'editPerson': 'Adamy üýtget',
      'deletePerson': 'Adamy poz',
      'deletePersonConfirm':
          'Bu adam we onuň ähli bergi/töleg ýazgylary pozular. Dowam etmelimi?',
      'deleteRecord': 'Ýazgyny poz',
      'deleteRecordConfirm':
          'Bu bergi/algy ýazgysy we ähli tölegleri pozular. Dowam etmelimi?',
      'deletePaymentConfirm': 'Bu tölegi pozmalymy?',
      'personName': 'Adamyň ady',
      'personNameHint': 'Mysal: Myrat Amanow',
      'selectPerson': 'Adam saýla',
      'newPersonOption': '+ Täze adam goş',
      'phoneOptional': 'Telefon (hökmany däl)',
      'noteOptional': 'Bellik (hökmany däl)',
      'amount': 'Mukdar',
      'currency': 'Walýuta',
      'dueDateOptional': 'Töleg möhleti (hökmany däl)',
      'clearDate': 'Senäni aýyr',
      'save': 'Ýatda sakla',
      'cancel': 'Ýatyr',
      'delete': 'Poz',
      'edit': 'Üýtget',
      'close': 'Ýap',
      'addPayment': 'Töleg goş',
      'partialPayment': 'Bölekleýin töleg',
      'paymentAmount': 'Töleg mukdary',
      'paymentDate': 'Töleg senesi',
      'paymentHistory': 'Töleg taryhy',
      'noPaymentsYet': 'Entek töleg edilmedi',
      'paid': 'Tölenen',
      'remaining': 'Galan',
      'total': 'Jemi',
      'settled': 'Üzüldi',
      'overdue': 'Möhleti geçdi',
      'dueOn': 'Möhlet',
      'fullAmount': 'Ählisi',
      'activeRecords': 'işjeň ýazgy',
      'noPeopleTitle': 'Entek ýazgy ýok',
      'noPeopleSubtitle':
          'Ilkinji bergi ýa-da algy goşmak üçin aşakdaky + düwmesine basyň.',
      'noRecordsForPerson': 'Bu adam üçin entek bergi/algy ýazgysy ýok.',
      'noSearchResults': 'Gözlegiňize laýyk adam tapylmady.',
      'requiredField': 'Bu meýdan hökmany',
      'invalidAmount': 'Dogry mukdar giriziň',
      'exceedsRemaining': 'Galan mukdardan köp bolup bilmez',
      'settings': 'Sazlamalar',
      'languageLabel': 'Dil',
      'defaultCurrency': 'Esasy walýuta',
      'theme': 'Tema',
      'themeSystem': 'Ulgam',
      'themeLight': 'Ýagty',
      'themeDark': 'Garaňky',
      'googleDriveBackup': 'Google Drive ätiýaçlyk',
      'googleDriveSubtitle':
          'Maglumatlaryňyz telefonda internetsiz saklanýar, internet bolanda Google Drive-a geçirilýär.',
      'signInGoogle': 'Google bilen gir',
      'signOut': 'Çyk',
      'signedInAs': 'Birikdirilen hasap',
      'backupNow': 'Häzir ýatda sakla',
      'restoreFromDrive': 'Drive-dan dikelt',
      'restoreConfirmTitle': 'Google Drive-dan dikeltmelimi?',
      'restoreConfirmBody':
          'Telefondaky häzirki ýazgylar Google Drive ätiýaçlyk nusgasy bilen çalşyrylar.',
      'restore': 'Dikelt',
      'autoBackupTitle': 'Awto-ätiýaçlyk',
      'autoBackupSubtitle':
          'Internet bolanda üýtgeşmeleri awtomatik Google Drive-a sakla',
      'lastBackup': 'Soňky ätiýaçlyk',
      'neverBackedUp': 'Entek saklanmady',
      'statusSynced': 'Sinhronlandy',
      'statusSyncing': 'Saklanýar...',
      'statusPending': 'Saklanmagyna garaşýar',
      'statusOffline': 'Internetsiz',
      'statusNotConnected': 'Drive birikdirilmedik',
      'statusError': 'Sinhronizasiýa ýalňyşy',
      'backupSuccess': 'Google Drive-a üstünlikli saklandy.',
      'restoreSuccess': 'Google Drive-dan üstünlikli dikeldildi.',
      'noBackupFound': 'Google Drive-da ätiýaçlyk faýly tapylmady.',
      'offlineCannotSync': 'Internet baglanyşygy ýok. Internet bolanda synanyşyň.',
      'googleSignInSetupHint':
          'Google girişi üçin Google Cloud Console-da Android OAuth (SHA-1) sazlamasy gerek. Jikme-jiklik GOOGLE_DRIVE_SETUP.md faýlynda.',
      'paymentAdded': 'Töleg ýatda saklandy',
      'recordSaved': 'Ýazgy ýatda saklandy',
      'personSaved': 'Adam ýatda saklandy',
      'phoneCopied': 'Telefon belgisi göçürildi',
      'generalSection': 'Umumy',
      'cloudSection': 'Bulut we ätiýaçlyk',
      'markFullyPaid': 'Doly tölenen diýip belle',
      'createdOn': 'Sene',
      'paymentDistribution': 'Töleg paýlanyşy',
      'paymentForPersonHint':
          'Töleg iň köne ýazgydan başlap awtomatik paýlanýar.',
      'willSettle': 'Üzüler',
    },
  };
}
