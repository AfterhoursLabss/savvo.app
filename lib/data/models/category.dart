import 'package:flutter/cupertino.dart';

import '../../core/theme/colors.dart';

/// A spending category: a label, an icon on a pastel tile, and a description
/// of what belongs in it.
///
/// There are built-in categories ([builtIns], e.g. [food]) and categories the
/// user creates. Both are looked up by [id], which is what gets stored with
/// each payment, so a built-in id must never change.
///
/// The [description] matters: Savvo matches payees and Quick add text against
/// it to pick the category automatically, so custom categories require one.
@immutable
class Category {
  /// Creates a category. [iconKey] must be a key of [categoryIcons].
  const Category({
    required this.id,
    required this.label,
    required this.iconKey,
    required this.tileColor,
    required this.description,
    this.isCustom = false,
  });

  /// Stable id stored with payments ("food", or "c-…" for custom ones).
  final String id;

  /// Name shown in the app.
  final String label;

  /// Which icon from [categoryIcons].
  final String iconKey;

  /// Pastel background behind the icon.
  final Color tileColor;

  /// What belongs here, in plain words ("Mutual funds, SIP, stocks…").
  /// Used to recognise payments automatically.
  final String description;

  /// True for categories the user created.
  final bool isCustom;

  /// The icon to draw.
  IconData get icon => categoryIcons[iconKey] ?? CupertinoIcons.tag_fill;

  /// Returns a copy with the given fields replaced (custom categories).
  Category copyWith({
    String? label,
    String? iconKey,
    Color? tileColor,
    String? description,
  }) => Category(
    id: id,
    label: label ?? this.label,
    iconKey: iconKey ?? this.iconKey,
    tileColor: tileColor ?? this.tileColor,
    description: description ?? this.description,
    isCustom: isCustom,
  );

  @override
  bool operator ==(Object other) => other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Category($id)';

  // ---- Built-ins ------------------------------------------------------------

  /// Restaurants, food delivery, cafes.
  static const food = Category(
    id: 'food',
    label: 'Food',
    iconKey: 'cart',
    tileColor: SavvoColors.peach,
    description: 'Restaurants, food delivery, cafes, snacks, chai',
  );

  /// Groceries and daily essentials.
  static const groceries = Category(
    id: 'groceries',
    label: 'Groceries',
    iconKey: 'basket',
    tileColor: SavvoColors.peach,
    description: 'Milk, vegetables, kirana, supermarket, quick delivery',
  );

  /// Online and offline shopping.
  static const shopping = Category(
    id: 'shopping',
    label: 'Shopping',
    iconKey: 'bag',
    tileColor: SavvoColors.lavender,
    description: 'Clothes, gadgets, online orders',
  );

  /// Cabs, trains, flights, metro.
  static const travel = Category(
    id: 'travel',
    label: 'Travel',
    iconKey: 'car',
    tileColor: SavvoColors.skyTile,
    description: 'Cabs, autos, metro, trains, flights, tolls, parking',
  );

  /// Petrol and diesel.
  static const fuel = Category(
    id: 'fuel',
    label: 'Fuel',
    iconKey: 'drop',
    tileColor: SavvoColors.skyTile,
    description: 'Petrol, diesel, CNG',
  );

  /// Phone, internet, electricity, subscriptions.
  static const bills = Category(
    id: 'bills',
    label: 'Bills',
    iconKey: 'doc',
    tileColor: SavvoColors.butter,
    description: 'Phone, internet, electricity, gas, subscriptions, insurance',
  );

  /// Rent, maintenance, repairs, furniture.
  static const home = Category(
    id: 'home',
    label: 'Home',
    iconKey: 'house',
    tileColor: SavvoColors.sand,
    description: 'Rent, society maintenance, repairs, furniture, house help',
  );

  /// Medicines, doctors, insurance.
  static const health = Category(
    id: 'health',
    label: 'Health',
    iconKey: 'heart',
    tileColor: SavvoColors.lavender,
    description: 'Medicines, doctors, tests, hospital, gym',
  );

  /// School and college fees, courses, books.
  static const education = Category(
    id: 'education',
    label: 'Education',
    iconKey: 'book',
    tileColor: SavvoColors.rose,
    description: 'School and college fees, tuition, courses, books, exams',
  );

  /// Mutual funds, SIPs, stocks, savings.
  static const investment = Category(
    id: 'investment',
    label: 'Investment',
    iconKey: 'chart',
    tileColor: SavvoColors.sage,
    description: 'Mutual funds, SIP, stocks, gold, PPF, NPS, fixed deposits',
  );

  /// Salon, grooming, spa, cosmetics.
  static const personalCare = Category(
    id: 'personal_care',
    label: 'Personal care',
    iconKey: 'scissors',
    tileColor: SavvoColors.rose,
    description: 'Salon, haircut, spa, grooming, cosmetics, laundry',
  );

