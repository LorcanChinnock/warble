import { defineConfig } from 'astro/config';
import { writeFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import * as pagefind from 'pagefind';
import { SKIP, visit } from 'unist-util-visit';
import { readGuide } from './src/lib/guide-files.ts';
import { rehypeRepoLinks } from './src/lib/rehype.ts';

const repo = 'https://github.com/LorcanChinnock/warble';

function rehypeDropCommitLinks() {
  return (tree) =>
    visit(tree, 'element', (node, index, parent) => {
      if (node.tagName !== 'a' || !/\/commit\/[0-9a-f]+$/.test(node.properties?.href ?? '')) return;
      const before = parent.children[index - 1];
      const after = parent.children[index + 1];
      if (before?.type !== 'text' || !before.value.endsWith('(') || after?.type !== 'text' || !after.value.startsWith(')')) return;
      before.value = before.value.slice(0, -1).trimEnd();
      after.value = after.value.slice(1);
      parent.children.splice(index, 1);
      return [SKIP, index];
    });
}

function redirects() {
  return {
    name: 'warble-redirects',
    hooks: {
      'astro:build:done': async ({ dir }) => {
        const lines = [
          `/github ${repo} 302`,
          '/sponsor https://github.com/sponsors/LorcanChinnock 302',
          `/releases ${repo}/releases 302`,
          '/docs /docs/get-started/ 301',
          ...readGuide().flatMap(({ slug, aliases }) => aliases.map((alias) => `/docs/${alias}/ /docs/${slug}/ 301`)),
        ];
        await writeFile(new URL('_redirects', dir), lines.join('\n') + '\n');
      },
    },
  };
}

function search() {
  return {
    name: 'warble-search',
    hooks: {
      'astro:build:done': async ({ dir }) => {
        const { index } = await pagefind.createIndex();
        const { errors } = await index.addDirectory({ path: fileURLToPath(dir), glob: 'docs/*/index.html' });
        if (errors.length) throw new Error(`Pagefind: ${errors.join(', ')}`);
        await index.writeFiles({ outputPath: fileURLToPath(new URL('pagefind', dir)) });
        await pagefind.close();
      },
    },
  };
}

export default defineConfig({
  redirects: { '/docs': '/docs/get-started/' },
  site: 'https://warble.lorcanchinnock.com',
  trailingSlash: 'ignore',
  integrations: [redirects(), search()],
  markdown: {
    rehypePlugins: [rehypeRepoLinks, rehypeDropCommitLinks],
    shikiConfig: { themes: { light: 'github-light', dark: 'github-dark' } },
  },
  vite: {
    server: { fs: { allow: ['..'] } },
    build: { assetsInlineLimit: 0 },
  },
});
