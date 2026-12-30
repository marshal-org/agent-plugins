#!/usr/bin/env node
// Lint a decision brief before publishing it.
//   node --jitless <this-skill>/lint.mjs brief.html
// Exit 1 on any error. No dependencies: regex over the template's own markup.

import { readFileSync } from 'node:fs';

const file = process.argv[2];
if (!file) { console.error('usage: lint.mjs <brief.html>'); process.exit(2); }
const html = readFileSync(file, 'utf8');
const external = /<(?:script|img|iframe|video|audio|source|embed)[^>]*\s(?:src|srcset)\s*=\s*["']?(?:https?:)?\/\/|<link[^>]*\shref\s*=\s*["']?(?:https?:)?\/\/|url\(\s*["']?(?:https?:)?\/\//i;
const styles = (html.match(/<style[\s\S]*?<\/style>/gi) || []).join('\n');
const errors = [];

// Visible text and attributes only: comments, <style> and <script> are the
// template's own notes, not content the reader sees.
const content = html
  .replace(/<!--[\s\S]*?-->/g, '')
  .replace(/<style[\s\S]*?<\/style>/gi, '')
  .replace(/<script[\s\S]*?<\/script>/gi, '');

// One card = from its opening tag to the next card (or the reply box).
const starts = [...content.matchAll(/<div class="q"[^>]*\sdata-q="(\d+)"[^>]*>/g)];
if (!starts.length) errors.push('no question cards (.q[data-q])');
starts.forEach((m, i) => {
  const end = i + 1 < starts.length ? starts[i + 1].index : content.search(/<div class="reply"[^>]*>/);
  const card = content.slice(m.index, end === -1 ? undefined : end);
  const q = 'Q' + m[1];
  if (q !== 'Q' + (i + 1)) errors.push(`${q}: questions must be numbered in order (expected Q${i + 1})`);

  if (!/class="opts"/.test(card)) errors.push(`${q}: no "opts" container around the options`);
  const opts = [...card.matchAll(/<button\b(?=[^>]*\bclass="opt")[^>]*\bdata-k="([A-Z])"[^>]*>/g)];
  if (opts.length < 2) errors.push(`${q}: needs at least 2 options`);
  const recs = opts.filter(o => /data-rec="1"/.test(o[0])).length;
  if (recs !== 1) errors.push(`${q}: needs exactly 1 data-rec option, has ${recs}`);
  opts.forEach((o, j) => {
    const want = String.fromCharCode(65 + j);
    if (o[1] !== want) errors.push(`${q}: option ${j + 1} is ${o[1]}, expected ${want}`);
  });

  const panels = [...card.matchAll(/<details class="opt-more"[^>]*>([\s\S]*?)<\/details>/g)];
  if (panels.length !== opts.length) errors.push(`${q}: ${opts.length} options but ${panels.length} details panels`);
  panels.forEach((p, j) => {
    if (!/<dt>Reversible<\/dt>/.test(p[1])) errors.push(`${q}: option ${String.fromCharCode(65 + j)} details has no Reversible row`);
  });

  if (!/<p class="q-ft">\s*<b>Changes<\/b>/.test(card)) errors.push(`${q}: no "Changes" line`);
});

// The page must stand alone: it is opened from places that block outside files.
if (external.test(html) || /@import/i.test(styles)) errors.push('external asset (script, stylesheet, image or font from another host); inline it');
if (!/^\s*<!DOCTYPE html>/i.test(html)) errors.push('not a full page: keep the template\'s <!DOCTYPE html> first line');

if (!/<div class="brand">/.test(content)) errors.push('brand bar removed: keep the template\'s <div class="brand"> block');

// Template text left in place.
const placeholders = ['PROJECT NAME', 'HEADLINE', 'The question, phrased as a real question',
  'Option label', 'What was decided.', 'Yes / No, and why.', 'A two-option call.',
  'One or two sentences on why these specific questions', 'Why this block blocks', 'What breaks, or what is missing.',
  'What a different answer reorders.', 'The alternative that lost.', 'The recommended option', 'Third option',
  'Its genuine cost, named.', '<span>Reason.</span>', '<b>The alternative</b>', 'How it works.', 'What it gives.',
  'Size and risk.', 'What it means and what it costs.'];
if (/href="#"/.test(content)) errors.push('link that goes nowhere (href="#"): give it a real address or cut the sentence');
placeholders.filter(p => content.includes(p)).forEach(p => errors.push(`template placeholder left: "${p}"`));

if (errors.length) {
  console.error(errors.map(e => 'ERROR ' + e).join('\n'));
  console.error(`\n${errors.length} error(s) in ${file}`);
  process.exit(1);
}
console.log(`ok: ${starts.length} question(s), 0 errors`);