  /// Loan EMIs and credit card dues paid from the account.
  static const emi = Category(
    id: 'emi',
    label: 'EMI & loans',
    iconKey: 'creditcard',
    tileColor: SavvoColors.butter,
    description: 'Loan EMIs, Bajaj Finserv, home or car loan, BNPL repayments',
  );

  /// Presents and charity.
  static const gifts = Category(
    id: 'gifts',
    label: 'Gifts & donations',
    iconKey: 'gift',
    tileColor: SavvoColors.rose,
    description: 'Gifts, donations, temple, charity, shagun',
  );

  /// Cash withdrawn at ATMs.
  static const cash = Category(
    id: 'cash',
    label: 'Cash',
    iconKey: 'cash',
    tileColor: SavvoColors.sage,
    description: 'ATM withdrawals',
  );

  /// Bank charges, fees, penalties, taxes.
  static const charges = Category(
    id: 'charges',
    label: 'Fees & charges',
    iconKey: 'percent',
    tileColor: SavvoColors.neutralTile,
    description: 'Bank charges, service fees, late fees, GST, taxes',
  );

  /// Money received: salary, refunds, interest.
  static const income = Category(
    id: 'income',
    label: 'Income',
    iconKey: 'income',
    tileColor: SavvoColors.mint,
    description: 'Salary, refunds, interest, cashback, money received',
  );

  /// Movies, games, outings.
  static const entertainment = Category(
    id: 'entertainment',
    label: 'Fun',
    iconKey: 'film',
    tileColor: SavvoColors.lavender,
    description: 'Movies, events, games, outings',
  );

  /// Money sent to people.
  static const transfer = Category(
    id: 'transfer',
    label: 'Transfers',
    iconKey: 'arrows',
    tileColor: SavvoColors.neutralTile,
    description: 'Money sent to friends and family',
  );

  /// Anything not yet categorised.
  static const other = Category(
    id: 'other',
    label: 'Other',
    iconKey: 'grid',
    tileColor: SavvoColors.neutralTile,
    description: 'Anything that fits nowhere else',
  );

  /// Built-in categories, in display order (Other last).
  static const builtIns = [
    food, groceries, shopping, travel, fuel, bills, home, health, //
    personalCare, education, investment, emi, entertainment, gifts, //
    transfer, cash, charges, income, other,
  ];

  // ---- Registry -------------------------------------------------------------

  static List<Category> _custom = const [];

  /// Custom categories, set by `CategoryStore` when they load or change.
  static List<Category> get custom => _custom;

  /// Replaces the custom categories (called by `CategoryStore`).
  static void setCustom(List<Category> categories) =>
      _custom = List.unmodifiable(categories);

  /// Every category: built-ins (Other last) with custom ones before Other.
  static List<Category> get all => [
    ...builtIns.where((c) => c != other),
    ..._custom,
    other,
  ];

  /// The category with [id]; unknown ids (e.g. a deleted custom category)
  /// fall back to [other].
  static Category byId(String id) {
    for (final c in builtIns) {
      if (c.id == id) return c;
    }
    for (final c in _custom) {
      if (c.id == id) return c;
    }
    return other;
  }
}

/// Icons a category can use, by key. Must be const for icon tree-shaking in
/// release builds, so custom categories store the key, not the icon.
const categoryIcons = <String, IconData>{
  'cart': CupertinoIcons.cart_fill,
  'basket': CupertinoIcons.bag_fill,
  'bag': CupertinoIcons.bag,
  'car': CupertinoIcons.car_fill,
  'drop': CupertinoIcons.drop_fill,
  'doc': CupertinoIcons.doc_text_fill,
  'house': CupertinoIcons.house_fill,
  'heart': CupertinoIcons.heart_fill,
  'book': CupertinoIcons.book_fill,
  'chart': CupertinoIcons.chart_bar_alt_fill,
  'film': CupertinoIcons.film_fill,
  'arrows': CupertinoIcons.arrow_right_arrow_left,
  'grid': CupertinoIcons.circle_grid_3x3_fill,
  'gift': CupertinoIcons.gift_fill,
  'paw': CupertinoIcons.paw,
  'baby': CupertinoIcons.person_2_fill,
  'sport': CupertinoIcons.sportscourt_fill,
  'airplane': CupertinoIcons.airplane,
  'game': CupertinoIcons.game_controller_solid,
  'music': CupertinoIcons.music_note_2,
  'paint': CupertinoIcons.paintbrush_fill,
  'wrench': CupertinoIcons.wrench_fill,
  'briefcase': CupertinoIcons.briefcase_fill,
  'phone': CupertinoIcons.device_phone_portrait,
  'bolt': CupertinoIcons.bolt_fill,
  'scissors': CupertinoIcons.scissors,
  'star': CupertinoIcons.star_fill,
  'tag': CupertinoIcons.tag_fill,
  'creditcard': CupertinoIcons.creditcard_fill,
  'cash': CupertinoIcons.tray_arrow_up_fill,
  'percent': CupertinoIcons.percent,
  'income': CupertinoIcons.arrow_down_circle_fill,
};
