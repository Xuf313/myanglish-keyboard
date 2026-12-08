export function tokenize(input) {
  return input
    .split(/\s+/)
    .filter(piece => piece.length > 0)
    .map(piece => {
      const keepLatin = piece.startsWith('\\') && piece.length > 1;
      const original = keepLatin ? piece.slice(1) : piece;
      const text = keepLatin ? original : piece.toLowerCase();
      return { text, original, keepLatin, isDigits: /^[0-9]+$/.test(text) };
    });
}
