const sentenceEnd = /[.!?:]["”’)]*$/;
const plain = (html: string) => html.replace(/<\/?mark>/g, '').trim();

export function withEllipses(excerpt: string, content: string): string {
  const text = plain(excerpt);
  const start = content.indexOf(text);
  const before = start > 0 ? content.slice(0, start).trimEnd() : '';
  const startsCut = before !== '' && !sentenceEnd.test(before);
  const endsCut = !sentenceEnd.test(text) && start + text.length < content.trimEnd().length;
  return `${startsCut ? '…' : ''}${excerpt.trim()}${endsCut ? '…' : ''}`;
}
