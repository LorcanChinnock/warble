import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { entries as overrides } from '../data/changelog-entries';
import { summaries } from '../data/changelog-summaries';

const repo = 'https://github.com/LorcanChinnock/warble';

export type Kind = 'new' | 'fixed' | 'faster' | 'changed';

export interface Entry {
  kind: Kind;
  scope?: string;
  html: string;
  text: string;
  pr?: number;
}

export interface Release {
  version: string;
  date: string;
  entries: Entry[];
  summary?: string;
}

const kinds: Record<string, Kind> = {
  Features: 'new',
  'Bug Fixes': 'fixed',
  'Performance Improvements': 'faster',
  '⚠ BREAKING CHANGES': 'changed',
};


const scopeNames: Record<string, string> = {
  i18n: 'languages', perf: 'speed', cli: 'command line', url: 'URL', 'now-playing': 'now playing',
};

const escape = (text: string) => text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

function inline(markdown: string) {
  return escape(markdown)
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    .replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, text, href) => `<a href="${/^https?:/.test(href) ? href : `${repo}/blob/main/${href.replace(/^\.\.\//, '')}`}">${text}</a>`)
    .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>');
}

const plain = (markdown: string) => markdown.replace(/`([^`]+)`/g, '$1').replace(/\[([^\]]+)\]\([^)]*\)/g, '$1').replace(/\*\*/g, '');

function sentence(markdown: string) {
  const text = markdown.charAt(0).toUpperCase() + markdown.slice(1);
  return /[.!?…)]$/.test(text) ? text : `${text}.`;
}

function entry(line: string, kind: Kind): Entry {
  let body = line.slice(2);
  const scope = /^\*\*([^*:]+):\*\*\s*/.exec(body);
  if (scope) body = body.slice(scope[0].length);
  body = body.replace(/\s*\(\[[0-9a-f]{7,}\]\([^)]*\)\)/g, '');
  body = body.replace(/,?\s*closes(?:\s*\[#\d+\]\([^)]*\))+/g, '').trim();
  const pr = /\s*\(\[#(\d+)\]\([^)]*\)\)\s*$/.exec(body);
  if (pr) body = body.slice(0, pr.index).trim();
  const override = pr ? overrides[Number(pr[1])] : undefined;
  if (override?.text) body = override.text;
  const text = sentence(body);
  const key = scope?.[1].trim();
  return {
    kind: override?.kind ?? kind,
    scope: key ? (scopeNames[key] ?? key.replace(/-/g, ' ')) : undefined,
    html: inline(text),
    text: plain(text),
    pr: pr ? Number(pr[1]) : undefined,
  };
}

export function parseChangelog(markdown: string): Release[] {
  return markdown
    .split(/^## /m)
    .slice(1)
    .flatMap((section) => {
      const head = /^\[([^\]]+)\]\([^)]*\) \((\d{4}-\d{2}-\d{2})\)/.exec(section) ?? /^\[?([^\]\s]+)\]? \((\d{4}-\d{2}-\d{2})\)/.exec(section);
      if (!head) return [];
      const [, version, date] = head;
      const entries: Entry[] = [];
      const summary: string[] = [];
      let kind: Kind | undefined;
      for (const line of section.split('\n').slice(1)) {
        if (line.startsWith('### ')) kind = kinds[line.slice(4).trim()] ?? 'new';
        else if (line.startsWith('* ') && kind) entries.push(entry(line, kind));
        else if (line.trim() && !kind) summary.push(line.trim());
      }
      const seen = new Set<string>();
      const unique = entries.filter((e) => {
        const key = e.text.toLowerCase();
        if (seen.has(key)) return false;
        seen.add(key);
        return true;
      });
      return [{ version, date, entries: unique, summary: summary.join(' ') || summaries[version] }];
    });
}

export async function readChangelog() {
  return parseChangelog(await readFile(resolve(process.cwd(), '../CHANGELOG.md'), 'utf8'));
}

export const prURL = (pr: number) => `${repo}/pull/${pr}`;
export const releaseURL = (version: string) => `${repo}/releases/tag/v${version}`;
