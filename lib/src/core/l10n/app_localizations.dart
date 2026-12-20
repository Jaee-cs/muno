// Manual bilingual string table for Muno (Indonesian + English).
//
// Every user-facing string in the app MUST come from this table — no hardcoded
// text in widgets (PRD TASK-202 / DESAIN_Muno_MVP.md §6).
//
// Indonesian is the default; English is the paired translation. A single mode
// must never mix languages.

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class AppLocalizations {
  AppLocalizations(this.localeName);

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('id'),
    Locale('en'),
  ];

  bool get isId => localeName == 'id';

  /// Pick the Indonesian or English variant of [idText] / [enText].
  String _t(String idText, String enText) => isId ? idText : enText;

  // ---------------------------------------------------------------------------
  // Navigation & section titles
  // ---------------------------------------------------------------------------
  String get navHome => _t('Beranda', 'Home');
  String get navTransactions => _t('Transaksi', 'Transactions');
  String get navStats => _t('Statistik', 'Stats');
  String get navProfile => _t('Profil', 'Profile');

  // ---------------------------------------------------------------------------
  // Common
  // ---------------------------------------------------------------------------
  String get home => navHome;
  String get totalBalance => _t('Total Saldo', 'Total Balance');
  String get totalBalanceInk => _t('TOTAL SALDO', 'TOTAL BALANCE');
  String get balanceFromAllWallets =>
      _t('Dari seluruh dompet aktifmu', 'From all your active wallets');
  String hello(String name) => _t('Halo, $name', 'Hello, $name');
  /// Fallback display name when the profile has no name yet.
  String get friendName => _t('Teman', 'Friend');
  /// Compact currency suffixes used on chart axes.
  String get compactMillion => _t('jt', 'M');
  String get compactThousand => _t('rb', 'K');
  String get income => _t('Pemasukan', 'Income');
  String get expenses => _t('Pengeluaran', 'Expenses');
  String get transfer => _t('Transfer', 'Transfer');
  String get thisWeek => _t('Minggu ini', 'This week');
  String get thisMonth => _t('Bulan ini', 'This month');
  String get statusIn => _t('Masuk', 'In');
  String get statusOut => _t('Keluar', 'Out');
  String get markTransactionAsPaid => _t('Tandai lunas', 'Mark as paid');

  // ---------------------------------------------------------------------------
  // Dashboard / Home
  // ---------------------------------------------------------------------------
  String get myWallets => _t('Wallet Saya', 'My Wallets');
  String xWallet(int count) =>
      _t('$count wallet', '$count wallet${count > 1 ? 's' : ''}');
  String get activeWallets => _t('Dompet Aktif', 'Active Wallets');
  String walletsConnected(int count) => _t('$count terhubung', '$count connected');
  String get noWalletYet => _t('Belum ada dompet', 'No wallets yet');
  String get addFirstWallet => _t('Tambahkan dompet pertamamu', 'Add your first wallet');
  String get recentTransactions => _t('Transaksi Terakhir', 'Recent Transactions');
  String get viewAll => _t('Lihat Semua', 'View All');
  String get noTransactions => _t('Belum ada transaksi', 'No transactions yet');
  String get startRecording =>
      _t('Mulai catat pemasukan atau pengeluaranmu', 'Start recording your income or expenses');
  String get addTransaction => _t('Tambah Transaksi', 'Add Transaction');
  String get notLoggedIn => _t('Kamu belum masuk', 'You are not signed in');
  String get failedLoadData => _t('Gagal memuat data', 'Failed to load data');

  // ---------------------------------------------------------------------------
  // Ledger / History
  // ---------------------------------------------------------------------------
  String get ledgerTitle => _t('Riwayat', 'Ledger');
  String get ledgerSubtitle => _t('Semua transaksi & arus kas', 'All transactions & cash flow');
  String get netThisMonth => _t('NET BULAN INI', 'NET THIS MONTH');
  String xTransactions(int count) => _t('$count transaksi', '$count transactions');
  String get all => _t('Semua', 'All');
  String get exportCsv => _t('Ekspor CSV', 'Export CSV');
  String get downloadReport => _t('Unduh Laporan', 'Download Report');
  String get specificDate => _t('Tanggal Tertentu', 'Specific Date');
  String get history => _t('RIWAYAT', 'HISTORY');
  String get noTransactionsInPeriod =>
      _t('Tidak ada transaksi pada periode ini', 'No transactions in this period');
  String failedLoadTransactions(Object e) =>
      _t('Gagal memuat transaksi: $e', 'Failed to load transactions: $e');
  String get today => _t('Hari ini', 'Today');
  String get yesterday => _t('Kemarin', 'Yesterday');
  String get noDataToExport => _t('Tidak ada data untuk diekspor', 'No data to export');
  String exportFailed(Object e) => _t('Export gagal: $e', 'Export failed: $e');
  String exportShareText(String fileName) =>
      _t('Ekspor transaksi Muno ($fileName)', 'Export Muno transactions ($fileName)');

  // CSV column headers
  String get csvDate => _t('Tanggal', 'Date');
  String get csvType => _t('Tipe', 'Type');
  String get csvCategory => _t('Kategori', 'Category');
  String get csvSource => _t('Dompet Asal', 'Source Wallet');
  String get csvDest => _t('Dompet Tujuan', 'Destination Wallet');
  String get csvAmount => _t('Nominal', 'Amount');
  String get csvNote => _t('Catatan', 'Note');

  // ---------------------------------------------------------------------------
  // Statistics
  // ---------------------------------------------------------------------------
  String get analytics => _t('ANALITIK', 'ANALYTICS');
  String get financialStatistics => _t('Statistik Keuangan', 'Financial Statistics');
  String get daily => _t('Harian', 'Daily');
  String get weekly => _t('Mingguan', 'Weekly');
  String get monthly => _t('Bulanan', 'Monthly');
  String get last7Days => _t('7 hari terakhir', 'Last 7 days');
  String get last8Weeks => _t('8 minggu terakhir', 'Last 8 weeks');
  String get last12Months => _t('12 bulan terakhir', 'Last 12 months');
  String get totalExpense => _t('TOTAL PENGELUARAN', 'TOTAL EXPENSES');
  String period(String label) => _t('Periode $label', 'Period $label');
  String get expenseTrend => _t('TREN PENGELUARAN', 'EXPENSE TREND');
  String get average => _t('Rata-rata', 'Average');
  String get perDay => _t('Per hari', 'Per day');
  String get perWeek => _t('Per minggu', 'Per week');
  String get perMonth => _t('Per bulan', 'Per month');
  String get expensesPerCategory => _t('PENGELUARAN PER KATEGORI', 'EXPENSES BY CATEGORY');
  String get total => _t('Total', 'Total');
  String get noExpensesInPeriod =>
      _t('Belum ada pengeluaran di periode ini', 'No expenses in this period');
  String get failedLoadStatistics => _t('Gagal memuat statistik', 'Failed to load statistics');

  // ---------------------------------------------------------------------------
  // Wallets
  // ---------------------------------------------------------------------------
  String get walletsTitle => _t('Dompet', 'Wallets');
  String failedLoadWallets(Object e) =>
      _t('Gagal memuat dompet: $e', 'Failed to load wallets: $e');
  String activeWalletsCount(int count) => _t('$count dompet aktif', '$count active wallets');
  String get tapToManage => _t('Ketuk untuk kelola', 'Tap to manage');
  String get addFirstWalletLong =>
      _t('Tambahkan dompet pertamamu untuk mulai mencatat', 'Add your first wallet to start recording');
  String get addWallet => _t('Tambah Dompet', 'Add Wallet');
  String get editWallet => _t('Ubah Dompet', 'Edit Wallet');
  String get walletActive => _t('Aktif', 'Active');
  String get walletInactive => _t('Nonaktif', 'Inactive');
  String get walletName => _t('Nama Dompet', 'Wallet Name');
  String get walletNameHint =>
      _t('Nama dompet (contoh: BCA, Cash, GoPay)', 'Wallet name (e.g. BCA, Cash, GoPay)');
  String get walletType => _t('Tipe Dompet', 'Wallet Type');
  String get initialBalance => _t('Saldo Awal', 'Initial Balance');
  String get saveWallet => _t('Simpan Dompet', 'Save Wallet');
  String get saveChanges => _t('Simpan Perubahan', 'Save Changes');
  String get deleteWallet => _t('Hapus Dompet', 'Delete Wallet');
  String get walletSaved => _t('Dompet disimpan', 'Wallet saved');
  String get walletDeleted => _t('Dompet dihapus', 'Wallet deleted');
  String get deleteWalletTitle => _t('Hapus dompet?', 'Delete wallet?');
  String get deleteWalletBody => _t(
        'Dompet ini akan dihapus permanen dan transaksinya ikut terhapus.',
        'This wallet will be permanently deleted along with its transactions.',
      );
  String get warning => _t('Peringatan', 'Warning');
  String get initialBalanceWarning => _t(
        'Mengubah saldo awal akan mengubah seluruh saldo berjalan dompet ini. Lanjutkan?',
        'Changing the initial balance will change this wallet\'s running balance. Continue?',
      );
  String get yesChange => _t('Ya, Ubah', 'Yes, Change');
  String get initialBalanceRequired => _t('Saldo awal wajib diisi', 'Initial balance is required');
  String get initialBalanceNonNegative =>
      _t('Saldo awal tidak boleh negatif', 'Initial balance cannot be negative');
  String get walletMenuSubtitle => _t('Kelola dompet & saldo', 'Manage wallets & balances');

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------
  String get categoriesTitle => _t('Kategori', 'Categories');
  String get categorySingular => _t('Kategori', 'Category');
  String failedLoadCategories(Object e) =>
      _t('Gagal memuat kategori: $e', 'Failed to load categories: $e');
  String get catIncomeLabel => _t('Kategori Pemasukan', 'Income Categories');
  String get catExpenseLabel => _t('Kategori Pengeluaran', 'Expense Categories');
  String nCategories(int count) => _t('$count kategori', '$count categories');
  String get noIncomeCategories => _t('Belum ada kategori pemasukan', 'No income categories yet');
  String get noExpenseCategories =>
      _t('Belum ada kategori pengeluaran', 'No expense categories yet');
  String get createCategoryHint =>
      _t('Buat kategori untuk memudahkan pencatatan', 'Create categories to organize your records');
  String get addCategory => _t('Tambah Kategori', 'Add Category');
  String get editCategory => _t('Ubah Kategori', 'Edit Category');
  String get categoryType => _t('Tipe Kategori', 'Category Type');
  String get categoryName => _t('Nama Kategori', 'Category Name');
  String get categoryNameHint =>
      _t('Nama kategori (contoh: Makan & Minum)', 'Category name (e.g. Food & Drinks)');
  String get saveCategory => _t('Simpan Kategori', 'Save Category');
  String get deleteCategory => _t('Hapus Kategori', 'Delete Category');
  String get categorySaved => _t('Kategori disimpan', 'Category saved');
  String get categoryDeleted => _t('Kategori dihapus', 'Category deleted');
  String get deleteCategoryTitle => _t('Hapus kategori?', 'Delete category?');
  String get deleteCategoryBody => _t(
        'Kategori yang sudah dipakai transaksi akan dinonaktifkan, bukan dihapus permanen.',
        'Categories used by transactions will be deactivated, not permanently deleted.',
      );
  String get statusInactive => _t('Nonaktif', 'Inactive');
  String get statusDefault => _t('Default', 'Default');
  String get categoriesMenuSubtitle =>
      _t('Kelola kategori transaksi', 'Manage transaction categories');

  // ---------------------------------------------------------------------------
  // Profile & settings
  // ---------------------------------------------------------------------------
  String get profileTitle => _t('Profil', 'Profile');
  String get profileNotFound => _t('Profil tidak ditemukan', 'Profile not found');
  String failedLoadProfile(Object e) =>
      _t('Gagal memuat profil: $e', 'Failed to load profile: $e');
  String get yourName => _t('Nama kamu', 'Your name');
  String get name => _t('Nama', 'Name');
  String get save => _t('Simpan', 'Save');
  String get profileSaved => _t('Profil disimpan', 'Profile saved');
  String get logoutConfirm => _t('Yakin ingin keluar dari akun?', 'Are you sure you want to sign out?');
  String get signOut => _t('Keluar', 'Sign Out');
  String get editName => _t('Ubah Nama', 'Edit Name');
  String get verifiedAccount => _t('Akun Terverifikasi', 'Verified Account');
  String get changePhoto => _t('Ubah foto', 'Change photo');
  String get uploadPhoto => _t('Unggah foto', 'Upload photo');
  String get removePhoto => _t('Hapus foto', 'Remove photo');
  String get removePhotoConfirm => _t(
      'Foto profil akan dihapus dan avatar default akan ditampilkan.',
      'Your profile photo will be removed and the default avatar will be shown.');
  String get remove => _t('Hapus', 'Remove');
  String get photoUpdated => _t('Foto profil diperbarui', 'Profile photo updated');
  String get photoRemoved => _t('Foto profil dihapus', 'Profile photo removed');
  String get photoInvalidFormat =>
      _t('Format foto tidak didukung. Gunakan JPG, JPEG, atau PNG.', 'Unsupported photo format. Use JPG, JPEG, or PNG.');
  String get photoTooLarge => _t('Ukuran foto maksimal 2 MB.', 'Maximum photo size is 2 MB.');
  String get photoUploadFailed => _t('Gagal mengunggah foto profil.', 'Failed to upload profile photo.');
  String get photoDeleteFailed => _t('Gagal menghapus foto profil.', 'Failed to remove profile photo.');
  String nWalletsConnected(int count) =>
      _t('$count dompet terhubung', '$count wallet${count == 1 ? '' : 's'} connected');
  String get menu => _t('MENU', 'MENU');
  String get preferences => _t('PREFERENSI', 'PREFERENCES');
  String get settings => _t('Pengaturan', 'Settings');
  String get language => _t('Bahasa', 'Language');
  String get languageIdName => _t('Indonesia', 'Indonesian');
  String get languageEnName => _t('Inggris', 'English');
  String get appearance => _t('Tampilan', 'Appearance');
  String get themeLight => _t('Terang', 'Light');
  String get themeDark => _t('Gelap', 'Dark');
  String get themeSystem => _t('Ikuti Sistem', 'System');
  String get currency => _t('Mata Uang', 'Currency');
  String get rupiahIdr => _t('Rupiah (IDR)', 'Rupiah (IDR)');
  String get email => _t('Email', 'Email');
  String get password => _t('Password', 'Password');

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------
  String get loginWelcome =>
      _t('Kelola keuangan dengan tenang', 'Manage your finances with peace of mind');
  String get registerSubtitle => _t('Buat akun untuk mulai mencatat keuanganmu', 'Create an account to start tracking your finances');
  String get emailHint => _t('contoh@email.com', 'you@example.com');
  String get emailRequired => _t('Email wajib diisi', 'Email is required');
  String get emailInvalid => _t('Format email tidak valid', 'Invalid email format');
  String get passwordRequired => _t('Password wajib diisi', 'Password is required');
  String passwordMin(int n) => _t('Password minimal $n karakter', 'Password must be at least $n characters');
  String passwordMinHint(int n) => _t('Minimal $n karakter', 'At least $n characters');
  String get confirmPassword => _t('Ulangi password', 'Repeat password');
  String get confirmPasswordRequired =>
      _t('Konfirmasi password wajib diisi', 'Password confirmation is required');
  String get passwordMismatch => _t('Password tidak sama', 'Passwords do not match');
  String get signIn => _t('Masuk', 'Sign In');
  String get signUp => _t('Daftar', 'Sign Up');
  String get haveAccount => _t('Sudah punya akun?', 'Already have an account?');
  String get noAccount => _t('Belum punya akun?', 'No account yet?');
  String get alreadyHaveAccount => _t('Sudah punya akun? Masuk', 'Already have an account? Sign in');
  String get noAccountYet => _t('Belum punya akun? Daftar', 'No account yet? Sign up');
  String get registerSuccess =>
      _t('Pendaftaran berhasil! Silakan masuk.', 'Registration successful! Please sign in.');
  String get emailOrPasswordWrong => _t('Email atau password salah', 'Incorrect email or password');
  String get loginTitle => _t('Login', 'Login');
  String get loginGreetingPill => _t('Halo, Senang Melihatmu Lagi!', 'Hi, Good to See You Again!');
  String get loginHeadline => _t('Masuk ke Muno', 'Sign in to Muno');
  String get loginSubtitle =>
      _t('Kelola uangmu dengan terencana setiap hari', 'Manage your money with a plan every day');
  String get emailLabel => _t('Alamat Email', 'Email Address');
  String get emailPlaceholder => _t('nama@muno.id', 'name@muno.id');
  String get passwordLabel => _t('Kata Sandi', 'Password');
  String get passwordPlaceholder => _t('Ketik kata sandi...', 'Enter your password...');
  String get rememberMe => _t('Ingat Saya', 'Remember Me');
  String get forgotPassword => _t('Lupa Sandi?', 'Forgot Password?');
  String get loginNow => _t('Masuk Sekarang', 'Sign In Now');
  String get orSignInWith => _t('atau masuk dengan', 'or sign in with');
  String get continueWithGoogle => _t('Lanjutkan dengan Google', 'Continue with Google');
  String get noAccountMuno => _t('Belum punya akun Muno?', "Don't have a Muno account?");
  String get registerNow => _t('Daftar Sekarang', 'Sign Up Now');
  String get brandFooter => _t('Muno Finance • Versi 2.4.0', 'Muno Finance • Version 2.4.0');
  String get resetPasswordTitle => _t('Atur Ulang Sandi', 'Reset Password');
  String get resetPasswordMessage => _t(
      'Masukkan email akunmu, kami akan mengirim tautan untuk mengatur ulang sandi.',
      'Enter your account email and we will send you a link to reset your password.');
  String get resetPasswordSent => _t(
      'Tautan atur ulang sudah dikirim ke emailmu.', 'A reset link has been sent to your email.');

  // ---- Email verification ----
  String get verifyEmailTitle => _t('Verifikasi Email', 'Verify Email');
  String get verifyEmailHeading => _t('Cek email kamu', 'Check your email');
  String get verifyEmailSubtitle => _t(
      'Kami sudah mengirim link verifikasi sekali pakai ke:',
      'We sent a one-time verification link to:');
  String get verifyEmailInstruction => _t(
      'Buka email lalu klik link verifikasi. Setelah terverifikasi, kamu akan langsung masuk ke dashboard.',
      'Open the email and tap the verification link. Once verified, you will go straight to the dashboard.');
  String get verifyEmailSent => _t('Link verifikasi telah dikirim.', 'Verification link sent.');
  String get verifyEmailResend => _t('Kirim ulang link', 'Resend link');
  String get verifyEmailIHaveVerified => _t('Saya sudah verifikasi', 'I have verified');
  String get verifyEmailNotYet => _t(
      'Email belum terverifikasi. Coba buka link di email kamu, lalu tekan tombol ini lagi.',
      'Email is not verified yet. Open the link in your email, then tap this button again.');
  String get verifyEmailChecking => _t('Memeriksa...', 'Checking...');
  String get verifyEmailUseAnother => _t('Gunakan email lain', 'Use another email');
  String get send => _t('Kirim', 'Send');
  String get googleSignInFailed =>
      _t('Gagal masuk dengan Google. Coba lagi.', 'Google sign-in failed. Please try again.');
  String get googleSignInCancelled =>
      _t('Masuk dengan Google dibatalkan.', 'Google sign-in was cancelled.');

  // ---------------------------------------------------------------------------
  // Account settings
  // ---------------------------------------------------------------------------
  String get account => _t('Akun', 'Account');
  String get accountMenuSubtitle =>
      _t('Kelola informasi dan keamanan akun', 'Manage account information and security');
  String get personalInfo => _t('INFORMASI PRIBADI', 'PERSONAL INFORMATION');
  String get fullName => _t('Nama Lengkap', 'Full Name');
  String get emailAddress => _t('Alamat Email', 'Email Address');
  String get securityAccount => _t('KEAMANAN AKUN', 'ACCOUNT SECURITY');
  String get changePassword => _t('Ubah Password', 'Change Password');
  String get changeEmail => _t('Ubah Email', 'Change Email');
  String get newEmailLabel => _t('Email Baru', 'New Email');
  String get currentPasswordLabel => _t('Password Saat Ini', 'Current Password');
  String get newPasswordLabel => _t('Password Baru', 'New Password');
  String get confirmNewPasswordLabel => _t('Ulangi Password Baru', 'Repeat New Password');
  String get verifyIdentityHint =>
      _t('Masukkan password saat ini untuk melanjutkan.', 'Enter your current password to continue.');
  String get nameSaved => _t('Nama berhasil diperbarui', 'Name updated successfully');
  String get emailVerificationSent => _t(
      'Tautan verifikasi dikirim ke email baru. Email akan berubah setelah diverifikasi.',
      'A verification link was sent to the new email. Your email changes after verification.');
  String get passwordChanged => _t('Password berhasil diperbarui', 'Password updated successfully');
  String get googleAccountNoPassword => _t(
      'Akun ini masuk dengan Google dan tidak punya password. Gunakan reset password lewat email.',
      'This account signed in with Google and has no password. Use password reset via email.');
  String get sendResetLink => _t('Kirim Tautan Reset', 'Send Reset Link');
  String get recentLoginRequired =>
      _t('Sesi kedaluwarsa. Silakan masuk ulang lalu coba lagi.', 'Session expired. Please sign in again and retry.');
  String get passwordTooShort => _t('Password terlalu lemah (minimal 6 karakter)', 'Password too weak (minimum 6 characters)');
  String get forgotPasswordPageTitle => _t('Pemulihan Sandi', 'Password Recovery');
  String get forgotPasswordSubtitle => _t(
      'Masukkan email akunmu. Kami akan mengirim tautan aman untuk membuat sandi baru.',
      'Enter your account email. We will send a secure link to set a new password.');
  String get resetLinkSentTitle => _t('Tautan Terkirim', 'Link Sent');
  String get resetLinkSentBody => _t(
      'Cek kotak masuk (dan folder spam) pada emailmu, lalu ikuti tautan untuk membuat sandi baru.',
      'Check your inbox (and spam folder), then follow the link to create a new password.');
  String get backToLogin => _t('Kembali ke Login', 'Back to Login');
  String get resend => _t('Kirim Ulang', 'Resend');
  String waitSeconds(int seconds) => _t('Kirim ulang dalam ${seconds}dtk', 'Resend in ${seconds}s');
  String get otpNotSupportedNote => _t(
      'Verifikasi email menggunakan tautan aman dari server Firebase (bukan OTP manual), tanpa menyimpan kode di perangkat.',
      'Email verification uses a secure link from the Firebase server (not a manual OTP), without storing codes on the device.');

  // ---------------------------------------------------------------------------
  // Reset financial data
  // ---------------------------------------------------------------------------
  String get resetData => _t('Reset Data', 'Reset Data');
  String get resetDataTitle => _t('Reset Semua Data?', 'Reset All Data?');
  String get resetDataDesc => _t(
      'Seluruh data keuangan Anda, termasuk transaksi, dompet, saldo, dan kategori akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.',
      'All of your financial data, including transactions, wallets, balances, and categories, will be permanently deleted. This action cannot be undone.');
  String get yesResetData => _t('Ya, Reset Data', 'Yes, Reset Data');
  String get resetSecurityTitle => _t('Konfirmasi Keamanan', 'Security Confirmation');
  String get resetSecurityDesc => _t(
      'Ketik RESET untuk mengaktifkan tombol konfirmasi.', 'Type RESET to enable the confirm button.');
  String get resetWordHint => _t('Ketik RESET', 'Type RESET');
  String get resetDataSuccess => _t('Data keuangan berhasil direset.', 'Financial data reset successfully.');
  String get resetDataFailed => _t('Gagal mereset data keuangan.', 'Failed to reset financial data.');

  // ---------------------------------------------------------------------------
  // Transaction form & detail
  // ---------------------------------------------------------------------------
  String get entryNote => _t('ENTRI CATATAN', 'NOTE ENTRY');
  String get updateNote => _t('PERBARUI CATATAN', 'UPDATE NOTE');
  String get reset => _t('Atur Ulang', 'Reset');
  String get transactionDate => _t('Tanggal Transaksi', 'Transaction Date');
  String get saveTransaction => _t('Simpan Transaksi', 'Save Transaction');
  String get editTransaction => _t('Ubah Transaksi', 'Edit Transaction');
  String get enterAmount => _t('Masukkan nominal', 'Enter amount');
  String get amountRequired => _t('Nominal wajib diisi', 'Amount is required');
  String get amountMustBeGreaterThanZero =>
      _t('Nominal harus lebih dari 0', 'Amount must be greater than 0');
  String get noIncomeCategoriesHint =>
      _t('Belum ada kategori pemasukan. Tambahkan di menu Kategori.', 'No income categories yet. Add them in the Categories menu.');
  String get noExpenseCategoriesHint =>
      _t('Belum ada kategori pengeluaran. Tambahkan di menu Kategori.', 'No expense categories yet. Add them in the Categories menu.');
  String get pickCategory => _t('Pilih kategori', 'Pick a category');
  String get pickCategoryTitle => _t('Pilih Kategori', 'Pick Category');
  String get noActiveWalletHint =>
      _t('Belum ada wallet aktif. Tambahkan wallet terlebih dahulu.', 'No active wallets yet. Add a wallet first.');
  String get pickWallet => _t('Pilih wallet', 'Pick a wallet');
  String get selectPlaceholder => _t('(pilih)', '(select)');
  String get sourceWallet => _t('Wallet Asal', 'Source Wallet');
  String get destinationWallet => _t('Wallet Tujuan', 'Destination Wallet');
  String get transferInfoTitle =>
      _t('Pindahkan saldo antar-dompet milikmu dengan mudah.', 'Move balance between your own wallets easily.');
  String get transferInfoDesc => _t(
      'Transfer ini hanya memindahkan saldo antar-dompet milikmu, bukan mengirim uang ke rekening orang lain. Tidak dihitung sebagai pemasukan atau pengeluaran.',
      'This transfer only moves balance between your own wallets, it does not send money to someone else\'s account. It is not counted as income or expense.');
  String get transferSameWallet =>
      _t('Dompet asal dan tujuan tidak boleh sama', 'Source and destination wallets must be different');
  String get transferSelectWallets =>
      _t('Pilih dompet asal dan dompet tujuan', 'Select source and destination wallets');
  String get noteOptional => _t('Catatan (opsional)', 'Note (optional)');
  String get noteHint => _t('Tulis catatan tambahan...', 'Write an additional note...');
  String get transactionSaved => _t('Transaksi disimpan', 'Transaction saved');
  String get transactionUpdated => _t('Transaksi diperbarui', 'Transaction updated');
  String get transactionNotFound => _t('Transaksi tidak ditemukan', 'Transaction not found');
  String get detailTitle => _t('Detail Transaksi', 'Transaction Detail');
  String get noteLabel => _t('Catatan', 'Note');
  String get edit => _t('Edit', 'Edit');
  String get categoryNotFound => _t('Kategori tidak ditemukan', 'Category not found');
  String get walletNotFound => _t('Wallet tidak ditemukan', 'Wallet not found');
  String get deleteTransactionTitle => _t('Hapus transaksi?', 'Delete transaction?');
  String get deleteTransactionBody => _t(
        'Transaksi ini akan dihapus permanen dan saldo wallet akan dihitung ulang.',
        'This transaction will be permanently deleted and wallet balances recalculated.',
      );
  String get transactionDeleted => _t('Transaksi dihapus', 'Transaction deleted');

  // ---------------------------------------------------------------------------
  // Generic actions & confirmations
  // ---------------------------------------------------------------------------
  String get delete => _t('Hapus', 'Delete');
  String get cancel => _t('Batal', 'Cancel');
  String get yesDelete => _t('Ya, Hapus', 'Yes, Delete');
  String get nameRequired => _t('Nama wajib diisi', 'Name is required');
  String nameMin(int n) => _t('Nama minimal $n karakter', 'Name must be at least $n characters');
  String get nameAlreadyUsed => _t('Nama sudah dipakai', 'Name already used');
  String get iconLabel => _t('Ikon', 'Icon');
  String get csvExported => _t('CSV diekspor', 'CSV exported');
  String get noData => _t('Belum ada data', 'No data yet');
  String get allCategories => _t('Semua kategori', 'All categories');
  String get pickMonth => _t('Pilih bulan', 'Pick a month');
  String get expensesByCategory => _t('Pengeluaran per Kategori', 'Expenses by Category');
  String get retry => _t('Coba lagi', 'Retry');
  String get indonesian => languageIdName;
  String get english => languageEnName;
  String get light => themeLight;
  String get dark => themeDark;
  String get system => themeSystem;
  String get amountMustBeGreaterThanZeroZero => amountMustBeGreaterThanZero;
  String deleteWalletConfirmation(String name) =>
      _t('Hapus wallet $name?', 'Delete wallet $name?');
  String deleteCategoryConfirmation(String name) =>
      _t('Hapus kategori $name?', 'Delete category $name?');
  String get deleteTransactionConfirmation => deleteTransactionTitle;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['id', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale.languageCode));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
