import '../../data/categorize.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';

/// How the money moved, as far as the SMS says.
enum PaymentChannel {
  /// UPI (most payments).
  upi,

  /// IMPS bank transfer.
  imps,

  /// NEFT / RTGS bank transfer.
  neft,

  /// Debit or credit card.
  card,

  /// Cash taken out: ATM, micro-ATM, AEPS.
  atm,

  /// Cash paid in at a branch or deposit machine.
  cashDeposit,

  /// Auto-debit: e-mandate, NACH, ECS, standing instruction.
  mandate,

  /// Anything else.
  other,
}

/// A payment understood from one bank SMS.
class ParsedSms {
  /// Creates a parse result.
  const ParsedSms({
    required this.amountPaise,
    required this.direction,
    required this.payee,
    required this.date,
    required this.channel,
    required this.category,
    required this.confident,
    this.account,
    this.reference,
    this.bank,
    this.balancePaise,
    this.fromBiller = false,
    this.ownTransfer = false,
  });

  /// True when the message itself says the money moved between the user's
  /// own accounts ("Self transfer", "sent to your own account"). Such
  /// payments are left out of totals.
  final bool ownTransfer;

  /// Account balance after this payment ("Avl Bal Rs 12,340.50"), in paise,
  /// when the SMS says it. Used to spot money that left without a message.
  final int? balancePaise;

  /// True when this came from a biller's own receipt (Vi, Airtel, Jio…)
  /// rather than the bank. It counts as money out until the bank's debit
  /// for the same amount shows up; then only the bank's is kept.
  final bool fromBiller;

  /// Amount in paise.
  final int amountPaise;

  /// Debit (spent) or credit (received).
  final Direction direction;

  /// Who was paid or who paid, cleaned up for display.
  final String payee;

  /// When it happened: the SMS date with the time the SMS arrived (SMS
  /// rarely include a time), or the arrival time if no date was found.
  final DateTime date;

  /// UPI, card, IMPS …
  final PaymentChannel channel;

  /// Category guessed from the payee.
  final Category category;

  /// False when the payee or date had to be guessed; such payments are
  /// marked "needs review".
  final bool confident;

  /// Last digits of the account or card, e.g. "4821".
  final String? account;

  /// UPI / IMPS / NEFT reference, used to drop duplicates.
  final String? reference;

  /// Bank name, from the sender ID or the text.
  final String? bank;
}

/// Turns bank SMS into payments, fully on the device, with rules (no AI).
///
/// Designed from public formats of about 45 Indian banks and cards, but
/// written to be bank-agnostic: it looks for a debit/credit verb, a currency
/// amount that isn't a balance or limit, and a payee after words like "to", "at", "from", "UPI/P2M/…".
///
/// Pitfalls it handles: "Avl Bal"/"Avl Limit" amounts, OTPs, failed or
/// declined payments, reminders and future debits ("will be debited"), UPI
/// collect requests, credit-card bill payments (would double count),
/// promotions, messages from phone numbers (often scams), and two-account
/// IMPS messages ("debited … and a/c … credited").
abstract final class SmsParser {
  /// Parses [body] from [sender], received at [received]. Returns null when
  /// the message isn't a completed payment from a bank.
  static ParsedSms? parse({
    required String sender,
    required String body,
    required DateTime received,
  }) {
    if (!isBankSender(sender)) return null;
    return parseText(body: body, received: received, sender: sender);
  }

  /// Like [parse] for a message already known to come from a bank (used to
  /// re-read stored SMS after the rules improve). [sender] only helps name
  /// the bank; [fromBank] says a bank sent it when the sender isn't known
  /// any more.
  static ParsedSms? parseText({
    required String body,
    required DateTime received,
    String sender = '',
    bool fromBank = false,
  }) {
    final text = plainLetters(body)
        .replaceAll(RegExp(r'\s+'), ' ')
        // "Rs.1100credited" (Federal Bank).
        .replaceAllMapped(_gluedVerb, (m) => '${m[1]} ${m[2]}')
        .trim();
    final lower = text.toLowerCase();
    final biller = _billerReceipt(text, lower, received, sender);
    if (biller != null) return biller;
    if (_rejects.any((r) => r.hasMatch(lower))) return null;
    if (isCardBillPayment(lower)) return null;

    // Billers and shops (Vi, Airtel, Swiggy…) text their own receipts
    // ("payment … successfully credited to Vi Payments"). The bank's SMS
    // already logs that payment, so a message only counts when it comes
    // from a known bank or talks about the user's account or card.
    if (!fromBank &&
        bankName(sender, '') == null &&
        !_mentionsAccount.hasMatch(lower)) {
      return null;
    }
    final direction = _direction(lower);
    if (direction == null) return null;
    if (direction == Direction.credit && _creditedElsewhere.hasMatch(lower)) {
      return null;
    }
    final amount = _amount(text);
    if (amount == null || amount <= 0) return null;

    final channel = _channel(lower, direction);
    final found = switch (channel) {
      PaymentChannel.atm => 'Cash withdrawal',
      PaymentChannel.cashDeposit => 'Cash deposit',
      _ => _payee(text, direction),
    };
    final payee = found ?? _fallbackPayee(channel, direction);
    final parsedDate = _date(text);
    final date = _combine(parsedDate, received);

    final category = const Categorizer().categorize(
      found ?? '',
      direction: direction,
      text: text,
    );

    return ParsedSms(
      amountPaise: amount,
      direction: direction,
      payee: payee,
      date: date,
      channel: channel,
      category: category,
      confident: found != null && parsedDate != null,
      account: accountIn(text),
      reference: _reference(text),
      bank: bankName(sender, text),
      balancePaise: balanceIn(text),
    );
  }

