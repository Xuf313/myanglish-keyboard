export function tokenize(input) {
  return input
    .split(/\s+/)
    .filter(piece => piece.length > 0)
    .map(piece => {
      const keepLatin = piece.startsWith('\\') && piece.length > 1;
      const text = keepLatin ? piece.slice(1) : piece.toLowerCase();
      return { text, keepLatin, isDigits: /^[0-9]+$/.test(text) };
    });
}
