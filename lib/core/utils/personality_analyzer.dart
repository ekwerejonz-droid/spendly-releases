import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/expense_category.dart';
import '../../models/mood.dart';
import 'date_helpers.dart';

/// A spending personality archetype used by the "Financial Personality" feature.
class SpendingPersonalityArchetype {
  final String id;
  final String name;
  final String emoji;
  final String tagline;
  final String description;
  final List<String> strengths;
  final List<String> watchouts;
  final Color color;

  const SpendingPersonalityArchetype({
    required this.id,
    required this.name,
    required this.emoji,
    required this.tagline,
    required this.description,
    required this.strengths,
    required this.watchouts,
    required this.color,
  });
}

/// The 20 archetypes, grouped by disposition.
class SpendingPersonalities {
  // ── DISCIPLINED TYPES ──
  static const budgetGuardian = SpendingPersonalityArchetype(
    id: 'budget_guardian',
    name: 'The Budget Guardian',
    emoji: '🛡️',
    tagline: 'Protecting every naira with precision',
    description:
        'You track every expense meticulously and rarely exceed your budget. You plan purchases in advance and always know your financial position.',
    strengths: ['Never overspends', 'Strong savings discipline', 'Financially aware'],
    watchouts: ['Can miss spontaneous opportunities', 'May be overly restrictive'],
    color: Color(0xFF2E7D32),
  );

  static const strategicSaver = SpendingPersonalityArchetype(
    id: 'strategic_saver',
    name: 'The Strategic Saver',
    emoji: '♟️',
    tagline: 'Every spend is a calculated move',
    description:
        'You think several steps ahead. Every purchase is justified against long-term goals. You save consistently and invest in quality over quantity.',
    strengths: ['Goal-oriented spending', 'Strong future planning', 'High savings rate'],
    watchouts: ['Can overthink small purchases', 'May miss present enjoyment'],
    color: Color(0xFF3949AB),
  );

  static const minimalist = SpendingPersonalityArchetype(
    id: 'minimalist',
    name: 'The Minimalist',
    emoji: '🧘',
    tagline: 'Less is truly more',
    description:
        'You spend only on essentials and find contentment with less. Your expenses are lean, deliberate, and reflect your values.',
    strengths: ['Low expense footprint', 'High savings potential', 'Clear priorities'],
    watchouts: ['May under-invest in quality of life', 'Social spending can feel uncomfortable'],
    color: Color(0xFF00796B),
  );

  static const consistentPlanner = SpendingPersonalityArchetype(
    id: 'consistent_planner',
    name: 'The Consistent Planner',
    emoji: '📋',
    tagline: 'Steady rhythm, steady growth',
    description:
        'Your spending is predictable and stable month to month. You have strong routines and rarely deviate from your financial plan.',
    strengths: ['Very predictable cash flow', 'Reliable bill management', 'Low financial stress'],
    watchouts: ['Can become rigid', 'May miss investment opportunities'],
    color: Color(0xFF546E7A),
  );

  // ── BALANCED TYPES ──
  static const mindfulSpender = SpendingPersonalityArchetype(
    id: 'mindful_spender',
    name: 'The Mindful Spender',
    emoji: '🌱',
    tagline: 'Spending with intention and awareness',
    description:
        'You strike a healthy balance between saving and enjoying life. You are aware of your emotional triggers and make mostly deliberate spending choices.',
    strengths: ['Balanced lifestyle', 'Emotionally aware', 'Sustainable habits'],
    watchouts: ['Occasional emotional spending', 'Can be swayed by social pressure'],
    color: Color(0xFF558B2F),
  );

  static const experienceCurator = SpendingPersonalityArchetype(
    id: 'experience_curator',
    name: 'The Experience Curator',
    emoji: '🎭',
    tagline: 'Collecting memories, not things',
    description:
        'You prioritize experiences — travel, dining, events — over material possessions. Your spending reflects a rich, lived life.',
    strengths: ['High life satisfaction', 'Creates lasting memories', 'Social connector'],
    watchouts: ['Experience costs add up fast', 'Little to show materially'],
    color: Color(0xFFEF6C00),
  );

  static const qualityInvestor = SpendingPersonalityArchetype(
    id: 'quality_investor',
    name: 'The Quality Investor',
    emoji: '💎',
    tagline: 'Buy once, buy right',
    description:
        'You spend less frequently but choose high-quality items that last. You research purchases thoroughly and rarely make impulse buys.',
    strengths: ['Low waste', 'High satisfaction per purchase', 'Long-term thinking'],
    watchouts: ['Higher upfront costs', 'Can justify overspending on premium items'],
    color: Color(0xFF6A1B9A),
  );

