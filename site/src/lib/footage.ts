const files = import.meta.glob<string>('../footage/*', { query: '?url', import: 'default', eager: true });
const isWebKit = () => navigator.vendor.startsWith('Apple');

export const filmUrl = (name: string) => files[`../footage/${name}.${isWebKit() ? 'mov' : 'webm'}`];
export const stillUrl = (name: string) => files[`../footage/${name}.webp`];
