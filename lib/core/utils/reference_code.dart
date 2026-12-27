final _longCode = RegExp(r'^([A-Z]+-(?:\d{8}-)?[0-9A-Za-z]{8})[0-9A-Za-z]{8,}$');

/// A generated code as people read it: `INV-20261115-3f2a9c01…` keeps its first characters, which still find it in a
/// search. Codes that are short already stay as they are.
String shortReference(String code) => _longCode.firstMatch(code)?[1] ?? code;