  /// SBI Card writes some words in look-alike maths letters ("𝗌𝗉𝖾𝗇𝗍 𝗈𝗇
  /// 𝗒𝗈𝗎𝗋 𝖢𝖺𝗋𝖽"), which no rule would match. Turns them into plain ones.
  static String plainLetters(String text) {
    if (!text.runes.any(_isMathsLetter)) return text;
    return String.fromCharCodes([
      for (final c in text.runes)
        if (c >= 0x1D7CE && c <= 0x1D7FF)
          0x30 + (c - 0x1D7CE) % 10
        else if (c >= 0x1D400 && c <= 0x1D6A3)
          (c - 0x1D400) % 52 < 26
              ? 0x41 + (c - 0x1D400) % 52
              : 0x61 + (c - 0x1D400) % 52 - 26
        else
          c,
    ]);
  }

  static bool _isMathsLetter(int c) => c >= 0x1D400 && c <= 0x1D7FF;

  static final _gluedVerb = RegExp(
    r'(\d)(credited|debited)\b',
    caseSensitive: false,
  );

  // ---- Sender -------------------------------------------------------------

  /// True for business sender IDs like "AX-HDFCBK-S" or "SBIUPI"; false for
  /// phone numbers (personal or scam messages).
  static bool isBankSender(String sender) {
    final h = _header(sender);
    return RegExp(r'^[A-Z][A-Z0-9]{3,8}$').hasMatch(h) &&
        RegExp('[A-Z]{3}').hasMatch(h);
  }

  /// Bank name from the sender ID (preferred) or the message text.
  static String? bankName(String sender, String text) {
    final h = _header(sender);
    for (final e in _senderBanks.entries) {
      if (h.contains(e.key)) return e.value;
    }
    final t = text.toLowerCase();
    for (final e in _textBanks.entries) {
      if (RegExp('(?<![\\w@])${RegExp.escape(e.key)}').hasMatch(t)) {
        return e.value;
      }
    }
    return null;
  }

  /// "AX-HDFCBK-S" → "HDFCBK": drops the operator prefix and the TRAI
  /// category suffix (-S service, -T transactional, -P, -G).
  static String _header(String sender) {
    var h = sender.trim().toUpperCase();
    h = h.replaceFirst(RegExp(r'^[A-Z]{2}-'), '');
    h = h.replaceFirst(RegExp(r'-[STPG]$'), '');
    return h;
  }

  static const _senderBanks = {
    'HDFC': 'HDFC Bank',
    'SBICRD': 'SBI Card',
    'SBICARD': 'SBI Card',
    'SBI': 'SBI',
    'ICICI': 'ICICI Bank',
    'AXIS': 'Axis Bank',
    'KOTAK': 'Kotak Bank',
    'PNB': 'PNB',
    'BOB': 'Bank of Baroda',
    'BARODA': 'Bank of Baroda',
    'CANBNK': 'Canara Bank',
    'CANARA': 'Canara Bank',
    'UNION': 'Union Bank',
    'UBOI': 'Union Bank',
    'IDFC': 'IDFC First Bank',
    'YESB': 'Yes Bank',
    'INDUS': 'IndusInd Bank',
    'FEDBNK': 'Federal Bank',
    'FEDERAL': 'Federal Bank',
    'PAYTM': 'Paytm Payments Bank',
    'PYTM': 'Paytm Payments Bank',
    'AIRBNK': 'Airtel Payments Bank',
    'AIRTELB': 'Airtel Payments Bank',
    'IPPB': 'India Post Payments Bank',
    'AUBANK': 'AU Small Finance Bank',
    'CENTBK': 'Central Bank of India',
    'IOB': 'Indian Overseas Bank',
    'BOIIND': 'Bank of India',
    'KVB': 'Karur Vysya Bank',
    'RBL': 'RBL Bank',
    'WBSCB': 'West Bengal State Co-operative Bank',
    'SCB': 'Standard Chartered',
    'CITI': 'Citibank',
    'HSBC': 'HSBC',
    'DBS': 'DBS Bank',
    'INDBNK': 'Indian Bank',
    'IDBI': 'IDBI Bank',
    'SIBSMS': 'South Indian Bank',
    'CUBANK': 'City Union Bank',
    'KBLBNK': 'Karnataka Bank',
    'TMBANK': 'Tamilnad Mercantile Bank',
    'UCOBNK': 'UCO Bank',
    'DHANBK': 'Dhanlaxmi Bank',
    'PSBANK': 'Punjab & Sind Bank',
    'MAHABK': 'Bank of Maharashtra',
    'AMEX': 'American Express',
    'BDNSMS': 'Bandhan Bank',
    'EQUTAS': 'Equitas Small Finance Bank',
    'JKBANK': 'J&K Bank',
    'NSDLPB': 'NSDL Payments Bank',
    'ONECRD': 'OneCard',
    'SARBNK': 'Saraswat Bank',
    'SLICE': 'slice',
    'SVCBNK': 'SVC Bank',
  };

