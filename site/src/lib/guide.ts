import { createMarkdownProcessor } from '@astrojs/markdown-remark';
import { getImage } from 'astro:assets';
import type { ImageMetadata } from 'astro';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { visit } from 'unist-util-visit';
import { commandWords } from './command.ts';
import { readGuide } from './guide-files.ts';
import { motionToggle } from './motion-toggle.ts';
import { rehypeRepoLinks } from './rehype.ts';

export { groups } from './guide-files.ts';

export interface GuidePage {
  slug: string;
  title: string;
  summary: string;
  group: string;
  minutes: number;
  html: string;
  headings: { depth: number; slug: string; text: string }[];
}

const media = import.meta.glob<string>('../../../docs/media/*.gif', { query: '?url', import: 'default', eager: true });
const mediaUrls = new Map(Object.entries(media).map(([path, url]) => [path.split('/').pop()!, `src="${url}"`]));
const stills = import.meta.glob<ImageMetadata>('../../../docs/media/*.{png,jpg}', { import: 'default', eager: true });
for (const [path, still] of Object.entries(stills)) {
  const image = await getImage({ src: still, width: Math.round(still.width / 2), densities: [1, 2], format: 'webp', quality: 95 });
  mediaUrls.set(path.split('/').pop()!, `src="${image.src}" srcset="${image.srcSet.attribute}"`);
}

const callouts: Record<string, string> = { TIP: 'Tip', NOTE: 'Good to know', WARNING: 'Watch out' };

function rehypeCallouts() {
  return (tree: any) =>
    visit(tree, 'element', (node: any) => {
      if (node.tagName !== 'blockquote') return;
      const first = node.children.find((child: any) => child.type === 'element');
      const text = first?.tagName === 'p' && first.children[0];
      const match = text?.type === 'text' && /^\[!(\w+)\]\s*/.exec(text.value);
      if (!match || !callouts[match[1]]) return;
      text.value = text.value.slice(match[0].length);
      node.tagName = 'div';
      node.properties = { className: ['callout', match[1].toLowerCase()], role: 'note' };
      node.children.unshift({ type: 'element', tagName: 'p', properties: { className: ['callout-label'] }, children: [{ type: 'text', value: callouts[match[1]] }] });
    });
}

function webpSize(path: string): [number, number] | undefined {
  const b = readFileSync(path);
  const chunk = b.toString('ascii', 12, 16);
  if (chunk === 'VP8X') return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
  if (chunk === 'VP8 ') return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
  if (chunk === 'VP8L') {
    const bits = b.readUInt32LE(21);
    return [1 + (bits & 0x3fff), 1 + ((bits >> 14) & 0x3fff)];
  }
}

function rehypeMedia() {
  return (tree: any) => {
    let first = true;
    visit(tree, 'element', (node: any, index?: number, parent?: any) => {
      if (node.tagName !== 'img') return;
      if (!first) Object.assign(node.properties, { loading: 'lazy', decoding: 'async' });
      first = false;
      const file = /docs\/media\/([^/]+)$/.exec(node.properties.src ?? '')?.[1];
      if (!file) return;
      if (file.endsWith('.png')) {
        const png = readFileSync(resolve(process.cwd(), '../docs/media', file));
        node.properties.width = png.readUInt32BE(16) / 2;
        node.properties.height = png.readUInt32BE(20) / 2;
        return;
      }
      const name = file.replace(/\.gif$/, '');
      const poster = resolve(process.cwd(), 'public/media', `${name}.webp`);
      if (name === file || !existsSync(poster)) return;
      const size = webpSize(poster);
      const label = node.properties.alt ?? '';
      node.tagName = 'video';
      node.properties = {
        className: ['loop'], muted: true, loop: true, playsInline: true, disablePictureInPicture: true,
        preload: 'none', poster: `/media/${name}.webp`, ariaLabel: label,
        ...(size && { width: Math.round(size[0] / 2), height: Math.round(size[1] / 2) }),
      };
      node.children = ['webm', 'mp4'].map((type) => ({ type: 'element', tagName: 'source', properties: { src: `/media/${name}.${type}`, type: `video/${type}` }, children: [] }));
      parent.children.splice(index! + 1, 0, { type: 'raw', value: motionToggle });
    });
  };
}

