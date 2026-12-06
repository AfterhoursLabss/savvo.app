import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/categorize.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';

void main() {
  test('merchants from bank SMS', () {
    expect(guessCategory('SWIGGY'), Category.food);
    expect(guessCategory('swiggy instamart'), Category.groceries);
    expect(guessCategory('zomato@hdfcbank'), Category.food);
    expect(guessCategory('AMAZON PAY INDIA'), Category.shopping);
    expect(guessCategory('Sri Kauvery Medical'), Category.health);
    expect(guessCategory('RAZORPAY_NETFLIX'), Category.bills);
    expect(guessCategory('KUMAR GENERAL STORE'), Category.groceries);
    expect(guessCategory('INDIAN OIL CORP'), Category.fuel);
  });

  group('restaurants and food places are Food, never a person', () {
    const c = Categorizer();

    test('chains', () {
      for (final name in [
        'Taco Bell',
        'TACO BELL INDIA',
        "Wendy's",
        'Popeyes',
        'Dunkin Donuts',
        'Krispy Kreme',
        "La Pino'z Pizza",
        'Oven Story',
        'Burger Singh',
        'Biggies Burger',
        'Mad Over Donuts',
        'Belgian Waffle',
        'Bikanervala',
        'Saravana Bhavan',
        'Adyar Ananda Bhavan',
        'Sagar Ratna',
        'Paradise Biryani',
        'Meghana Foods',
        'Mainland China',
        "Nando's",
        'California Burrito',
        'Hard Rock Cafe',
        'Mojo Pizza',
        'Sweet Truth',
        'Freshmenu',
        'Kathi Junction',
        'Rolls Mania',
        'Truffles',
        'Smoke House Deli',
        'Natural Ice Cream',
        'Hocco',
        'Cream Stone',
        'Havmor',
      ]) {
        expect(c.categorize(name), Category.food, reason: name);
      }
    });

    test('any food word in a two-word name', () {
      for (final name in [
        'Raju Tacos',
        'Kumar Biryani',
        'Hyderabad Grill',
        'Sharma Bakes',
        'Anand Bhojanalaya',
        'Delhi Rasoi',
        'Mumbai Shawarma',
        'Royal Kebabs',
        'Annapurna Thali',
        'Sri Krishna Tiffins',
        'Urban Eatery',
        'Corner Bistro',
        'Highway Diner',
        'Momo King',
        'Chicken Point',
        'Shree Caterers',
        'Lucky Pizzeria',
        'Bombay Brewery',
        'Agarwal Mithai',
        'Ram Halwai',
        'Cake Walk',
        'Chai Sutta Bar',
        'Food Court',
      ]) {
        expect(c.categorize(name), Category.food, reason: name);
      }
    });

    test('squashed UPI ids', () {
      for (final name in [
        'tacobell',
        'tacobellindia',
        'burgerpoint',
        'pizzaexpress',
        'thebiryanihouse',
        'cakezone',
      ]) {
        expect(c.categorize(name), Category.food, reason: name);
      }
    });

    test('people with ordinary names are still transfers', () {
      expect(c.categorize('Meena R K'), Category.transfer);
      expect(c.categorize('Rohit Bell'), Category.transfer);
      expect(c.categorize('Farhan Irani'), Category.transfer);
      expect(c.categorize('Giani Singh'), Category.transfer);
      expect(c.categorize('chaitanya'), isNot(Category.food));
      expect(c.categorize('Wings Travels'), Category.travel);
    });
  });

  test('Quick add words, including Hinglish', () {
    expect(guessCategory('doodh'), Category.groceries);
    expect(guessCategory('petrol'), Category.fuel);
    expect(guessCategory('auto'), Category.travel);
  });

  test('unknown falls back to Other', () {
    expect(guessCategory('Xyzzy Quux Plc'), Category.other);
  });

  group('bank payments (Categorizer)', () {
    const c = Categorizer();
    test('money to a person is a transfer', () {
      expect(c.categorize('Meena R K'), Category.transfer);
      expect(c.categorize('Sunil Mehta'), Category.transfer);
      expect(
        c.categorize('UPI payment', text: 'to 9876543210@ybl on 12-10-26'),
        Category.transfer,
      );
      expect(
        c.categorize('Ravi', text: 'UPI/P2A/629/Ravi Kumar'),
        Category.transfer,
      );
    });

    test('shops are not people', () {
      expect(c.categorize('Sri Balaji Medicals'), Category.health);
      expect(c.categorize('Kumar General Store'), Category.groceries);
      expect(c.categorize('Annapurna Sweets'), Category.food);
      expect(c.categorize('Om Sai Traders'), Category.other);
    });

    test('money received', () {
      expect(
        c.categorize('Acme Payroll', direction: Direction.credit),
        Category.income,
      );
      expect(
        c.categorize(
          'Myntra',
          direction: Direction.credit,
          text: 'refund of INR 799',
        ),
        Category.income,
      );
      expect(
        c.categorize('Neha Joshi', direction: Direction.credit),
        Category.transfer,
      );
    });

    test('cash, charges, auto-debits', () {
      expect(c.categorize('ATM cash withdrawal'), Category.cash);
      expect(c.categorize('Service Charge for forex trans'), Category.charges);
      expect(
        c.categorize('Bajaj Housing', text: 'via e-Mandate loan EMI'),
        Category.emi,
      );
      expect(
        c.categorize('Razorpay Software Pvt', text: 'via Debit Mandate for X'),
        Category.bills,
      );
    });

    test('new built-ins', () {
      expect(c.categorize('ZERODHA BROKING'), Category.investment);
      expect(c.categorize('Indian Clearing Corp'), Category.investment);
      expect(c.categorize('Green Valley School'), Category.education);
      expect(c.categorize('Looks Salon'), Category.personalCare);
      expect(c.categorize('NoBroker Rent'), Category.home);
    });

    test('learned rules win', () {
      const taught = Categorizer(rules: {'om sai traders': 'groceries'});
      expect(taught.categorize('OM SAI TRADERS'), Category.groceries);
    });

    test('custom categories match their description', () {
      const pets = Category(
        id: 'c-pets',
        label: 'Pets',
        iconKey: 'paw',
        tileColor: Color(0xFFFFD6BA),
        description: 'Supertails, Heads Up For Tails, vet, dog food',
        isCustom: true,
      );
      const withPets = Categorizer(custom: [pets]);
      expect(withPets.categorize('SUPERTAILS'), pets);
      expect(withPets.categorize('City Vet Clinic'), pets);
    });
  });

  test('short brands only match whole words', () {
    expect(guessCategory('COCA COLA AGENCY'), Category.other);
    expect(guessCategory('PUBLIC TRUST'), Category.other);
    expect(guessCategory('Current account fee'), Category.other);
    expect(guessCategory('OLA CABS'), Category.travel);
  });
}
