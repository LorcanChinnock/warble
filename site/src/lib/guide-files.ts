import { readdirSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { parseFrontmatter } from '@astrojs/markdown-remark';

export const groups = [
  { name: 'Get started' },
  { name: 'Playback' },
  { name: 'Displays' },
  { name: 'Reference' },
  { name: 'Help' },
] as const;

export interface GuideFile {
  file: string;
  slug: string;
  title: string;
  summary: string;
  group: string;
  aliases: string[];
  anchors: string[];
  markdown: string;
}

const slugOf = (title: string) => title.toLowerCase().replace(/[^a-z0-9 -]/g, '').trim().replace(/ +/g, '-');

export function readGuide(siteDir = process.cwd()): GuideFile[] {
  const dir = resolve(siteDir, 'src/guide');
  return readdirSync(dir)
    .filter((name) => name.endsWith('.md'))
    .sort()
    .map((name) => {
      const { frontmatter, content } = parseFrontmatter(readFileSync(resolve(dir, name), 'utf8'));
      const { title, summary, group, aliases = [], anchors = [] } = frontmatter as Partial<GuideFile>;
      if (!title || !summary || !groups.some((g) => g.name === group)) {
        throw new Error(`src/guide/${name} needs a title, a summary and one of these groups: ${groups.map((g) => g.name).join(', ')}`);
      }
      return { file: name, slug: slugOf(title), title, summary, group: group!, aliases, anchors, markdown: content };
    });
}
