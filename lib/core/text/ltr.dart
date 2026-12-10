/// Keeps a figure — its sign, digits, "%" and currency — together as one
/// left-to-right piece in every language.
///
/// Inside an Arabic or Urdu (right-to-left) line, a leading "−" or "+" is
/// otherwise moved to the far side of the number ("45.6%−" instead of
/// "−45.6%"). Wrapping the figure in a left-to-right isolate keeps it the
/// same in all languages, without changing the order of the words around it.
String ltr(String figure) => '\u2066$figure\u2069';
