/// A payment app whose notifications Savvo may read.
class PaymentApp {
  /// Creates an entry.
  const PaymentApp(this.name, {this.bank});

  /// Display name ("Google Pay").
  final String name;

  /// The bank, for a bank's own app ("HDFC Bank"), else null.
  final String? bank;
}

/// Every allowlisted app's name, for Settings ("Google Pay, PhonePe, …
/// and IDFC FIRST").
String paymentAppNames() {
  final names = {for (final a in paymentApps.values) a.name}.toList();
  return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
}

/// The only apps whose notifications are read, by Android package name.
/// Everything else is ignored by the listener and never stored.
///
/// Keep in sync with `PAYMENT_APPS` in
/// android/app/src/main/kotlin/com/oxvishall/savvo/PaymentNotificationListener.kt.
const paymentApps = <String, PaymentApp>{
  'com.google.android.apps.nbu.paisa.user': PaymentApp('Google Pay'),
  'com.phonepe.app': PaymentApp('PhonePe'),
  'net.one97.paytm': PaymentApp('Paytm'),
  'in.org.npci.upiapp': PaymentApp('BHIM'),
  'in.amazon.mShop.android.shopping': PaymentApp('Amazon Pay'),
  'com.mobikwik_new': PaymentApp('MobiKwik'),
  'com.freecharge.android': PaymentApp('Freecharge'),
  'com.dreamplug.androidapp': PaymentApp('CRED'),
  'money.super.payments': PaymentApp('super.money'),
  'com.naviapp': PaymentApp('Navi'),
  'com.snapwork.hdfc': PaymentApp('HDFC Bank', bank: 'HDFC Bank'),
  'com.sbi.lotusintouch': PaymentApp('YONO SBI', bank: 'SBI'),
  'com.sbi.upi': PaymentApp('BHIM SBI Pay', bank: 'SBI'),
  'com.csam.icici.bank.imobile': PaymentApp('iMobile', bank: 'ICICI Bank'),
  'com.axis.mobile': PaymentApp('Axis Mobile', bank: 'Axis Bank'),
  'com.msf.kbank.mobile': PaymentApp('Kotak', bank: 'Kotak Bank'),
  'com.idfcfirstbank.optimus': PaymentApp(
    'IDFC FIRST',
    bank: 'IDFC First Bank',
  ),
};