  static const _textBanks = {
    'hdfc bank': 'HDFC Bank',
    'icici bank': 'ICICI Bank',
    'axis bank': 'Axis Bank',
    'kotak': 'Kotak Bank',
    'sbi': 'SBI',
    'paytm payments bank': 'Paytm Payments Bank',
    ':ppbl': 'Paytm Payments Bank',
    'canarabank': 'Canara Bank',
    'indusind bank': 'IndusInd Bank',
    'yes bank': 'Yes Bank',
    'idfc first': 'IDFC First Bank',
    'bandhan bank': 'Bandhan Bank',
    'equitas': 'Equitas Small Finance Bank',
    'jk bank': 'J&K Bank',
    'nsdlpb': 'NSDL Payments Bank',
    'onecard': 'OneCard',
    'saraswat bank': 'Saraswat Bank',
    'slice a/c': 'slice',
    'slice bank': 'slice',
    'stanchart': 'Standard Chartered',
    'suryoday': 'Suryoday Small Finance Bank',
    'svc bank': 'SVC Bank',
  };

  // ---- Not a completed payment --------------------------------------------

  static final _rejects = [
    RegExp(r'\botp\b|one[- ]time password|verification code|\bcvv\b'),
    RegExp(r'\b(failed|declined|unsuccessful|could not be|was not)\b'),
    RegExp(r'will be (debited|deducted|charged|auto)'),
    RegExp(r'\bis due\b|\bdue (on|by)\b|minimum amount|total amount due'),
    RegExp(r'\breminder\b|\bstatement\b'),
    RegExp(
      r'requested (money|rs|inr)|collect request|has requested|payment request',
    ),
    RegExp(r'pre-?approved|\bloan offer\b|apply now|\bget up ?to\b|\bwin\b'),
    // But "debited … against recurring e-mandate registered by you" is one.
    RegExp(
      r'mandate .{0,40}(registered(?! by you)|created|set up|successfully)',
    ),
    // A mandate the bank has only been asked to process.
    RegExp(r'\bnach mandate\b.{0,160}\breceived\b'),
    // Only at the start: "debited … Duplicate request not processed" is one.
    RegExp(r'^auto ?debit of\b.{0,120}\bnot processed\b|^refund initiated\b'),
    // Offers: "Convert Rs.3000 spent on your card to EMI", "Get a Personal
    // Loan up to Rs 10 lakh credited to your account". Only at the start:
    // banks also add them after a real payment.
    RegExp(r'^.{0,45}\bconvert (your|rs|inr|₹)'),
    RegExp(r'^(get|avail|need)\b.{0,30}\bloan\b'),
    // "your NEFT transaction … has been credited to the beneficiary": the
    // other side of a transfer the bank already texted about.
    RegExp(r'\b(neft|rtgs|imps) transaction with ref.{0,90} credited to the\b'),
    // "auto pay facility has been activated on your card for Rs. 75000.00":
    // the most it may take later, not a payment.
    RegExp(r'\bauto ?pay\b.{0,40}\b(activated|registered|enabled|set up)\b'),
    RegExp(r'thank you for (the |your )?payment'),
    // "will be credited to your Vi account": a biller's balance, not ours.
    RegExp(r'will be (credited|updated|reflected) (to|in) your \w+ account'),
  ];

  /// True when [lower] (lowercased text) is a card's receipt for its bill
  /// being paid ("Payment of Rs 5,000 received towards your credit card
  /// ending 0329"). That money already left as the bank debit or the
  /// payment app's "Paid … to HDFC Credit Card", so the receipt would add
  /// it again as money in. Used for both bank SMS and app notifications.
  static bool isCardBillPayment(String lower) =>
      _cardBillPayment.any((r) => r.hasMatch(lower));

  static final _cardBillPayment = [
    // "Payment of INR 1500.0 received for CanaraBank CreditCard 4321",
    // "Payment of Rs 1,317.80 received for your BOBCARD ending 2844".
    RegExp(
      r'payment of .{0,30}\breceived (for|on|towards)\b.{0,30}'
      r'(credit ?card|card ending)\b',
    ),
    RegExp(
      r'(payment|amount) of .{0,40}(received|credited) towards your .{0,40}card',
    ),
    RegExp(r'received towards your .{0,40}card'),
    // "We have received payment against your OneCard for Rs. 9,000".
    RegExp(r'received payment against your .{0,20}card\b'),
    RegExp(r'payment .{0,40}towards .{0,40}\bcredit card\b'),
    RegExp(
      r'payment .{0,60}(received|credited|processed|successful).{0,60}'
      r'\bcredit card\b',
    ),
    RegExp(
      r'\bcredit card\b.{0,60}payment .{0,30}(received|credited|processed)',
    ),
  ];

  /// The user's *bank* account or card: "A/c XX1234", "acct", "bank
  /// account", "card ending 1234", a masked number. A biller's "your Vi
  /// account" doesn't count.
  static final _mentionsAccount = RegExp(
    r'\b(a/?c|acct|upi/p2[am])\b|\bbank (a/?c|account)\b'
    r'|\b(account|card|wallet)\b[^.]{0,20}?(x{2,}|\*+ ?|ending\s*)\d'
    r'|\baccount no\. ending with \d|\bcc \d{4}\b'
    r'|\bx{2,}\d|\*\d{3,}|\bfrom [a-z]+-\d{4} via upi\b',
  );

  /// Money credited to someone else (a biller), not to the user:
  /// "credited to Vi Payments", "credited to Airtel". "credited to HDFC
  /// Bank A/c XX12" is the user's own account and passes.
  static final _creditedElsewhere = RegExp(
    r'credited (to|in) (?!(your|ur|you|a/?c|acc|acct|account|card|wallet|sb|'
    r'savings|beneficiary)\b)(?![x*]+\d)'
    r'(?!.{0,30}\b(a/?c|acct|account|card|wallet)\b)[a-z]',
  );