  static const socialConnector = SpendingPersonalityArchetype(
    id: 'social_connector',
    name: 'The Social Connector',
    emoji: '🤝',
    tagline: 'Investing in relationships',
    description:
        'Most of your spending centers around people — gifts, outings, treating others. You are generous and value connection above material wealth.',
    strengths: ['Strong social bonds', 'Generous spirit', 'Community-oriented'],
    watchouts: ['Giving beyond your means', 'Difficulty saying no to social expenses'],
    color: Color(0xFFAD1457),
  );

  // ── SPONTANEOUS TYPES ──
  static const impulseAdventurer = SpendingPersonalityArchetype(
    id: 'impulse_adventurer',
    name: 'The Impulse Adventurer',
    emoji: '🚀',
    tagline: 'Spending on experiences, not possessions',
    description:
        'You make purchases frequently, often in celebratory or bored states. Your spending spans many categories and you are open to new experiences.',
    strengths: ['Enjoys life to the fullest', 'Open to new experiences', 'Generous with gifts'],
    watchouts: ['Category spending can creep up', 'Notice emotional triggers that lead to purchases'],
    color: Color(0xFF1565C0),
  );

  static const moodSpender = SpendingPersonalityArchetype(
    id: 'mood_spender',
    name: 'The Mood Spender',
    emoji: '🎭',
    tagline: 'Emotions drive the wallet',
    description:
        'Your spending closely mirrors your emotional state. Happy days bring treats, stressful days bring retail therapy. Learning to pause before purchasing would strengthen your finances.',
    strengths: ['Emotionally expressive', 'Treats self and others', 'Lives in the moment'],
    watchouts: ['High emotional spending variance', 'Stress-triggered purchases', 'Budget unpredictability'],
    color: Color(0xFF8E24AA),
  );

  static const spontaneousOptimist = SpendingPersonalityArchetype(
    id: 'spontaneous_optimist',
    name: 'The Spontaneous Optimist',
    emoji: '☀️',
    tagline: 'Tomorrow will sort itself out',
    description:
        'You live for today and trust things will work out. Savings feel less urgent than present enjoyment. Building even a small emergency fund would transform your financial security.',
    strengths: ['Positive outlook', 'Enjoys the present', 'Adaptable'],
    watchouts: ['Low emergency fund', 'Budget overruns common', 'Delayed financial goals'],
    color: Color(0xFFF9A825),
  );

  // ── STRESS-RELATED TYPES ──
  static const stressSpender = SpendingPersonalityArchetype(
    id: 'stress_spender',
    name: 'The Stress Spender',
    emoji: '⚡',
    tagline: 'Shopping as a coping mechanism',
    description:
        'You tend to spend more during high-stress periods. Purchases bring temporary relief but often lead to regret. Identifying healthier stress outlets could significantly improve your finances.',
    strengths: ['Aware of emotional patterns', 'Self-rewards when needed', 'High earner potential'],
    watchouts: ['Stress-triggered overspending', 'Regret purchases', 'Cycles of guilt and spending'],
    color: Color(0xFFC62828),
  );

  static const celebratorySpender = SpendingPersonalityArchetype(
    id: 'celebratory_spender',
    name: 'The Celebratory Spender',
    emoji: '🎉',
    tagline: 'Every win deserves a reward',
    description:
        'You mark achievements and milestones with spending. Promotions, paydays, and good news all trigger purchases. Your spending peaks correlate with positive life events.',
    strengths: ['Self-rewarding', 'Positive reinforcement', 'Celebrates others generously'],
    watchouts: ['Payday splurges', 'Celebration spending adds up', 'Hard to maintain budget during good times'],
    color: Color(0xFFFF6F00),
  );

  // ── CATEGORY-SPECIFIC TYPES ──
  static const foodieFirst = SpendingPersonalityArchetype(
    id: 'foodie_first',
    name: 'The Foodie First',
    emoji: '🍽️',
    tagline: 'Life is too short for bad food',
    description:
        'Food and dining dominate your expenses. From groceries to restaurants, you invest heavily in culinary experiences. It brings joy but can crowd out other financial priorities.',
    strengths: ['High enjoyment from food', 'Social through dining', 'Values experiences'],
    watchouts: ['Food budget overruns', 'Restaurant spending hard to track', 'Grocery impulse buys'],
    color: Color(0xFF6D4C41),
  );

