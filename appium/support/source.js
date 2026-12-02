/** Parses UiAutomator2 page source into labelled elements. */
export function parseSource(xml) {
  const elements = [];
  for (const [, tag, attrs] of xml.matchAll(/<([\w.$]+)((?:\s+[\w-]+="[^"]*")*)\s*\/?>/g)) {
    const a = {};
    for (const [, k, v] of attrs.matchAll(/([\w-]+)="([^"]*)"/g)) a[k] = decode(v);
    elements.push({ tag, ...a });
  }
  return elements;
}

function decode(value) {
  return value
    .replace(/&#10;/g, '\n')
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&');
}

/** One line per element that carries a text or content-desc label. */
export function describeSource(xml) {
  return parseSource(xml)
    .filter((e) => e.text || e['content-desc'])
    .map((e) => {
      const cls = (e.class || e.tag).split('.').pop().padEnd(12);
      const flags = [e.clickable === 'true' ? 'click' : '', e.focusable === 'true' ? 'focus' : '']
        .filter(Boolean)
        .join(',')
        .padEnd(11);
      const label = JSON.stringify(e['content-desc'] || '');
      const text = e.text ? ` text=${JSON.stringify(e.text)}` : '';
      return `${cls} ${flags} ${(e.bounds || '').padEnd(24)} desc=${label}${text}`;
    })
    .join('\n');
}
