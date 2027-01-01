import 'package:flutter/material.dart';

class JourneyStage {
  const JourneyStage(
      this.no, this.title, this.icon, this.blurb, this.ask, this.askSub);
  final int no;
  final String title;
  final IconData icon;
  final String blurb;
  final String ask;
  final String askSub;
}

const journeyStages = <JourneyStage>[
  JourneyStage(
    1,
    'Intro',
    Icons.waving_hand_outlined,
    'Read each other\'s profile and start talking. Conversation cards help.',
    'Ready to go deeper?',
    'Next is the Q&A round: guided questions you each answer in private first.',
  ),
  JourneyStage(
    2,
    'Q&A round',
    Icons.forum_outlined,
    'Three rounds of guided questions, sealed and then opened together.',
    'Ready to meet on a video call?',
    'A short call, at a time that suits you both.',
  ),
  JourneyStage(
    3,
    'Video call',
    Icons.videocam_outlined,
    'A first call, scheduled by both of you.',
    'Ready to involve your families?',
    'Family joins only when you say so, and sees only what you allow.',
  ),
  JourneyStage(
    4,
    'Family introduction',
    Icons.family_restroom_outlined,
    'Introduce the families, at your pace and with your permission.',
    'Ready to make your decision?',
    'Take the final step together, or part kindly.',
  ),
  JourneyStage(
    5,
    'Decision',
    Icons.favorite_border_rounded,
    'Decide together whether to go forward.',
    'Do you want to move forward together?',
    'Answer honestly. Both of you must say ready.',
  ),
];

class ReadyOption {
  const ReadyOption(this.key, this.label, this.sub, this.icon);
  final String key;
  final String label;
  final String sub;
  final IconData icon;
}

const readyOptions = <ReadyOption>[
  ReadyOption('ready', 'Ready', 'I am happy to take the next step.',
      Icons.check_circle_outline_rounded),
  ReadyOption('more_time', 'Need more time',
      'I want to continue, but I need a little longer.',
      Icons.hourglass_empty_rounded),
  ReadyOption('not_comfortable', 'Not comfortable',
      'This does not feel right for me.', Icons.block_rounded),
];

const timeHints = <String, String>{
  'few_days': 'A few days',
  'week': 'About a week',
  'longer': 'A longer while',
};

const closureNotes = <String>[
  'Thank you for your time and honesty.',
  'I wish you every happiness.',
  'I feel we are at different places in life.',
  'I would rather not say more.',
];