  static const techEnthusiast = SpendingPersonalityArchetype(
    id: 'tech_enthusiast',
    name: 'The Tech Enthusiast',
    emoji: '💻',
    tagline: 'Upgrading life through technology',
    description:
        'Subscriptions, gadgets, and digital tools make up a large share of your spending. You stay current with technology and invest in digital tools that improve your life.',
    strengths: ['Productivity-focused', 'Early adopter advantage', 'Digital efficiency'],
    watchouts: ['Subscription creep', 'Upgrade cycle spending', 'Tech FOMO purchases'],
    color: Color(0xFF00838F),
  );

  static const transportNomad = SpendingPersonalityArchetype(
    id: 'transport_nomad',
    name: 'The Transport Nomad',
    emoji: '🚗',
    tagline: 'Always on the move',
    description:
        'Transportation is your biggest expense category. Whether rideshare, fuel, or logistics, getting around costs you significantly. Consolidating journeys could free up considerable cash.',
    strengths: ['Mobile and active lifestyle', 'Values time over money', 'Reliable commuter'],
    watchouts: ['High fuel or rideshare costs', 'Transport budget underestimated', 'Convenience premium spending'],
    color: Color(0xFF0277BD),
  );

  static const billManager = SpendingPersonalityArchetype(
    id: 'bill_manager',
    name: 'The Bill Manager',
    emoji: '📱',
    tagline: 'Subscriptions and bills dominate',
    description:
        'Recurring bills — utilities, subscriptions, data, loans — make up the bulk of your spending. You are responsible with obligations but may have accumulated too many recurring costs.',
    strengths: ['Never misses payments', 'Reliable financial obligations', 'Good credit habits'],
    watchouts: ['Subscription accumulation', 'Hard to reduce fixed costs quickly', 'Little discretionary spending left'],
    color: Color(0xFF455A64),
  );

  // ── ADVANCED TYPES ──
  static const debtClimber = SpendingPersonalityArchetype(
    id: 'debt_climber',
    name: 'The Debt Climber',
    emoji: '🧗',
    tagline: "Paying today for yesterday's choices",
    description:
        'A significant portion of your income goes toward loan repayments and debt servicing. You are working your way out but it limits your ability to save and invest.',
    strengths: ['Committed to clearing debt', 'Responsible about obligations', 'Building credit history'],
    watchouts: ['Limited savings capacity', 'High financial stress', 'Interest costs eating into income'],
    color: Color(0xFFB71C1C),
  );

  static const cryptoWanderer = SpendingPersonalityArchetype(
    id: 'crypto_wanderer',
    name: 'The Digital Asset Wanderer',
    emoji: '₿',
    tagline: 'Hedging against the traditional',
    description:
        'Your spending reflects a mix of traditional expenses and digital asset interest. You think about money differently and look for alternative stores of value.',
    strengths: ['Forward-thinking', 'Diversified thinking', 'Technology-native'],
    watchouts: ['Volatile investment appetite', 'Can over-allocate to speculation', 'Traditional saving neglected'],
    color: Color(0xFFFF8F00),
  );

  static const risingEarner = SpendingPersonalityArchetype(
    id: 'rising_earner',
    name: 'The Rising Earner',
    emoji: '📈',
    tagline: 'Income growing, habits catching up',
    description:
        'Your income has grown recently but your spending habits are still catching up. You have more capacity than you are using and significant untapped saving potential.',
    strengths: ['High earning trajectory', 'Spending below income', 'Strong future potential'],
    watchouts: ['Lifestyle inflation risk', 'Not maximising savings rate', 'Financial planning lag'],
    color: Color(0xFF2E7D32),
  );

  static const List<SpendingPersonalityArchetype> all = [
    budgetGuardian,
    strategicSaver,
    minimalist,
    consistentPlanner,
    mindfulSpender,
    experienceCurator,
    qualityInvestor,
    socialConnector,
    impulseAdventurer,
    moodSpender,
    spontaneousOptimist,
    stressSpender,
    celebratorySpender,
    foodieFirst,
    techEnthusiast,
    transportNomad,
    billManager,
    debtClimber,
    cryptoWanderer,
    risingEarner,
  ];

  /// Lookup by [SpendingPersonalityArchetype.id].
  static final Map<String, SpendingPersonalityArchetype> byId = {
    for (final a in all) a.id: a,
  };
}

/// Analyzer output. [secondary] is populated when a close runner-up exists;
/// [signals] holds 2-3 plain-language reasons the result was chosen.
class SpendingPersonalityResult {
  final SpendingPersonalityArchetype archetype;
  final SpendingPersonalityArchetype? secondary;
  final double confidence; // 0.0 - 1.0
  final List<String> signals;

