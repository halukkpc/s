enum Difficulty {
  veryEasy('Çok kolay'),
  easy('Kolay'),
  medium('Orta'),
  hard('Zor'),
  expert('Uzman'),
  nightmare('Kâbus');

  const Difficulty(this.label);

  final String label;
}