  // ---- Biller receipts --------------------------------------------------------

  /// "Your payment via Vi Auto Pay for Rs.532.18 was successful", "Your
  /// recharge of Rs.349 for Jio number … was successful": a bill paid.
  static final _billerPaid = RegExp(
    r'your (payment|recharge|bill payment) (via|of|for|towards|to)\b.{0,100}?'
    r'\b(was|is|has been) (successful(ly)?|received|processed|completed)',
  );

  static final _billerNames = [
    RegExp(
      r'\bvia ([a-z][\w&]*(?: [a-z][\w&]*)?) (?:auto ?pay|app|upi)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\bfor ([a-z][\w&]*) (?:postpaid|prepaid|mobile|number|broadband|dth|'
      r'fastag|electricity|bill)\b',
      caseSensitive: false,
    ),
    RegExp(r'credited to ([a-z][\w&]*) payments', caseSensitive: false),
  ];

  /// A bill or recharge the biller confirms was paid, as money out. The bank
  /// may not text about AutoPay or card charges, so this is sometimes the
  /// only record; the importer drops it when the bank's debit turns up.
  static ParsedSms? _billerReceipt(
    String text,
    String lower,
    DateTime received,
    String sender,
  ) {
    if (!_billerPaid.hasMatch(lower)) return null;
    final amount = _amount(text);
    if (amount == null || amount <= 0) return null;
    String? name;
    for (final r in _billerNames) {
      final m = r.firstMatch(text);
      if (m != null) {
        name = m.group(1)!.trim();
        break;
      }
    }
    final payee = name == null
        ? 'Bill payment'
        : (name.length <= 3 ? name : _titleCase(name));
    return ParsedSms(
      amountPaise: amount,
      direction: Direction.debit,
      payee: payee,
      date: _combine(_date(text), received),
      channel: lower.contains('auto')
          ? PaymentChannel.mandate
          : PaymentChannel.other,
      category: Category.bills,
      confident: name != null,
      reference: _reference(text),
      fromBiller: true,
    );
  }

  /// True when [body] is a biller's own "payment successful" receipt.
  static bool isBillerReceipt(String body) =>
      _billerPaid.hasMatch(body.toLowerCase());

  // ---- Direction ------------------------------------------------------------

  /// Words that say for sure which way the money went.
  static final _strongDebit = RegExp(
    r'\b(debited|debit alert|has a debit|amt deducted|deducted|withdrawn'
    r'|withdrawal|spent)\b',
  );
  static final _strongCredit = RegExp(
    r'\b(credited|credit alert|has a credit|deposited|refunded|refund'
    r'|reversed|reversal)\b',
  );

  /// Words that usually say it, but appear on both sides ("sent").
  static final _weakDebit = RegExp(
    r'\b(sent|paid|txn of|transaction of|purchase|payment of|transferred)\b',
  );
  static final _weakCredit = RegExp(r'\b(received|receive)\b');

  /// Money that came *to* the user, even though a debit-sounding verb comes
  /// first: "John has sent you Rs 500", "Rs 500 sent to your a/c",
  /// "Rs 500 debited earlier has been reversed".
  static final _toYou = RegExp(
    r'\b(sent|paid|transferred|deposited|added)\s+(you|to you)\b'
    r'|\b(sent|paid|transferred|deposited|added)\b.{0,40}?\b(to|in|into)\s+'
    r'(your|ur)\s+(a/?c|acc|account|wallet)'
    r'|\b(reversed|refunded|reversal|refund)\b.{0,40}\b(to|in|into)\s+(your|ur)\b'
    r'|\bhas been (reversed|refunded)\b'
    r'|\bcash deposit transaction of\b'
    r'|\binterest\b.{0,25}\bpaid on your\b.{0,20}\b(deposit|savings|fd|rd)\b'
    r"|\byou['’]ve got (?:rs\.?|inr|₹)\s*[\d,.]+ from\b",
  );

  /// The other way round: "Anita R has received Rs 6000 from your A/c".
  static final _fromYou = RegExp(
    r'\bhas received\b.{0,60}\bfrom (your|ur) (a/?c|acc|account)\b',
  );

  /// Matches the short way many banks write it, "Dr." or "Cr.", but only
  /// beside the account and an amount, since "Dr." is also a doctor and
  /// "27,000.00 CR" is a balance:
  /// - "Acct XXX123 Dr. INR 180.00", "A/c*1234 Dr Rs166.00" (Canara, Union);
  /// - "Rs.80.00 Dr. from A/c XX1234" (Bank of Baroda);
  /// - "UPI debit:Rs.599.00" (South Indian Bank);
  /// - "Debit INR 500.00 Axis Bank A/c 1234", "Dr INR 10.00 - AU A/c X123";
  /// - "Account No. XX1234 CREDIT with amount Rs. 500" (India Post);
  /// - "an NEFT credit of INR 900.00 in your account" (Standard Chartered).
  static RegExp _short(String mark, String word, String side) => RegExp(
    r'\b(?:a/?c|acct|account|card)\b.{0,30}?\b'
    '$mark'
    r'\b\.?\s*(?:(?:by|for|with|of)\s+)?(?:rs|inr|₹)[\s.:]*\d'
    r'|(?:\brs\.?|\binr|₹)\s*:?\s*[\d,]+(?:\.\d+)?\s*'
    '$mark'
    r'\b\.?\s*'
    '$side'
    r'\s+(?:your |ur )?(?:a/?c|acct|account)\b'
    '|\\b$word'
    r'\s*:\s*(?:rs|inr|₹)'
    '|^(?:$mark|$word)'
    r'\s+(?:rs\.?|inr|₹)\s*[\d,.]+\s.{0,30}?\b(?:a/?c|acct|account)\b'
    '|\\b(?:a/?c|acct|account)\\b.{0,30}?\\b$word with amount (?:rs|inr|₹)'
    '|\\b$word of (?:rs\\.?|inr|₹)'
    r'\s*[\d,.]+ (?:in|to|from) (?:your|ur)\b',
  );
  static final _shortDebit = _short('dr', 'debit', 'from');
  static final _shortCredit = _short('cr', 'credit', '(?:to|in)');

