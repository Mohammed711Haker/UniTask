/// Wraps text typed by the user (subject names, task titles) so that its own
/// direction cannot disturb the surrounding sentence.
///
/// Example: an English course code inside an Arabic sentence stays intact.
/// The first-strong isolate lets each string pick its direction from its own
/// first letter.
String bidiIsolate(String text) => '\u2068$text\u2069';

/// Forces left-to-right rendering for things that are always LTR, such as
/// course codes (`CS-201`) or file names.
String ltrIsolate(String text) => '\u2066$text\u2069';