function rehypeFigures() {
  return (tree: any) =>
    visit(tree, 'element', (node: any) => {
      if (node.tagName !== 'p') return;
      const elements = node.children.filter((child: any) => child.type === 'element' || child.value?.trim());
      const img = elements.length === 1 && elements[0].tagName === 'img' && elements[0];
      const caption = img?.properties?.title;
      if (!caption) return;
      delete img.properties.title;
      node.tagName = 'figure';
      node.properties = { className: ['shot'] };
      node.children = [img, { type: 'element', tagName: 'figcaption', properties: {}, children: [{ type: 'text', value: caption }] }];
    });
}

const textOf = (node: any): string => (node.type === 'text' ? node.value : (node.children ?? []).map(textOf).join(''));

const commandNodes = (command: string) =>
  commandWords(command).flatMap(({ space, flag, pieces }) => [
    { type: 'text', value: space },
    ...(flag
      ? [{ type: 'element', tagName: 'span', properties: { className: ['flag'] }, children: [{ type: 'text', value: pieces.join('') }] }]
      : pieces.flatMap((piece, index) => [
          ...(index > 0 ? [{ type: 'element', tagName: 'wbr', properties: {}, children: [] }] : []),
          { type: 'text', value: piece },
        ])),
  ]);

function rehypeCopyCommands() {
  return (tree: any) =>
    visit(tree, 'element', (node: any) => {
      if (node.tagName !== 'pre') return;
      const code = node.children.find((child: any) => child.tagName === 'code');
      const language = node.properties?.dataLanguage ?? code?.properties?.className?.find((c: string) => c.startsWith('language-'))?.slice(9);
      const command = code && textOf(code).trim();
      if (language !== 'sh' || !command || command.includes('\n')) return;
      node.tagName = 'div';
      node.properties = { className: ['copy', 'card'] };
      node.children = [
        { type: 'element', tagName: 'code', properties: {}, children: commandNodes(command) },
        { type: 'element', tagName: 'button', properties: { type: 'button', className: ['button', 'small', 'quiet'], dataCopy: command }, children: [{ type: 'text', value: 'Copy' }] },
        { type: 'element', tagName: 'span', properties: { className: ['status'], ariaLive: 'polite' }, children: [] },
      ];
    });
}

const processor = await createMarkdownProcessor({
  rehypePlugins: [rehypeRepoLinks, rehypeCallouts, rehypeCopyCommands, rehypeMedia, rehypeFigures],
  shikiConfig: { themes: { light: 'github-light', dark: 'github-dark' } },
});

const rendered = await Promise.all(
  readGuide().map(async (file) => {
    const { code, metadata } = await processor.render(file.markdown);
    return { ...file, html: code, headings: metadata.headings as GuidePage['headings'] };
  }),
);

export const anchors: Record<string, string> = {};
for (const { slug, aliases, anchors: moved } of rendered) {
  for (const id of [slug, ...aliases, ...moved]) anchors[id] ??= `/docs/${slug}/`;
}
for (const { slug, headings } of rendered) {
  for (const h of headings) anchors[h.slug] ??= `/docs/${slug}/#${h.slug}`;
}

export const pages: GuidePage[] = rendered.map(({ slug, title, summary, group, headings, html, markdown }) => ({
  slug,
  title,
  summary,
  group,
  minutes: Math.max(1, Math.round(markdown.split(/\s+/).filter(Boolean).length / 200)),
  headings,
  html: html
    .replace(/href="#([^"]+)"/g, (match, id) => (anchors[id] ? `href="${anchors[id]}"` : match))
    .replace(/src="(?:\.\.\/)+docs\/media\/([^"]+)"/g, (match, file) => mediaUrls.get(file) ?? match),
}));