  /// Payments that never say "debited" or "spent":
  /// - "Thank you for using HSBC Debit Card XX12 for INR 305.00 at …";
  /// - "Your HSBC creditcard xx1234 used at … for INR 305.00";
  /// - "transaction number 1234 for Rs.383.00 by SBI Debit Card … done at …";
  /// - "Payment Successful! Rs. 500 from A/c **1234 to …" (HDFC);
  /// - "You've fueled up for Rs. 200.00 at … on card ending XX1234" (OneCard).
  static final _used = RegExp(
    r'\bthank you for using\b.{0,40}\bcard\b.{0,80}?(?:\brs\b|\binr\b|₹)'
    r'|\bcredit ?card \S+ used (?:at|for)\b'
    r'|\btransaction number \S+ for (?:rs|inr|₹).{0,20}? by .{0,30}?\bcard\b'
    r'|\bpayment successful\W+(?:rs\.?|inr|₹)\s*[\d,.]+ from (?:a/c|your)\b'
    r'|(?:\brs\.?|\binr|₹)\s*[\d,.]+ (?:at|on) .{1,60}? on card ending\b',
  );

  /// Decides debit or credit:
  /// 1. Money sent *to the user* or reversed back → credit; received by
  ///    someone else *from the user* → debit.
  /// 2. Otherwise the first strong word wins ("debited … ; NETFLIX
  ///    credited" and "debited … and a/c … credited" are debits).
  /// 3. Otherwise the first short one: "Dr." or "Cr." (see [_short]).
  /// 4. Otherwise a card or account that was used is a debit (see [_used]).
  /// 5. Otherwise the first weak word wins ("Sent Rs.500 From …").
  static Direction? _direction(String lower) {
    if (_fromYou.hasMatch(lower)) return Direction.debit;
    if (_toYou.hasMatch(lower)) return Direction.credit;
    final strong = _first(_strongDebit, _strongCredit, lower);
    return strong ??
        _first(_shortDebit, _shortCredit, lower) ??
        (_used.hasMatch(lower) ? Direction.debit : null) ??
        _first(_weakDebit, _weakCredit, lower);
  }

  static Direction? _first(RegExp debit, RegExp credit, String lower) {
    final d = debit.firstMatch(lower)?.start;
    final c = credit.firstMatch(lower)?.start;
    if (d == null && c == null) return null;
    if (c == null || (d != null && d < c)) return Direction.debit;
    return Direction.credit;
  }

  // ---- Amount ---------------------------------------------------------------

