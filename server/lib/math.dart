// Each option is generated from a specific arithmetic rule.
const pairs = [(3, 4), (2, 3), (3, 5), (4, 5), (2, 5), (3, 7), (2, 7), (4, 7)];
const labels = ['both', 'keep', 'scale', 'ok'];
const causes = [
  'adding the two denominators',
  'keeping the first denominator',
  'not rescaling numerators',
  'using a common denominator correctly',
];
int follow(int id, int answer) => (id + [1, 3, 5, 7][answer]) % pairs.length;

Map<String, dynamic> task(int id) {
  final (a, b) = pairs[id];
  final d = a * b ~/ a.gcd(b), x = d ~/ a, y = d ~/ b;
  return {
    'id': id,
    'a': a,
    'b': b,
    'd': d,
    'x': x,
    'y': y,
    'choices': ['2/${a + b}', '2/$a', '2/$d', '${x + y}/$d'],
  };
}
