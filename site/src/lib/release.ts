import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

export const download = 'https://github.com/LorcanChinnock/warble/releases/latest/download/Warble.dmg';

export interface Release {
  version: string;
  date?: string;
}

const root = resolve(process.cwd(), '..');

export function releaseDate(version: string): string | undefined {
  const changelog = readFileSync(resolve(root, 'CHANGELOG.md'), 'utf8');
  const escaped = version.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  return new RegExp(`^## \\[?${escaped}\\]?.*\\((\\d{4}-\\d{2}-\\d{2})\\)`, 'm').exec(changelog)?.[1];
}

export function latestRelease(): Release {
  const version: string = JSON.parse(readFileSync(resolve(root, '.release-please-manifest.json'), 'utf8'))['.'];
  return { version, date: releaseDate(version) };
}
