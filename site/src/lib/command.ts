export const commandWords = (command: string) =>
  command.split(' ').map((word, index) => ({
    space: index > 0 ? ' ' : '',
    flag: word.startsWith('-'),
    pieces: word.split(/(?<=[^/]\/)(?=[^/]+$)/),
  }));