  const SpendingPersonalityResult({
    required this.archetype,
    this.secondary,
    required this.confidence,
    this.signals = const [],
  });
}

class SpendingPersonalityAnalyzer {
  const SpendingPersonalityAnalyzer._();

  /// Returns the best-matching personality for [monthExpenses], scoring all
  /// archetypes on category distribution, mood correlation, spending patterns,
  /// savings rate (when [monthlyIncome] is known) and transaction frequency.
  ///
  /// Returns `null` when there are fewer than 5 expenses.
  static SpendingPersonalityResult? analyze({
    required List<Expense> monthExpenses,
    required double monthlyBudget,
    double monthlyIncome = 0,
  }) {
    if (monthExpenses.length < 5) return null;

    final total = monthExpenses.fold<double>(0, (s, e) => s + e.amount);
    if (total <= 0) return null;

    final budget = monthlyBudget;
    final txCount = monthExpenses.length;
    final avgTx = total / txCount;

    // ── Category distribution ──
    final cat = <ExpenseCategoryId, double>{};
    for (final e in monthExpenses) {
      cat[e.categoryId] = (cat[e.categoryId] ?? 0) + e.amount;
    }
    double share(ExpenseCategoryId c) => (cat[c] ?? 0) / total;
    final foodShare = share(ExpenseCategoryId.food);
    final transportShare = share(ExpenseCategoryId.transport);
    final billsShare = share(ExpenseCategoryId.bills);
    final entShare = share(ExpenseCategoryId.entertainment);
    final shoppingShare = share(ExpenseCategoryId.shopping);
    final debtShare = share(ExpenseCategoryId.debt);
    final givingShare = share(ExpenseCategoryId.giving);
    final travelShare = share(ExpenseCategoryId.travel);

    // ── Mood correlation ──
    final moodCounts = <Mood, int>{};
    var moodTagged = 0;
    for (final e in monthExpenses) {
      final m = e.moodValue;
      if (m == null) continue;
      moodTagged++;
      moodCounts[m] = (moodCounts[m] ?? 0) + 1;
    }
    double moodFrac(Mood m) => moodTagged > 0 ? (moodCounts[m] ?? 0) / moodTagged : 0.0;
    Mood? domMood;
    var domMoodCount = 0;
    moodCounts.forEach((k, v) {
      if (v > domMoodCount) {
        domMoodCount = v;
        domMood = k;
      }
    });

    // ── Budget adherence & savings ──
    final spendToBudget = budget > 0 ? total / budget : null;
    final savingsRate = monthlyIncome > 0 ? (monthlyIncome - total) / monthlyIncome : null;

    // ── Steadiness (variation in daily totals) ──
    final dailyTotals = <DateTime, double>{};
    for (final e in monthExpenses) {
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      dailyTotals[day] = (dailyTotals[day] ?? 0) + e.amount;
    }
    final dailyValues = dailyTotals.values.toList();
    final avgDaily = dailyValues.isNotEmpty
        ? dailyValues.reduce((a, b) => a + b) / dailyValues.length
        : 0.0;
    final variance = dailyValues.isNotEmpty
        ? dailyValues.map((v) => (v - avgDaily) * (v - avgDaily)).reduce((a, b) => a + b) /
            dailyValues.length
        : 0.0;
    final stddev = math.sqrt(variance);
    final steadyFactor = avgDaily > 0 ? (1 - stddev / avgDaily).clamp(0.0, 1.0) : 0.0;

    // ── Tracking consistency ──
    final totalDaysInMonth = monthExpenses.first.date.daysInMonth;
    final daysWithExpense = dailyTotals.keys.length;
    final trackingConsistency =
        totalDaysInMonth > 0 ? daysWithExpense / totalDaysInMonth : 0.0;

    // ── Score every archetype 0..100 ──
    final scores = {for (final a in SpendingPersonalities.all) a.id: 0.0};
    void add(String id, double pts) => scores[id] = (scores[id] ?? 0) + pts;

    // 1. Category distribution
    if (foodShare > 0.40) {
      add('foodie_first', 45);
    } else if (foodShare > 0.25) {
      add('foodie_first', 20);
    }
    if (transportShare > 0.30) {
      add('transport_nomad', 45);
    } else if (transportShare > 0.18) {
      add('transport_nomad', 20);
    }
    if (billsShare > 0.50) {
      add('bill_manager', 45);
    } else if (billsShare > 0.30) {
      add('bill_manager', 20);
    }
    if (entShare > 0.25) {
      add('experience_curator', 35);
      add('social_connector', 15);
    }
    if (shoppingShare > 0.25) {
      add('stress_spender', 18);
      add('impulse_adventurer', 15);
    }
    if (debtShare > 0.20) add('debt_climber', 50);
    if (givingShare > 0.15) add('social_connector', 35);
    if (travelShare > 0.20) add('experience_curator', 25);
    // No dedicated tech category — a bills-heavy + some entertainment mix is the
    // closest proxy for a subscription/digital-tools lifestyle.
    if (billsShare > 0.25 && entShare > 0.12) add('tech_enthusiast', 22);

    // 2. Mood correlation (needs a few tagged expenses to be meaningful)
    if (moodTagged >= 3) {
      if (moodFrac(Mood.celebratory) > 0.30 || moodFrac(Mood.happy) > 0.50) {
        add('celebratory_spender', 35);
      }
      if (moodFrac(Mood.stressed) > 0.30) {
        add('stress_spender', 40);
        add('mood_spender', 25);
      }
      if (moodFrac(Mood.sad) > 0.25) add('mood_spender', 20);
      if (moodFrac(Mood.bored) > 0.30) add('impulse_adventurer', 30);
      if (moodFrac(Mood.neutral) > 0.50) add('mindful_spender', 25);
      if (moodCounts.length >= 4) add('mood_spender', 18);
    }

    // 3. Spending patterns (budget adherence, variance, transaction size)
    if (spendToBudget != null) {
      if (spendToBudget >= 0.5 && spendToBudget <= 1.0) {
        add('budget_guardian', 40);
        add('consistent_planner', 25);
      }
      if (spendToBudget < 0.6) {
        add('minimalist', 25);
        add('strategic_saver', 20);
      }
      if (spendToBudget > 1.3) {
        add('spontaneous_optimist', 35);
        add('impulse_adventurer', 20);
      }
    }
    if (steadyFactor > 0.6) add('consistent_planner', 30);
    if (steadyFactor < 0.3) {
      add('mood_spender', 20);
      add('spontaneous_optimist', 15);
    }
    // Few large purchases (high average ticket) → quality investor.
    if (avgTx > total * 0.15) add('quality_investor', 20);

    // 4. Savings rate (only when income is known)
    if (savingsRate != null) {
      if (savingsRate > 0.30) {
        add('strategic_saver', 40);
        add('minimalist', 25);
        add('rising_earner', 20);
      }
      if (savingsRate >= 0 && savingsRate < 0.05) {
        add('spontaneous_optimist', 25);
        add('stress_spender', 15);
      }
      if (savingsRate < 0) add('debt_climber', 35);
    }

    // 5. Transaction frequency
    if (txCount > 20) {
      add('impulse_adventurer', 30);
      add('social_connector', 15);
    }
    if (txCount < 8) {
      add('minimalist', 30);
      add('quality_investor', 25);
    }

    // Tracking consistency reinforces the disciplined archetypes.
    if (trackingConsistency > 0.7) {
      add('budget_guardian', 20);
      add('consistent_planner', 20);
    }

    // Small floor so a very generic month still resolves to a balanced profile.
    add('mindful_spender', 10);

    // ── Rank ──
    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topId = ranked.first.key;
    final topScore = ranked.first.value.clamp(0.0, 100.0);
    SpendingPersonalityArchetype? secondary;
    if (ranked.length > 1) {
      final second = ranked[1];
      if (second.value > 0 && (topScore - second.value) <= 10) {
        secondary = SpendingPersonalities.byId[second.key];
      }
    }

    // ── Human-readable signals (2-3 facts) ──
    final signals = <String>[];
    final domCatEntry = cat.entries.isEmpty
        ? null
        : (cat.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first;
    if (domCatEntry != null) {
      final pct = (domCatEntry.value / total * 100).round();
      signals.add('$pct% ${domCatEntry.key.key} spending');
    }
    if (domMood != null && moodTagged >= 3) {
      signals.add('${domMood!.name} mood pattern');
    }
    if (spendToBudget != null) {
      final pct = (spendToBudget * 100).round();
      signals.add(spendToBudget <= 1.0 ? 'within budget ($pct%)' : 'over budget ($pct%)');
    } else {
      signals.add('$txCount transactions this month');
    }

    return SpendingPersonalityResult(
      archetype: SpendingPersonalities.byId[topId]!,
      secondary: secondary,
      confidence: (topScore / 100).clamp(0.0, 1.0),
      signals: signals.take(3).toList(),
    );
  }
}
