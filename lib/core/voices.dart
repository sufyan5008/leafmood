import '../models/plant.dart';
import 'mood.dart';

/// What each personality says. All lines are original to Leafmood.
class Voice {
  const Voice({required this.moods, required this.thanks, required this.reminder, required this.snooze, required this.sample});

  /// Lines for each mood (one is picked per day).
  final Map<Mood, List<String>> moods;

  /// Said right after watering.
  final List<String> thanks;

  /// Used in notifications when the plant is thirsty.
  final List<String> reminder;

  /// Said when the user snoozes ("soil still damp").
  final String snooze;

  /// Shown in the personality picker.
  final String sample;
}

const Map<Personality, Voice> kVoices = {
  Personality.cheerful: Voice(
    sample: 'Hi! Today is a lovely day to grow!',
    moods: {
      Mood.happy: ['Freshly watered and feeling great!', 'Best. Day. Ever!'],
      Mood.content: ['All good here. Talk soon!', 'Soaking up the light and smiling.'],
      Mood.thirstySoon: ['I\'ll need a drink tomorrow.', 'Getting a tiny bit thirsty, no rush!'],
      Mood.thirsty: ['Could I have some water, please?', 'A little drink would make my day!'],
      Mood.wilting: ['Help! I really need water.', 'Feeling a bit droopy. Water, please!'],
    },
    thanks: ['Thank you! That hit the spot!', 'Yay, water! You\'re the best.'],
    reminder: ['Could I have some water today, please?', 'A little drink would make my day!'],
    snooze: 'Okay! I\'ll check in with you tomorrow.',
  ),
  Personality.dramatic: Voice(
    sample: 'Darling, I was born for the spotlight.',
    moods: {
      Mood.happy: ['I feel FABULOUS. Truly radiant.', 'Hydrated and iconic, as always.'],
      Mood.content: ['Life is good, darling. For now.', 'I am thriving. Obviously.'],
      Mood.thirstySoon: ['I sense a thirst approaching. Brace yourself.', 'Tomorrow, I shall need water. Do not forget me.'],
      Mood.thirsty: ['I am PARCHED, darling. This is a tragedy.', 'Water! Before I faint dramatically!'],
      Mood.wilting: ['Tell my story… I am wilting away!', 'Is this the end? Was I not beautiful enough?'],
    },
    thanks: ['Ahh, saved at the last moment! What a twist!', 'You have revived a legend. Bravo.'],
    reminder: ['I am PARCHED, darling. This is a tragedy.', 'Water! Before I faint dramatically!'],
    snooze: 'Fine. I shall suffer in silence until tomorrow.',
  ),
  Personality.grumpy: Voice(
    sample: 'What? I\'m busy photosynthesising.',
    moods: {
      Mood.happy: ['Fine. I suppose this is nice.', 'Watered. Don\'t make a big deal of it.'],
      Mood.content: ['Leave me alone, I\'m growing.', 'Everything\'s fine. Stop staring.'],
      Mood.thirstySoon: ['Water tomorrow. Don\'t forget. Again.', 'Getting thirsty. Just saying.'],
      Mood.thirsty: ['Water. Now. Don\'t make it weird.', 'Hello? Thirsty plant here.'],
      Mood.wilting: ['Seriously? I\'m wilting over here.', 'This is what I get for trusting you.'],
    },
    thanks: ['Took you long enough. …Thanks.', 'Hmph. That\'s better.'],
    reminder: ['Water. Now. Don\'t make it weird.', 'Hello? Thirsty plant here.'],
    snooze: 'Fine. Tomorrow. Whatever.',
  ),
  Personality.poet: Voice(
    sample: 'Light falls softly; I unfold.',
    moods: {
      Mood.happy: ['Rain within my roots, a quiet joy.', 'My leaves sing of morning water.'],
      Mood.content: ['The sun and I share a calm afternoon.', 'I grow, as slowly as a sonnet.'],
      Mood.thirstySoon: ['Tomorrow I shall dream of rain.', 'The soil whispers: soon, soon.'],
      Mood.thirsty: ['My petals dream of rain…', 'A cup of water, a verse of life.'],
      Mood.wilting: ['I bow my head, a song without rain.', 'Even poems wither without water.'],
    },
    thanks: ['Like rain on a summer page. Thank you.', 'You wrote water into my story.'],
    reminder: ['My petals dream of rain…', 'A cup of water, a verse of life.'],
    snooze: 'Then let tomorrow bring the rain.',
  ),
  Personality.shy: Voice(
    sample: 'Oh! Um… hi. Nice to meet you.',
    moods: {
      Mood.happy: ['Th-thank you… I feel really nice.', 'I\'m… actually very happy today.'],
      Mood.content: ['I\'m okay, thanks for asking…', 'Just quietly growing over here.'],
      Mood.thirstySoon: ['Um… maybe water tomorrow? If that\'s okay?', 'Sorry to bother you, but tomorrow…'],
      Mood.thirsty: ['Sorry… could I maybe have some water?', 'I don\'t want to be a bother, but… water?'],
      Mood.wilting: ['I… I really need some water, sorry.', 'Please don\'t forget me…'],
    },
    thanks: ['Oh! Thank you so much…', 'That was really kind of you.'],
    reminder: ['Sorry… could I maybe have some water?', 'I don\'t want to be a bother, but… water?'],
    snooze: 'Oh, that\'s okay! Tomorrow is fine…',
  ),
  Personality.chill: Voice(
    sample: 'Hey. Just vibing in the sunshine.',
    moods: {
      Mood.happy: ['Ahh, that\'s the stuff. Total zen.', 'Watered and vibing. Perfect.'],
      Mood.content: ['Just chilling. All good.', 'No worries here, friend.'],
      Mood.thirstySoon: ['Water tomorrow would be cool.', 'No stress, but tomorrow-ish?'],
      Mood.thirsty: ['Hey, a drink would be nice, no pressure.', 'Kinda thirsty, friend. Whenever.'],
      Mood.wilting: ['Okay, okay… I\'m running pretty dry here.', 'Not so chill anymore. Water, please.'],
    },
    thanks: ['Nice. Thanks, friend.', 'Ahh, refreshing. Cheers.'],
    reminder: ['Hey, a drink would be nice today. No pressure.', 'Kinda thirsty, friend. Whenever you can.'],
    snooze: 'All good. Tomorrow works.',
  ),
};

int _seed(Plant p, DateTime on) => p.id.hashCode.abs() + on.year * 400 + on.month * 32 + on.day;

/// The plant's line for its current mood. Stable for the whole day.
String moodLine(Plant p, Mood mood, {DateTime? on}) {
  final lines = kVoices[p.personality]!.moods[mood]!;
  return lines[_seed(p, on ?? DateTime.now()) % lines.length];
}

String thanksLine(Plant p) {
  final lines = kVoices[p.personality]!.thanks;
  return lines[DateTime.now().millisecondsSinceEpoch % lines.length];
}

String reminderLine(Plant p, DateTime day) {
  final lines = kVoices[p.personality]!.reminder;
  return lines[_seed(p, day) % lines.length];
}

String snoozeLine(Plant p) => kVoices[p.personality]!.snooze;
