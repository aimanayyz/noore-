class QaQuestion {
  const QaQuestion(this.id, this.text, this.short);
  final int id;
  final String text;
  final String short; // chat mein "Talk about this" ke liye
}

class QaRound {
  const QaRound(this.no, this.title, this.blurb, this.questions);
  final int no;
  final String title;
  final String blurb;
  final List<QaQuestion> questions;
}

const qaRounds = <QaRound>[
  QaRound(1, 'Everyday life', 'Easy to start with. Small things say a lot.', [
    QaQuestion(1, 'Describe an ordinary weekday that would make you happy.',
        'your ideal weekday'),
    QaQuestion(2, 'What is a small thing that always improves your day?',
        'your small joy'),
    QaQuestion(3, 'What does a normal family get-together look like in your home?',
        'family gatherings'),
  ]),
  QaRound(2, 'How you handle things', 'A little deeper. Honest beats impressive.', [
    QaQuestion(4,
        'Tell me about a time you changed your mind about something important. What changed it?',
        'changing your mind'),
    QaQuestion(5,
        'When you are stressed or upset, what do you need from the people close to you?',
        'handling stress'),
    QaQuestion(6,
        'What should your home feel like on a normal evening?',
        'your home in the evening'),
  ]),
  QaRound(3, 'Looking ahead', 'The things that shape a marriage.', [
    QaQuestion(7,
        'What responsibility do you take seriously that most people overlook?',
        'your responsibility'),
    QaQuestion(8,
        'How do you picture involving both families in your marriage, and where do you want boundaries?',
        'families and boundaries'),
    QaQuestion(9, 'What is one thing you are still working on in yourself?',
        'growing as a person'),
  ]),
];

const conversationCards = <String>[
  'What is a family tradition you would like to keep alive?',
  'What did you want to be when you were ten, and what happened to that?',
  'What does a perfect Sunday look like for you?',
  'What is something you learned the hard way?',
  'Who in your life shaped how you see marriage?',
  'What is a small habit you would like your partner to understand about you?',
  'What are you most proud of in the last year?',
  'What does respect look like to you in daily life?',
  'What is one thing you hope never changes about your family?',
  'How do you like to celebrate good news?',
];

const quietReplies = <String>[
  'I need a day to reply properly.',
  'Busy today. I will write tonight.',
  'Still thinking about your last message.',
];