  /// "Rs. 250.00", "INR 1,250", "₹40", "Rs:100.00" (Union Bank) and
  /// "Rs..50", fifty paise (UCO Bank).
  static const _rupees =
      r'(?:\brs\.?|\binr|₹)\s*:?\s*'
      r'(\d[\d,]*(?:\.\d{1,2})?|\.\d{1,2}(?!\d))';
  static final _money = RegExp(_rupees, caseSensitive: false);
  static final _balanceBefore = RegExp(
    r'((bal|balance|limit|lmt|outstanding|avl|avbl|avlb|available|due)'
    // "Avl Bal in your A/c is Rs.2,992.54".
    r'|\bbal(ance)? in (your|ur) (a/?c|account)( [x*]+\d+)? is)\W*$',
    caseSensitive: false,
  );
  static final _bareAmount = RegExp(
    r'(?:debited|credited)\s+(?:by|for|with)\s+([\d,]+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  /// First currency amount in [text] that isn't a balance or limit, in
  /// paise. Shared with the payment-app notification parser.
  static int? amountIn(String text) => _amount(text);

  /// Balance after the payment: "Avl Bal Rs.12,340.50", "Available balance
  /// is INR 5,000", "Bal:1234.00". Limits ("Avl Lmt") are not balances.
  static int? balanceIn(String text) {
    for (final r in _balances) {
      final m = r.firstMatch(text);
      if (m != null) return _toPaise(m.group(1)!);
    }
    return null;
  }

  static final _balances = [
    RegExp(
      // Also "AvlBal:Rs5000.00" (Bank of Baroda), but not "Avl Bal
      // unavailable. Service charge Rs.10.00".
      r'(?:\b|\bavl)(?:bal|balance)\b(?!\s*(?:un|not )available)[^₹\d]{0,30}?'
      '$_rupees',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(?:bal|balance)\b\s*(?:is\s*)?[:-]\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    ),
  ];

  /// First currency amount that isn't a balance or limit, in paise.
  static int? _amount(String text) {
    for (final m in _money.allMatches(text)) {
      final before = text.substring(m.start < 45 ? 0 : m.start - 45, m.start);
      if (_balanceBefore.hasMatch(before)) continue;
      final v = _toPaise(m.group(1)!);
      if (v != null && v > 0) return v;
    }
    final bare = _bareAmount.firstMatch(text);
    return bare == null ? null : _toPaise(bare.group(1)!);
  }

  static int? _toPaise(String s) {
    final v = double.tryParse(s.replaceAll(',', ''));
    return v == null ? null : (v * 100).round();
  }

  // ---- Payee ----------------------------------------------------------------

  /// Where a payee name ends. The dot of an initial or a title ("M. K.
  /// STORES", "DR. ANITA") isn't an end; "KUMAR STORE.RRN 6291…" is.
  static const _stop =
      r'(?=\s+(?:on|at|via|ref|refno|ref no|upi|imps|neft|not you|avl|avbl'
      r'|bal|info|if|using|by|in your|has been|is|was|thru|through|for'
      r'|call|sms|whatsapp|from (?:upi|your|a/?c))\b'
      r'|\s*[;(]|(?<!\b(?:[a-z]|dr|mr|mrs|ms|sri|smt|st))\.\s|\.$|,'
      r'|\s*\.(?:rrn|ref|avl|bal|upi|not)\b[\s:]|/(?:upi|imps|neft)\b|$)';

  /// "UPI/P2M/6000…/KUMAR STORE", "UPI/DR/D1230…/Kumar Store Value 16-NOV"
  /// (Bandhan), "INB/1234…/KUMAR STORE. Avl Bal" (Axis). The next part is
  /// sometimes another number, not a name.
  static final _slashPayee = RegExp(
    r'\b(?:upi/p2[ma]|upi/(?:dr|cr)|inb|neft(?:/p2a)?)/[a-z]{0,6}\d{6,}/'
    r'(?![a-z]{0,5}\d{3,}\b)([^/]+?)'
    r'(?=\s+(?:not you|avl|whatsapp|value|for (?:inr|rs))\b'
    r'|\s+on\s+\d|\s*\(|\.\s|/|$)',
    caseSensitive: false,
  );

  /// ICICI's "Info ACH*KUMAR FINANCE*778", "InfoBIL*Auto Loan.Avl Bal" and
  /// "Info NEFT-ABCD0001-ANITA R.".
  static final _infoPayee = RegExp(
    r'\binfo:?\s?(?:(?:n?ach|bil|inf)\*(?:\d+\*)?|neft-\w+-)([a-z][^.*]+)',
    caseSensitive: false,
  );

  static final _debitPayees = [
    _slashPayee,
    _infoPayee,
    // "INR 56.00 spent on YES BANK Card X1234 @UPI_KUMAR STORE 24-08-2026".
    RegExp(r'@upi_(.+?)(?=\s+\d{1,2}-|$)', caseSensitive: false),
    // "Card no. XX1234 12-10-26 14:30:15 IST Kumar Store Avl Limit" (Axis).
    RegExp(
      r'\bcard no\.? ?[x*]+\d+ (?:inr [\d,.]+ )?\d{2}-\d{2}-\d{2,4} '
      r'\d{2}:\d{2}:\d{2}(?: ist)? (.+?)(?=\s+avl\b)',
      caseSensitive: false,
    ),
    // "debited from A/c no. XX1234 on KUMAR STORE 04-11-2026" (Axis).
    RegExp(
      r'\ba/?c no\.? ?[x*]+\w* on (?!\d)(.+?)(?=\s+\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    ),
    // "Rs. 109.40 at Kumar Store, Chennai on card ending XX1234" (OneCard).
    RegExp(
      r'(?:\brs\.?|\binr|₹)\s*[\d,.]+ (?:at|on) ([^,]+?)'
      r'(?=(?:, [^,]{1,40})? on card ending\b)',
      caseSensitive: false,
    ),
    // "spent on Kumar Store Suryoday SFB CC 1111".
    RegExp(r'\bspent on (.+?) suryoday sfb cc\b', caseSensitive: false),
    // "Details: Merchant: KUMARSTREAM SiHub ID: …" (SBI Card).
    RegExp(
      r'\bmerchant:\s*(.+?)(?=\s+(?:sihub|trxn|date)\b|$)',
      caseSensitive: false,
    ),
    // "; KUMAR STORE credited", also after a balance (IDBI).
    RegExp(
      r';\s*(?:bal\s+(?:rs\.?|inr|₹)\s*[\d,.]+\s+)?(.+?) credited',
      caseSensitive: false,
    ),
    // "by MB 6291000043 KUMAR STORE, Bal …" (Union Bank).
    RegExp(r'\bby\s+mb\s+\d{6,}\s+(.+?)' + _stop, caseSensitive: false),
    // "payment of INR 199.00 for Netflix", "txn of ₹882.00 at Kumar Cafe".
    RegExp(
      r'\b(?:payment|txn|transaction|purchase)\s+of\s+(?:rs\.?|inr|₹)\s*'
      r'[\d,.]+\s+(?:for|at|to)\s+(?!vpa\b)(.+?)'
      '$_stop',
      caseSensitive: false,
    ),
    RegExp(r'\s-\s?(?!sbi\b)([a-z][a-z ]+?)\.\s*avl', caseSensitive: false),
    RegExp(
      r'\b(?:trf|transfer|sent|paid|payment)\s+to\s+(?:vpa\s+)?(.+?)' + _stop,
      caseSensitive: false,
    ),
    RegExp(r'\bto[\s:]\s*(?:vpa\s+)?(.+?)' + _stop, caseSensitive: false),
    RegExp(r'\bat\s+(.+?)' + _stop, caseSensitive: false),
    RegExp(
      r'\btowards\s+(?!rs\b|inr\b|neft\b|imps\b|upi\b|\d)(.+?)' + _stop,
      caseSensitive: false,
    ),
    RegExp(r'\bon\s+\d[\w/-]+\s+on\s+(.+?)' + _stop, caseSensitive: false),
    RegExp(
      r'\bfor\s+(?!rs\b|inr\b|neft\b|imps\b|rtgs\b|upi\b|txn\b|s\.?i\b|\d)(.+?)'
      '$_stop',
      caseSensitive: false,
    ),
  ];

  static final _creditPayees = [
    _slashPayee,
    _infoPayee,
    // "as NEFT from CHAS A/c ***1234 of Anita R ." (HSBC).
    RegExp(r'\bfrom \w+ a/c \S+ of (.+?)(?=\s?\.|$)', caseSensitive: false),
    RegExp(r'linked to mobile [\dx]+-(.+?)\s*\(', caseSensitive: false),
    // "by a/c linked to VPA kumar.store@fakebank" (Indian Bank).
    RegExp(r'linked to vpa\s+(\S+@\S+)', caseSensitive: false),
    RegExp(r'\bby\s+mb\s+\d{6,}\s+(.+?)' + _stop, caseSensitive: false),
    RegExp(r'info-\s*(?:[a-z]+/)?(.+?)' + _stop, caseSensitive: false),
    RegExp(
      r'\bfrom\s+(?:vpa\s+)?(?!your\b|a/c\b|ac\b)(.+?)' + _stop,
      caseSensitive: false,
    ),
    RegExp(
      r'\bby\s+(?!transfer\b|upi\b|imps\b|neft\b|a/c\b)(.+?)' + _stop,
      caseSensitive: false,
    ),
  ];

  static String? _payee(String text, Direction direction) {
    final patterns = direction == Direction.debit
        ? _debitPayees
        : _creditPayees;
    for (final p in patterns) {
      for (final m in p.allMatches(text)) {
        final cleaned = _cleanPayee(m.group(1)!);
        if (cleaned != null) return cleaned;
      }
    }
    return null;
  }

  /// Names the parser uses when a message names no one ("UPI payment").
  /// A real name found later (newer rules, the app notification) replaces
  /// these.
  static const fallbackPayees = {
    'UPI payment',
    'UPI received',
    'Card payment',
    'Bank transfer',
    'Bank transfer received',
    'Payment',
    'Money received',
    'Auto-debit',
  };

  /// Tidies a payee captured from a bank SMS or app notification ("VPA
  /// raju.tea@okaxis" → "Raju Tea"); null if it isn't a name.
  static String? cleanPayee(String raw) => _cleanPayee(raw);

  /// True for a payee older rules saved that isn't a name: an amount
  /// ("Rs.125.00") or one with the rest of the message stuck to it
  /// ("KUMAR STORE.RRN 6291… .Avl", "Kumar Store/UPI:6291…").
  /// Only what those rules could produce, so a name the user chose is safe.
  static bool isGarbled(String payee) => RegExp(
    r'^(rs\.?|inr|₹)\s*([\d.,]|$)|^bal (rs|inr)\b|^an? a/c linked\b'
    r'|\.\s?(rrn|ref|avl)\b|/upi:',
    caseSensitive: false,
  ).hasMatch(payee);

  static final _notAPayee = RegExp(
    r'^(?:(?:your|you|a/?c|ac|acct|account|block|bank|the|us|this|date|customer)\b|\d)'
    // "credited by Rs 125.00", "by an A/C linked to…", "by Mob Bk ref no",
    // "by UCO-UPI".
    r'|^(?:rs\.?|inr|₹)\s*(?:[\d.,]|$)|^an? a/?c\b|^mob bk\b|^\w{2,5}-upi$'
    r'|call|sms|dispute|report|^[\dx*\s-]+$'
    // "SMS BLOCK … to +9190…", "Call … for help", "… for assistance - Bank".
    r'|^\+\d|^help$|^assistance\b',
    caseSensitive: false,
  );

  /// Tidies a captured payee; returns null if it isn't one.
  static String? _cleanPayee(String raw) {
    var s = raw.trim().replaceAll(RegExp(r'[\s.,:;-]+$'), '');
    s = s.replaceFirst(RegExp(r'^[\s*•.,:;-]+'), '');
    s = s.replaceFirst(
      RegExp(
        r'^(?:(?:vpa|payee|linked(?=\s+\S+@))\s+|upi-\d{6,}-)',
        caseSensitive: false,
      ),
      '',
    );
    if (s.contains('@')) s = _fromVpa(s);
    s = s.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length < 2 || s.length > 48 || _notAPayee.hasMatch(s)) return null;
    final isShouty = s == s.toUpperCase() || s == s.toLowerCase();
    return isShouty ? _titleCase(s) : s;
  }

  /// "swiggy.in@axisbank" → "swiggy", "amit.k@okicici" → "amit k".
  static String _fromVpa(String vpa) {
    var name = vpa.split('@').first;
    name = name.replaceFirst(RegExp(r'\.(in|com|co)$'), '');
    return name
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .replaceAll(RegExp(r'\d{6,}'), '')
        .trim();
  }

  static String _titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  static String _fallbackPayee(PaymentChannel c, Direction d) => switch (c) {
    PaymentChannel.upi => d == Direction.debit ? 'UPI payment' : 'UPI received',
    PaymentChannel.card => 'Card payment',
    PaymentChannel.mandate => 'Auto-debit',
    PaymentChannel.imps || PaymentChannel.neft =>
      d == Direction.debit ? 'Bank transfer' : 'Bank transfer received',
    _ => d == Direction.debit ? 'Payment' : 'Money received',
  };

  // ---- Channel, account, reference ------------------------------------------

  static PaymentChannel _channel(String lower, Direction direction) {
    if (direction == Direction.debit && Categorizer.isCashWithdrawal(lower)) {
      return PaymentChannel.atm;
    }
    if (direction == Direction.credit &&
        RegExp(
          r'cash\s*dep|\bcdm\b|deposited (by|in) cash|by cash\b'
          r'|\bcash\b.{0,25}\bdeposited\b',
        ).hasMatch(lower)) {
      return PaymentChannel.cashDeposit;
    }
    if (RegExp(
      r'mandate|\bnach\b|\becs\b|autopay|auto-debit|standing instruction',
    ).hasMatch(lower)) {
      return PaymentChannel.mandate;
    }
    if (RegExp(r'\bupi\b|upi/|@\w').hasMatch(lower)) return PaymentChannel.upi;
    if (lower.contains('imps')) return PaymentChannel.imps;
    if (RegExp(r'\bneft\b|\brtgs\b').hasMatch(lower)) {
      return PaymentChannel.neft;
    }
    if (RegExp(r'\bcard\b').hasMatch(lower)) return PaymentChannel.card;
    return PaymentChannel.other;
  }

  static final _accounts = [
    // HSBC masks the middle: "A/c 074-260***-006".
    RegExp(r'\ba/c \d{3}-\d{3}\*+-(\d{3})\b', caseSensitive: false),
    // "A/c XX1234", or in full: "A/c 1234", "account no. ending with 1234".
    RegExp(
      r'(?<!block)(?:(?:a/?c|acct|account|card|ac)\b[^0-9x*•]{0,14}[x*•]+\s*'
      r'|\b(?:a/?c|acct|account)(?: no\.?)?(?: ending with)? \d*?'
      r'(?=\d{4}\b(?![-/])))(\d{3,})',
      caseSensitive: false,
    ),
    RegExp(r'\bfrom [a-z]+-(\d{4}) via upi\b', caseSensitive: false),
    RegExp(r'card (?:no\.? |ending )?(\d{4})\b', caseSensitive: false),
    RegExp(r'[x*•]{2,}\s?(\d{3,})\b', caseSensitive: false),
  ];

  /// Last digits of the account or card in [text] ("A/c XX1234",
  /// "card ending 4821", "HDFC ••1234"), or null.
  static String? accountIn(String text) {
    for (final r in _accounts) {
      final m = r.firstMatch(text);
      if (m != null) {
        final d = m.group(1)!;
        return d.length > 4 ? d.substring(d.length - 4) : d;
      }
    }
    return null;
  }

  static final _refs = [
    RegExp(r'upi/p2[ma]/(\d{6,})', caseSensitive: false),
    RegExp(
      r'(?:upi\s*ref(?:erence)?(?:\s*no\.?)?|imps ref no|ref(?:erence)?\s*no\.?|refno|rrn|utr(?:\s*no\.?)?|\bref\b|\bupi\b)[\s:.#-]*([a-z0-9]{6,22})',
      caseSensitive: false,
    ),
  ];

  static String? _reference(String text) {
    for (final r in _refs) {
      for (final m in r.allMatches(text)) {
        final v = m.group(1)!;
        if (RegExp(r'\d{4}').hasMatch(v)) return v.toUpperCase();
      }
    }
    return null;
  }

  // ---- Date -----------------------------------------------------------------

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  static final _datePatterns = <(RegExp, DateTime? Function(Match))>[
    (RegExp(r'\b(\d{4})-(\d{2})-(\d{2})'), (m) => _ymd(m[1], m[2], m[3])),
    (
      RegExp(
        r"\b(\d{1,2})(?:st|nd|rd|th)?[\s-]?([a-z]{3})[a-z]*'?[\s-]?(\d{2,4})\b",
        caseSensitive: false,
      ),
      (m) => _ymd(m[3], '${_months[m[2]!.toLowerCase()] ?? 0}', m[1]),
    ),
    (
      RegExp(r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b'),
      (m) => _ymd(m[3], m[2], m[1]),
    ),
  ];

  static DateTime? _ymd(String? y, String? m, String? d) {
    var year = int.tryParse(y ?? '');
    final month = int.tryParse(m ?? '');
    final day = int.tryParse(d ?? '');
    if (year == null || month == null || day == null) return null;
    if (year < 100) year += 2000;
    if (month < 1 || month > 12 || day < 1 || day > 31 || year < 2000) {
      return null;
    }
    final date = DateTime(year, month, day);
    return date.month == month ? date : null; // rejects 31 Feb
  }

  static DateTime? _date(String text) {
    for (final (pattern, build) in _datePatterns) {
      for (final m in pattern.allMatches(text)) {
        final d = build(m);
        if (d != null) return d;
      }
    }
    return null;
  }

  /// Uses the SMS's date with the arrival time when they are the same day;
  /// an older date gets midday; a missing or future date uses arrival.
  static DateTime _combine(DateTime? parsed, DateTime received) {
    if (parsed == null) return received;
    final day = DateTime(received.year, received.month, received.day);
    if (parsed == day || parsed.isAfter(day)) return received;
    return DateTime(parsed.year, parsed.month, parsed.day, 12);
  }
}
